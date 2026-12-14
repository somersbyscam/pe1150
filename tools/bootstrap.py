import hashlib
import os
import platform
import re
import shutil
import subprocess
import tempfile
import time
from pathlib import Path
from urllib.request import Request, urlopen

from .progress import MIB, require_space, run, task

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


def download(path, url, checksum):
    def valid(file):
        digest = hashlib.sha256()
        with file.open("rb") as stream:
            while chunk := stream.read(1024 * 1024):
                digest.update(chunk)
        return digest.hexdigest() == checksum

    if path.is_file() and valid(path):
        return path
    path.parent.mkdir(parents=True, exist_ok=True)
    with task(f"downloading {path.name}...") as update, tempfile.TemporaryDirectory(dir=path.parent) as folder:
        source = Path(folder) / path.name
        request = Request(url, headers={"User-Agent": "synonim/1.0"})
        for attempt in range(3):
            try:
                with urlopen(request, timeout=180) as response, source.open("wb") as out:
                    length = int(response.headers.get("Content-Length") or 0)
                    require_space((path.parent, length + 16 * MIB))
                    while chunk := response.read(MIB):
                        out.write(chunk)
                        update(out.tell(), length, f" {out.tell() // MIB} MiB")
                if valid(source):
                    source.replace(path)
                    return path
                raise OSError(f"SHA256 mismatch for {path.name}")
            except OSError as error:
                if error.errno == 28 or attempt == 2:
                    raise
                time.sleep(1 + attempt)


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


def bundle(name, url, checksum, *members):
    dest = temporary() / name
    if dest.is_dir():
        return dest
    with tempfile.TemporaryDirectory(dir=TEMP) as tmp:
        archive = download(Path(tmp) / url.split("/")[-1], url, checksum)
        folder = Path(tmp) / "files"
        folder.mkdir()
        if WINDOWS or shutil.which("bsdtar"):
            run(["tar" if WINDOWS else "bsdtar", "-xf", archive, "-C", folder, *members], check=True)
        elif archive.suffix == ".zip":
            run(["unzip", "-q", archive, "-d", folder], check=True)
        else:
            run(["tar", "-xf", archive, "-C", folder, *members], check=True)
        publish(folder, dest)
    return dest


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


def host_packages(*packages):
    distro = platform.freedesktop_os_release()
    name = distro["ID"] + "-" + distro.get("VERSION_ID", "rolling")
    key = hashlib.sha256(" ".join(packages).encode()).hexdigest()[:12]
    dest = temporary() / f"{name}-{HOST}-{key}"
    if not dest.is_dir():
        require_space((dest, 600 * MIB))
        with task("downloading " + ", ".join(packages) + "..."), tempfile.TemporaryDirectory(dir=dest.parent) as temp:
            folder = Path(temp)
            sdk = folder / "tools"
            sdk.mkdir()

            def execute(*args):
                run(args, cwd=folder)

            if shutil.which("apt-get"):
                plan = subprocess.check_output(["apt-get", "-s", "--no-install-recommends", "install", *packages],
                                               text=True, env=dict(os.environ, LC_ALL="C"))
                missing = re.findall(r"^Inst (\S+)", plan, re.M)
                execute("apt-get", "download", *dict.fromkeys([*packages, *missing]))
                for deb in folder.glob("*.deb"):
                    execute("dpkg-deb", "-x", deb, sdk)
            elif shutil.which("dnf") and shutil.which("bsdtar"):
                execute("dnf", "download", "--resolve", *packages)
                for rpm in folder.glob("*.rpm"):
                    execute("bsdtar", "-xf", rpm, "-C", sdk)
            elif shutil.which("pacman") and shutil.which("bsdtar"):
                urls = subprocess.check_output(["pacman", "-Sp", "--print-format", "%l", *packages], text=True)
                for url in urls.splitlines():
                    archive = folder / url.split("/")[-1]
                    execute("curl", "-fsSL", url, "-o", archive)
                    execute("curl", "-fsSL", url + ".sig", "-o", str(archive) + ".sig")
                    execute("pacman-key", "--verify", str(archive) + ".sig", archive)
                    execute("bsdtar", "-xf", archive, "-C", sdk)
            else:
                raise RuntimeError("Missing host packages: " + " ".join(packages))
            publish(sdk, dest)
    prepend("PATH", [dest / "usr/bin", dest / "bin"])
    libs = [dest / "usr/lib", dest / "usr/lib64", dest / "lib", *dest.glob("usr/lib/*-linux-gnu*")]
    prepend("LD_LIBRARY_PATH", libs)
    return dest
