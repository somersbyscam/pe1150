import hashlib
import json
import os
import platform
import shlex
import shutil
import struct
import subprocess
from pathlib import Path
from tempfile import TemporaryDirectory

from .archives import unpack_package
from .downloads import cache_root, downloads, fetch_all, lock
from .progress import task


HOST = {"x86_64": "amd64", "amd64": "amd64", "aarch64": "arm64", "arm64": "arm64"}.get(platform.machine().lower(), "unsupported")
MULTI = {"amd64": "x86_64-linux-gnu", "arm64": "aarch64-linux-gnu", "i386": "i386-linux-gnu",
         "armel": "arm-linux-gnueabi", "armhf": "arm-linux-gnueabihf"}
INDEX = json.loads(Path(__file__).with_name("dependencies.json").read_bytes())


def packages(groups):
    if HOST == "unsupported":
        raise RuntimeError("Prebuilt Linux compilers require an x86_64 or aarch64 host")
    return [INDEX["packages"][name] for group in groups for name in INDEX["groups"][group]]


def location(groups):
    h = hashlib.sha256()
    for package in packages(groups):
        h.update(package["sha256"].encode())
    return cache_root() / "roots" / h.hexdigest()[:24]


def requirements(*sets):
    missing = {}
    volumes = []
    for groups in sets:
        dest = location(groups)
        if (dest / ".ready").is_file():
            continue
        required = packages(groups)
        volumes.append((dest, sum(p["unpacked"] for p in required)))
        for p in required:
            path = downloads() / p["sha256"]
            if not path.is_file() or path.stat().st_size != p["size"]:
                missing[path] = p["size"]
    return [*volumes, (downloads(), sum(missing.values()))]


def install(groups):
    dest = location(groups)
    with lock(dest.with_suffix(".lock")):
        if (dest / ".ready").is_file():
            return dest
        entries = packages(groups)
        fetch_all(entries)
        with TemporaryDirectory(dir=dest.parent) as tmp, task("extracting dependencies...") as update:
            root = Path(tmp) / "sdk"
            root.mkdir()
            for i, p in enumerate(entries, 1):
                unpack_package(downloads() / p["sha256"], root, p["url"].endswith(".deb"))
                update(i, len(entries))
            (root / ".ready").touch()
            root.rename(dest)
    return dest


def executable(folder, name, args):
    path = folder / name
    script = "#!/bin/sh\n"
    if name.endswith("-gcc"):
        script += "unset CPATH C_INCLUDE_PATH CPLUS_INCLUDE_PATH GCC_EXEC_PREFIX COMPILER_PATH LIBRARY_PATH\n"
    path.write_text(script + 'exec ' + shlex.join(map(str, args)) + ' "$@"\n', encoding="utf-8")
    path.chmod(0o755)
    return path


def toolchain(groups, triple, target, sdk=None, options=()):
    host = install(groups)
    windows = sdk is None
    private = host / "usr/lib"
    binaries = host / "usr/bin"
    multi = MULTI[HOST]
    loader = next((host / "lib" / multi).glob("ld-linux*.so.*"))
    libs = [host / "lib" / multi, private / multi, private]
    launch = [loader, "--library-path", ":".join(map(str, libs))]
    if windows:
        tools = next((private / "gcc" / triple).glob("*-posix"))
        gcc = binaries / (triple + "-gcc-posix")
    else:
        tools = next(private.glob(f"gcc*/{triple}/12"))
        gcc = binaries / (triple + "-gcc-12")

    # keep host programs and target libraries on separate search paths
    ccache = shutil.which("ccache") if os.getenv("CCACHE_DIR") else None
    config = (host, sdk, options, target, ccache)
    key = hashlib.sha256(str(config).encode() + Path(__file__).read_bytes()).hexdigest()[:24]
    dest = cache_root() / "bin" / key
    with lock(dest.with_suffix(".lock")):
        name = triple + "-gcc"
        if (dest / name).is_file():
            return dest / name
        with TemporaryDirectory(dir=dest.parent) as tmp:
            stage = Path(tmp) / "bin"
            stage.mkdir()
            for tool in ("cc1", "collect2"):
                executable(stage, tool, [*launch, tools / tool])
            for tool in ("as", "ld"):
                executable(stage, tool, [*launch, binaries / (triple + "-" + tool)])
            flags = [f"-B{dest}/", f"-B{tools}/", "-nostdinc", *options]
            if windows:
                root = host / "usr" / triple
                flags += [f"-B{root}/lib/", "-isystem", tools / "include", "-isystem", tools / "include-fixed",
                          "-isystem", root / "include", f"-L{root}/lib"]
                windres = triple + "-windres"
                executable(stage, windres, [*launch, binaries / windres, "--preprocessor=" + str(dest / name),
                                            "--preprocessor-arg=-E", "--preprocessor-arg=-xc",
                                            "--preprocessor-arg=-DRC_INVOKED"])
                executable(stage, "zstd", [*launch, binaries / "zstd"])
            else:
                musl = target.endswith("-musl")
                lib = sdk / "usr/lib"
                inc = sdk / "usr/include"
                runtime = next(lib.glob("gcc/*/*/libgcc.a")).parent
                flags += [f"--sysroot={sdk}", f"-B{runtime}/"]
                if musl:
                    flags += [f"-B{lib}/", "-isystem", inc, "-isystem", runtime / "include",
                              "-static-libgcc", f"-L{lib}"]
                else:
                    arch = MULTI[target]
                    flags += ["-isystem", runtime / "include", "-isystem", inc / arch, "-isystem", inc,
                              f"-L{lib / arch}", f"-L{sdk / 'lib' / arch}"]
            if ccache:
                (stage / "compiler").mkdir()
                executable(stage / "compiler", name, [*launch, gcc, *flags])
                executable(stage, name, [ccache, dest / "compiler" / name])
            else:
                executable(stage, name, [*launch, gcc, *flags])
            stage.rename(dest)
    machine = subprocess.check_output([dest / name, "-dumpmachine"], text=True).strip()
    if machine != triple:
        raise RuntimeError(f"Expected {triple}, got {machine}")
    return dest / name


def verify_pe(exe, arch):
    with exe.open("rb") as file:
        if file.read(2) != b"MZ":
            raise ValueError(f"Invalid PE executable: {exe}")
        file.seek(60)
        file.seek(struct.unpack("<I", file.read(4))[0])
        if file.read(6) != b"PE\0\0" + struct.pack("<H", {"x86_64": 0x8664, "i686": 0x14c}[arch]):
            raise ValueError(f"Unexpected PE architecture for {arch}")
