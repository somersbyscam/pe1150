import argparse
import os
import shutil
import sys
import tempfile
from contextlib import contextmanager
from pathlib import Path
from tempfile import TemporaryDirectory
from zipfile import ZipFile

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))

from tools import android, linux, toolchain
from tools.apk import prepare
from tools.bootstrap import CACHE, HOST, TEMP, ensure_nim, temporary
from tools.progress import MIB, elapsed, require_space, task


class Parser(argparse.ArgumentParser):
    def error(self, message):
        raise ValueError(message)


def arguments():
    parser = Parser(add_help=False, allow_abbrev=False)
    parser.add_argument("-p", "--platform", default="win-x64" if os.name == "nt" else "linux-x64")
    parser.add_argument("-a", "--apk", required=True, type=Path)
    parser.add_argument("-o", "--output", type=Path)
    parser.add_argument("--package")
    parser.add_argument("--minsdk", type=int)
    parser.add_argument("--targetsdk", type=int)
    return parser.parse_args()


@contextmanager
def build_lock(work):
    work.mkdir(parents=True, exist_ok=True)
    with (work / "build.lock").open("a+b") as lock:
        lock.seek(0)
        try:
            if os.name == "nt":
                import msvcrt
                msvcrt.locking(lock.fileno(), msvcrt.LK_NBLCK, 1)
            else:
                import fcntl
                fcntl.flock(lock.fileno(), fcntl.LOCK_EX | fcntl.LOCK_NB)
        except OSError as error:
            raise RuntimeError(f"Another build is using {work}") from error
        yield


def publish(stage, output, exe):
    output.mkdir(parents=True, exist_ok=True)
    names = (exe, "assets", "data")
    backup = stage / "previous"
    backup.mkdir()
    saved, placed = [], []
    try:
        for name in names:
            path = output / name
            if path.exists():
                path.rename(backup / name)
                saved.append(name)
        for name in names:
            (stage / name).rename(output / name)
            placed.append(name)
    except BaseException:
        for name in reversed(placed):
            (output / name).rename(stage / name)
        for name in saved:
            (backup / name).rename(output / name)
        raise


def build(args):
    requested = args.platform.lower()
    target = requested.replace("-x86_64", "-x64").replace("-armv7", "-arm32").replace("-armv8", "-arm64")
    if target.startswith("linux-"):
        target = target.removesuffix("-glibc")
    args.platform = target
    output = (args.output or ROOT / "build" / requested).resolve()
    is_linux = target in linux.TARGETS
    if target not in (*linux.TARGETS, *android.TARGETS, *toolchain.TARGETS):
        raise ValueError(f"Unknown platform {target}")
    if target not in android.TARGETS and any(x is not None for x in (args.package, args.minsdk, args.targetsdk)):
        raise ValueError("Package and SDK settings apply only to Android")
    if is_linux and os.name == "nt":
        raise ValueError("use build.sh on Linux for this platform")
    mobile = target in android.TARGETS
    if mobile:
        android.sdk_levels(args)
        if HOST not in ("x86_64", "amd64"):
            raise ValueError("Android tools require an x64 build host")
    if output == ROOT or output in ROOT.parents or output.is_relative_to(CACHE) or output.is_relative_to(TEMP):
        raise ValueError("Choose a separate release folder")
    print(f"[synonim] {requested}", flush=True)
    ensure_nim()
    java = android.java_home() if mobile else None
    apk = args.apk.resolve()
    if not apk.is_file():
        raise ValueError(f"APK not found: {apk}")
    with ZipFile(apk) as archive:
        assets = sum(entry.file_size + 4096 for entry in archive.infolist() if entry.filename.startswith("assets/"))
    work = CACHE / target
    temp_root = temporary()
    if mobile:
        tool_space = [(temp_root, android.required_space(args))]
    elif is_linux:
        tool_space = linux.required_space(target)
    else:
        tool_space = toolchain.required_space(target)
    stage_size = assets * (4 if mobile else 1) + (192 if mobile else 80) * MIB
    require_space((output.parent, stage_size), (work, 512 * MIB), (temp_root, 96 * MIB), *tool_space)
    tempfile.tempdir = str(temp_root)
    os.environ.update(TMPDIR=str(temp_root), TMP=str(temp_root), TEMP=str(temp_root))
    output.parent.mkdir(parents=True, exist_ok=True)
    with build_lock(work), TemporaryDirectory(prefix=".synonim-", dir=output.parent) as temp:
        stage = Path(temp)
        if target in android.TARGETS:
            android.build(args, apk, ROOT, work, stage, output, java)
        else:
            info = prepare(apk, stage, work, windows=not is_linux)
            if any((output / name).exists() for name in ("assets", "data", info["exe"])):
                if not ((output / "assets/title.txt").is_file() and (output / info["exe"]).is_file()):
                    raise ValueError(f"Unrelated files in {output}, choose a fresh release folder")
            if is_linux:
                libc = "musl" if target.endswith("-musl") else "glibc"
                with task(f"preparing SDL2, OpenGL ES and OpenSSL for {requested} ({libc})..."):
                    flags = linux.prepare(target)
            else:
                with task(f"preparing MinGW and OpenSSL for {requested}...") as update:
                    tools = toolchain.resolve(target, update)
            exe = linux.compile_game(ROOT, work, info, target, flags) if is_linux else toolchain.compile_game(ROOT, target, work, info, tools)
            with task(f"preparing files for {requested}...") as update:
                shutil.copy2(exe, stage / exe.name)
                update(1, 2)
                publish(stage, output, exe.name)
    print(f"[+] done in {elapsed()}")


if __name__ == "__main__":
    try:
        build(arguments())
    except KeyboardInterrupt:
        print("[-] interrupted...", file=sys.stderr)
        sys.exit(130)
    except Exception as error:
        print(f"[!] error: {error}", file=sys.stderr)
        sys.exit(1)
