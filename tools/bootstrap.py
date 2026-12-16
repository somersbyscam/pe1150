import os
import platform
import re
import shutil
import subprocess
from pathlib import Path

from .downloads import download

WINDOWS = os.name == "nt"
HOST = platform.machine().lower()
CACHE = (Path(os.environ["LOCALAPPDATA"]) / "synonim/cache" if WINDOWS else
         Path(os.getenv("XDG_CACHE_HOME") or Path.home() / ".cache") / "synonim")


TEMP = Path(os.environ["TEMP"]) / "synonim" if WINDOWS else Path("/var/tmp/synonim")


def jobs():
    return max(1, int(os.getenv("SYNONIM_JOBS", min(4, os.cpu_count() or 1))))


def temporary():
    TEMP.mkdir(mode=0o700, parents=True, exist_ok=True)
    if not WINDOWS and (TEMP.is_symlink() or TEMP.stat().st_uid != os.getuid() or TEMP.stat().st_mode & 0o022):
        raise RuntimeError(f"expected a private directory at {TEMP}")
    return TEMP


def publish(source, dest):
    try:
        source.rename(dest)
    except OSError:
        if not dest.is_dir():
            raise


def installed(folder, required):
    return all((folder / name).is_file() for name in required)


def install_folder(source, dest, required):
    if not installed(source, required):
        raise RuntimeError(f"incomplete archive for {dest.name}")
    publish(source, dest)
    if not installed(dest, required):
        shutil.copytree(source, dest, symlinks=True, dirs_exist_ok=True)


def find_tool(name, args, pattern, minimum, siblings=()):
    executable = name + (".exe" if WINDOWS else "")
    for folder in os.get_exec_path():
        if not folder:
            continue
        path = Path(folder.strip('"')) / executable
        if not path.is_file():
            continue
        try:
            version = subprocess.check_output([path, *args], text=True, errors="replace", stderr=subprocess.STDOUT)
        except (OSError, subprocess.CalledProcessError):
            continue
        match = re.search(pattern, version)
        if match and tuple(map(int, match.groups())) >= minimum:
            resolved = path.resolve()
            if all(resolved.with_name(tool).is_file() for tool in siblings):
                return resolved
    return None


def ensure_nim():
    nim = find_tool("nim", ["--version"], r"Version (\d+)\.(\d+)", (2, 4))
    if not nim:
        raise RuntimeError("Nim 2.4+ required on PATH")
    prepend("PATH", [nim.parent])


def prepend(key, paths):
    current = os.environ.get(key, "").split(os.pathsep)
    os.environ[key] = os.pathsep.join(dict.fromkeys([str(p) for p in paths if p.is_dir()] + [p for p in current if p]))
