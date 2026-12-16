import hashlib
import os
import re
import shutil
import time
from concurrent.futures import ThreadPoolExecutor, as_completed
from contextlib import contextmanager
from http.client import IncompleteRead
from pathlib import Path
from urllib.error import HTTPError
from urllib.request import Request, urlopen

from .progress import MIB, require_space, task


def cache_root():
    if os.name == "nt":
        return Path(os.environ["LOCALAPPDATA"]) / "mcpe"
    return Path(os.getenv("XDG_CACHE_HOME") or Path.home() / ".cache") / "mcpe"


def downloads():
    override = os.getenv("SYNONIM_DOWNLOADS")
    return Path(override).resolve() if override else cache_root() / "downloads"


def digest(path):
    h = hashlib.sha256()
    with path.open("rb") as stream:
        while chunk := stream.read(MIB):
            h.update(chunk)
    return h.hexdigest()


@contextmanager
def lock(path):
    path.parent.mkdir(parents=True, exist_ok=True)
    with path.open("a+b") as handle:
        if os.name == "nt":
            import msvcrt
            handle.seek(0)
            for _ in range(600):
                try:
                    msvcrt.locking(handle.fileno(), msvcrt.LK_NBLCK, 1)
                    break
                except OSError:
                    time.sleep(1)
            else:
                raise TimeoutError(f"Busy download: {path.name}")
        else:
            import fcntl
            fcntl.flock(handle, fcntl.LOCK_EX)
        yield


def receive(url, part, expected, report):
    offset = part.stat().st_size if part.exists() else 0
    headers = {"User-Agent": "nim-sdk-fetch/1", "Accept-Encoding": "identity"}
    if offset:
        headers["Range"] = f"bytes={offset}-"
    with urlopen(Request(url, headers=headers), timeout=120) as response:
        if response.status == 206:
            match = re.fullmatch(r"bytes (\d+)-(\d+)/(\d+)", response.headers.get("Content-Range", ""))
            if not match or int(match[1]) != offset:
                raise OSError("Invalid resume offset")
            total = int(match[3])
        else:
            offset = 0
            total = int(response.headers.get("Content-Length", 0))
        if expected and total and expected != total:
            raise OSError(f"Unexpected size for {url}")
        total = expected or total
        require_space((part.parent, total - offset + MIB))
        with part.open("ab" if offset else "wb") as stream:
            while data := response.read(MIB):
                stream.write(data)
                if report:
                    report(stream.tell(), total, f" {stream.tell() // MIB} MiB")
            if total and stream.tell() != total:
                raise OSError(f"Incomplete download of {url}")


def fetch(url, sha256, size=0, snapshot=None, report=None):
    if not re.fullmatch("[a-f0-9]{64}", sha256) or not url.startswith("https://"):
        raise ValueError(f"Invalid download metadata for {url}")
    target = downloads() / sha256
    part = target.with_suffix(".part")
    with lock(target.with_suffix(".lock")):
        if target.is_file() and digest(target) == sha256:
            return target
        if part.is_file() and digest(part) == sha256:
            part.replace(target)
            return target
        for attempt in range(4):
            try:
                receive(url, part, size, report)
                if digest(part) != sha256:
                    part.unlink()
                    raise OSError(f"SHA256 mismatch for {url}")
                part.replace(target)
                return target
            except (OSError, IncompleteRead) as error:
                if attempt == 3 or getattr(error, "errno", None) == 28:
                    raise RuntimeError(f"Download failed: {url} ({error})") from error
                if isinstance(error, HTTPError) and error.code == 416:
                    part.unlink(missing_ok=True)
                elif isinstance(error, HTTPError) and error.code == 404 and snapshot:
                    url = "https://snapshot.debian.org/archive/debian/" + snapshot + "/" + url.split("/debian/", 1)[1]
                    snapshot = None
                else:
                    time.sleep(attempt + 1)


def fetch_all(packages):
    pending = {entry["sha256"]: entry for entry in packages}
    with task("preparing dependencies...") as update, ThreadPoolExecutor(max_workers=4) as pool:
        futures = [pool.submit(fetch, item["url"], item["sha256"], item["size"], item.get("snapshot"))
                   for item in pending.values()]
        for count, future in enumerate(as_completed(futures), 1):
            future.result()
            update(count, len(futures), f" {count}/{len(futures)}")


def download(path, url, checksum):
    if path.is_file() and digest(path) == checksum:
        return path
    path.parent.mkdir(parents=True, exist_ok=True)
    with task(f"downloading {path.name}...") as report:
        cached = fetch(url, checksum, report=report)
        try:
            os.link(cached, path)
        except OSError:
            shutil.copyfile(cached, path)
    return path
