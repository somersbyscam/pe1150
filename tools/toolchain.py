import os
import subprocess
from pathlib import Path
from tempfile import TemporaryDirectory
from zipfile import ZipFile

from .archives import unpack_tar
from .bootstrap import install_folder, installed, jobs
from .downloads import cache_root, download, lock
from .progress import MIB, run
from .sdk import HOST, requirements, toolchain, verify_pe


MINGW = {
    "mingw32": "588794e11be36389501610cf78de777e52a920e03db256ee8bd1a7c2c45e39a4",
    "mingw64": "04a535d1e0880364ca9609713744f1a9a36835c4ced834cf435c4dc4eca2159a",
}
OPENSSL = {
    "i686": "55ad858c1409ae964a03c0f2aacb3326fde8c257b00579fd860e7ad030f2a7bf",
    "x86_64": "389d1af21e99223d9e2cd32d4c073131b276da85be7636bd8d23571f6938864f",
}
COMPILER_FILES = ("bin/gcc.exe", "bin/windres.exe")
CRYPTO_FILES = ("include/openssl/crypto.h", "lib/libcrypto.a", "share/licenses/openssl/LICENSE")


def windows_target(target):
    return {"win-x64": ("mingw64", "x86_64"), "win-x86": ("mingw32", "i686")}[target]


def groups(arch):
    return [HOST + "/runtime", HOST + "/win-" + arch.replace("_", "-")]


def required_space(target):
    folder, arch = windows_target(target)
    root = cache_root() / "native"
    size = 0 if installed(root / OPENSSL[arch][:16] / folder, CRYPTO_FILES) else 96 * MIB
    if os.name == "nt":
        if not installed(root / MINGW[folder][:16] / folder, COMPILER_FILES):
            size += 700 * MIB
    else:
        return [(root, size), *requirements(groups(arch))]
    return [(root, size)]


def install(folder, url, checksum, required, compiler=None):
    cache = cache_root() / "native"
    destination = cache / checksum[:16] / folder
    with lock(destination.parent.with_suffix(".lock")):
        if installed(destination, required):
            return destination
        destination.parent.mkdir(parents=True, exist_ok=True)
        with TemporaryDirectory(dir=cache) as tmp:
            root = Path(tmp)
            archive = download(root / url.split("/")[-1], url, checksum)
            if archive.suffix == ".7z":
                seven = download(root / "7zr.exe", "https://github.com/ip7z/7zip/releases/download/26.06/7zr.exe",
                                 "e80db2dad715a6c5adabe292d31ed54e11f4e9b99ca349827b50573b175891bc")
                run([seven, "x", "-y", archive], cwd=root)
            else:
                if os.name == "nt":
                    url = "https://github.com/facebook/zstd/releases/download/v1.5.7/zstd-v1.5.7-win64.zip"
                    zstd = download(root / "zstd.zip", url, "acb4e8111511749dc7a3ebedca9b04190e37a17afeb73f55d4425dbf0b90fad9")
                    with ZipFile(zstd) as bundle:
                        decoder = bundle.extract("zstd-v1.5.7-win64/zstd.exe", root)
                else:
                    decoder = compiler / "zstd"
                tar = root / "openssl.tar"
                run([decoder, "-qd", archive, "-o", tar])
                with tar.open("rb") as stream:
                    unpack_tar(stream, root, (folder + "/include", folder + "/lib/libcrypto.a",
                                              folder + "/share/licenses/openssl/LICENSE"))
            install_folder(root / folder, destination, required)
    return destination


def resolve(target, update):
    folder, arch = windows_target(target)
    if os.name == "nt":
        compiler = install(folder, f"https://nim-lang.org/download/{folder}.7z", MINGW[folder], COMPILER_FILES) / "bin"
        cc, windres = compiler / "gcc.exe", compiler / "windres.exe"
    else:
        triple = arch + "-w64-mingw32"
        cc = toolchain(groups(arch), triple, target)
        windres = cc.with_name(triple + "-windres")
    update(1, 2)
    package = f"mingw-w64-{arch}-openssl-3.6.5-1-any.pkg.tar.zst"
    ssl = install(folder, f"https://repo.msys2.org/mingw/{folder}/{package}", OPENSSL[arch], CRYPTO_FILES, cc.parent)
    with TemporaryDirectory() as tmp:
        exe = Path(tmp) / "probe.exe"
        source = "#include <openssl/crypto.h>\nint main(void){return OPENSSL_init_crypto(0,0)!=1;}"
        args = [cc, "-I" + str(ssl / "include"), "-x", "c", "-", "-x", "none", ssl / "lib/libcrypto.a",
                "-static", "-lssp", "-lws2_32", "-lcrypt32", "-lbcrypt", "-ladvapi32", "-lgdi32", "-luser32", "-o", exe]
        env = dict(os.environ, PATH=str(cc.parent) + os.pathsep + os.environ["PATH"])
        result = subprocess.run(args, input=source, capture_output=True, text=True, env=env)
        if result.returncode:
            raise RuntimeError(f"{target} compiler check failed: {result.stderr[:1200]}")
        verify_pe(exe, arch)
    update(2, 2)
    return {"cc": cc, "windres": windres, "openssl": ssl}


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
    verify_pe(exe, "i686" if platform == "win-x86" else "x86_64")
    return exe
