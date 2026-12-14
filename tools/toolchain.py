import os
import shutil
from pathlib import Path
from tempfile import TemporaryDirectory

from .progress import MIB, run
from .bootstrap import download, host_packages, installed, install_folder, jobs, temporary


MINGW = {
    "mingw32": "588794e11be36389501610cf78de777e52a920e03db256ee8bd1a7c2c45e39a4",
    "mingw64": "04a535d1e0880364ca9609713744f1a9a36835c4ced834cf435c4dc4eca2159a",
}
OPENSSL = {
    "i686": "55ad858c1409ae964a03c0f2aacb3326fde8c257b00579fd860e7ad030f2a7bf",
    "x86_64": "389d1af21e99223d9e2cd32d4c073131b276da85be7636bd8d23571f6938864f",
}


COMPILER_FILES = ("bin/gcc.exe", "bin/windres.exe")
CRYPTO_FILES = ("include/openssl/crypto.h", "lib/libcrypto.a")


def install(folder: str, url: str, checksum: str, required, *members: str) -> Path:
    cache = temporary() / "tools"
    destination = cache / checksum[:16] / folder
    if installed(destination, required):
        return destination
    destination.parent.mkdir(parents=True, exist_ok=True)
    with TemporaryDirectory(dir=cache) as temp:
        archive = Path(temp) / url.split("/")[-1]
        download(archive, url, checksum)
        run(["tar" if os.name == "nt" else "bsdtar", "-xf", archive, "-C", temp, *members], check=True)
        install_folder(Path(temp) / folder, destination, required)
    return destination


def required_space(target):
    folder, arch = ("mingw32", "i686") if target == "win-x86" else ("mingw64", "x86_64")
    root = temporary() / "tools"
    size = 0 if installed(root / OPENSSL[arch][:16] / folder, CRYPTO_FILES) else 80
    if os.name == "nt":
        if not installed(root / MINGW[folder][:16] / folder, COMPILER_FILES):
            size += 650
    elif not shutil.which(f"{arch}-w64-mingw32-gcc"):
        size += 850
    return size * MIB


def resolve(target: str, update) -> dict[str, Path]:
    if target == "win-x86":
        folder, arch = "mingw32", "i686"
    elif target == "win-x64":
        folder, arch = "mingw64", "x86_64"
    else:
        raise ValueError(f"Unsupported platform {target}")

    if os.name == "nt":
        compiler = install(folder, f"https://nim-lang.org/download/{folder}.7z", MINGW[folder], COMPILER_FILES) / "bin"
    else:
        if not shutil.which("bsdtar"):
            host_packages("libarchive-tools" if shutil.which("apt-get") else "bsdtar")
        if not all(shutil.which(f"{arch}-w64-mingw32-{tool}") for tool in ("gcc", "windres")):
            if shutil.which("apt-get"):
                host_packages("gcc-mingw-w64-" + arch.replace("_", "-") + "-posix")
            elif shutil.which("dnf"):
                host_packages("mingw64-gcc" if arch == "x86_64" else "mingw32-gcc")
            else:
                host_packages("mingw-w64-gcc")
    update(1, 2)
    package = f"mingw-w64-{arch}-openssl-3.6.5-1-any.pkg.tar.zst"
    openssl = install(
        folder, f"https://repo.msys2.org/mingw/{folder}/{package}", OPENSSL[arch], CRYPTO_FILES,
        f"{folder}/include", f"{folder}/lib/libcrypto.a",
    )
    if os.name == "nt":
        cc = compiler / "gcc.exe"
        windres = compiler / "windres.exe"
    else:
        cc = Path(shutil.which(f"{arch}-w64-mingw32-gcc") or shutil.which(f"{arch}-w64-mingw32-gcc-posix") or "")
        windres = Path(shutil.which(f"{arch}-w64-mingw32-windres") or "")
    for path in (cc, windres, openssl / "include/openssl/crypto.h", openssl / "lib/libcrypto.a"):
        if not path.is_file():
            raise RuntimeError(f"Missing cached file {path}")
    return {"cc": cc, "windres": windres, "openssl": openssl}


TARGETS = {"win-x64": "amd64", "win-x86": "i386"}


def compile_game(ROOT, platform, work, info, tools):
    compiler = tools["cc"].parent
    env = os.environ.copy()
    env["PATH"] = str(compiler) + os.pathsep + env["PATH"]
    resource = work / "app.o"
    run([tools["windres"], "-i", info["rc"], "-O", "coff", "-o", resource],
                   cwd=work, env=env, check=True)
    exe = work / info["exe"]
    flags = [
        "--skipParentCfg", "--skipProjCfg", "--hints:off", "--warnings:off",
        "--path:src", "--path:src/gen", "--app:gui", "--cc:gcc",
        f"--cpu:{TARGETS[platform]}", f"--gcc.path:{compiler}",
        "--threads:on", "--mm:atomicArc", "-d:nimNoAtomicArcFastPath", "-d:nbThreads",
        "-d:release", "--checks:off", "--opt:speed", "--stackTrace:off", "--lineTrace:off",
        "--passC:-ffp-contract=off -fwrapv", "--passL:-static", "--passL:-Wl,--stack,33554432",
        f'--passL:"{resource.as_posix()}"', f"-d:nbOpenssl={tools['openssl'].as_posix()}",
        f"-d:appTitle={info['title']}", f"-d:profileName={info['name']}",
        f"--parallelBuild:{jobs()}",
        f"--nimcache:{work / 'nim'}", f"--out:{exe}",
    ]
    if os.name != "nt" or tools["cc"].name != "gcc.exe":
        cc = tools["cc"].name
        flags.extend(["--os:windows", f"--gcc.exe:{cc}", f"--gcc.linkerexe:{cc}",
                      f"--{TARGETS[platform]}.windows.gcc.exe:{cc}", f"--{TARGETS[platform]}.windows.gcc.linkerexe:{cc}"])
    if platform == "win-x86":
        # keep frame pointers for native stack traces
        flags.append("--passC:-fno-omit-frame-pointer")
    run(["nim", "c", *flags, "src/main.nim"], cwd=ROOT, env=env, compiler=platform)
    return exe
