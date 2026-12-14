import json
import os
import shutil
import subprocess
import sys
import tempfile
import threading
import time
from contextlib import contextmanager, nullcontext
from pathlib import Path

START = time.monotonic()
MIB = 1024 * 1024


def elapsed():
    return f"{time.monotonic() - START:.1f}s"


class Progress:
    active = None
    lock = threading.Lock()

    def __init__(self, label):
        self.label = label
        self.started = time.monotonic()
        self.live = sys.stdout.isatty()
        self.width = 0
        self.value = 0
        self.detail = ""
        self.last = 0
        self.printed = 0

    def draw(self, final=False):
        now = time.monotonic()
        prefix = f"[{self.value}%] "
        suffix = f" | {now - self.started:.1f}s"
        label = self.label + self.detail
        if self.live:
            limit = max(1, shutil.get_terminal_size().columns - 1)
            room = max(0, limit - len(prefix) - len(suffix))
            if len(label) > room:
                label = (label[:max(0, room - 3)] + "...")[:room]
            line = (prefix + label + suffix)[:limit]
            print("\r" + line.ljust(min(limit, self.width)), end="\n" if final else "", flush=True)
            self.width = 0 if final else len(line)
        elif (final or not self.last or (not self.printed and self.value)
              or self.value >= self.printed + 10 or now - self.last >= 30):
            print(prefix + label + suffix, flush=True)
        else:
            return
        self.last, self.printed = now, self.value

    def update(self, done, total, detail=""):
        with self.lock:
            self.value = min(99, done * 100 // total) if total else 0
            self.detail = detail
            if not self.live:
                self.draw()

    def refresh(self, stop):
        while not stop.wait(0.2 if self.live else 30):
            with self.lock:
                if Progress.active is self:
                    self.draw()


@contextmanager
def task(label):
    current = Progress(label)
    stop = threading.Event()
    timer = threading.Thread(target=current.refresh, args=(stop,), daemon=True)
    with Progress.lock:
        parent = Progress.active
        paused = time.monotonic()
        if parent and parent.width:
            print("\r" + " " * parent.width, end="\r", flush=True)
            parent.width = 0
        Progress.active = current
        current.draw()
    completed = False
    timer.start()
    try:
        yield current.update
        completed = True
    finally:
        stop.set()
        timer.join()
        with Progress.lock:
            if completed:
                current.value = 100
                current.detail = ""
            current.draw(final=True)
            Progress.active = parent
            if parent:
                parent.started += time.monotonic() - paused
                if parent.live:
                    parent.draw()


def require_space(*items):
    volumes = {}
    for path, amount in items:
        if amount <= 0:
            continue
        path = Path(path).resolve()
        while not path.exists() and path != path.parent:
            path = path.parent
        key = path.stat().st_dev or path.anchor
        folder, total = volumes.get(key, (path, 0))
        volumes[key] = (folder, total + amount)
    for path, required in volumes.values():
        available = shutil.disk_usage(path).free
        if available < required:
            raise RuntimeError(f"not enough disk space on {path}: need {(required + MIB - 1) // MIB} MiB, "
                               f"available {available // MIB} MiB")


def object_progress(cache, started, total):
    with os.scandir(cache) as files:
        times = {f.name: f.stat().st_mtime_ns for f in files
                 if f.name.endswith(".o") or total is None and f.name.endswith((".c", ".sha1", ".json"))}
    done = sum(modified >= started for name, modified in times.items() if name.endswith(".o"))
    if total is None:
        for name, modified in times.items():
            if name.endswith(".json") and modified >= started:
                plan = json.loads((cache / name).read_bytes())
                return done, len(plan["compile"])
        if done:
            generated = sum(modified >= started or modified > times.get(name + ".o", 0)
                            for name, modified in times.items() if name.endswith(".c"))
            external = sum(modified >= started for name, modified in times.items() if name.endswith(".sha1"))
            total = generated + external
    return done, total


def compilation(command, process, update, started, root, output):
    cache = Path(next(arg.split(":", 1)[1] for arg in command if arg.startswith("--nimcache:")))
    sources = {p: p.stat().st_size for p in (root / "src").rglob("*.nim")}
    size = sum(sources.values())
    processed = 0
    modules = len(sources)
    # cached builds spend most of their time processing nim
    nim_share = 90 if any(cache.glob("*.c.o")) else 50
    total = None
    partial = b""
    while True:
        try:
            return process.wait(timeout=1)
        except subprocess.TimeoutExpired:
            pass
        *lines, partial = (partial + output.read()).split(b"\n")
        for line in lines:
            line = line.rstrip()
            if line.endswith(b" [Processing]") and total is None:
                name = line.removesuffix(b" [Processing]").rsplit(b": ", 1)[-1]
                processed += sources.pop(root / name.decode(errors="replace"), 0)
            elif line.endswith(b" [Link]"):
                update(99, 100, " linking")
                return process.wait()
        try:
            done, total = object_progress(cache, started, total)
        except (OSError, ValueError, KeyError):
            if total is not None:
                continue
        if total is None:
            update(nim_share * processed, 100 * size, f" Nim {modules - len(sources)}")
        elif done < total:
            update(nim_share + (98 - nim_share) * done // total, 100, f" C {done}/{total}")
        else:
            update(99, 100, " linking")


def run(command, *, cwd=None, env=None, compiler=None, check=True):
    progress = task(f"compiling... > {compiler}") if compiler else nullcontext()
    if compiler:
        command = [*command[:-1], "--hints:on", "--verbosity:0", "--processing:filenames",
                   "--hint[Link]:on", command[-1]]
    with progress as update, tempfile.TemporaryDirectory() as temp, open(Path(temp) / "output", "w+b") as log:
        started = time.time_ns()
        process = subprocess.Popen(command, cwd=cwd, env=env, stdout=log, stderr=subprocess.STDOUT)
        try:
            if compiler:
                with open(log.name, "rb") as output:
                    code = compilation(command, process, update, started, Path(cwd or ".").resolve(), output)
            else:
                code = process.wait()
        except BaseException:
            if process.poll() is None:
                process.terminate()
            process.wait()
            raise
        if code in (-2, 130, 3221225786, -1073741510):
            raise KeyboardInterrupt
        if code and check:
            log.seek(max(0, log.tell() - 4096))
            lines = log.read().decode(errors="replace").strip().splitlines()
            errors = [line.strip() for line in lines if "error:" in line.lower()]
            detail = " ".join(errors[:3] or lines[-6:]) or f"exit code {code}"
            raise RuntimeError(f"{Path(command[0]).name}: {detail}")
        return code
