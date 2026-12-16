import ast
import os
import subprocess
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
from tempfile import TemporaryDirectory

from .progress import run, task
from .archives import unpack_tar
from .bootstrap import download, jobs

NODE = "node-v22.24.0"
SHA = "96126a642227a60dc2c2b30d8ded771141da9e126903618e6ce2a6ac6d452102"
PREFIX = "arm-linux-androideabi-"
EXE = ".exe" if os.name == "nt" else ""


def platform_api(minimum):
    if minimum < 14:
        return 9
    return {20: 19, 25: 24}.get(minimum, minimum)


def compiler(ndk):
    host = "windows" if os.name == "nt" else "linux"
    return ndk / f"toolchains/arm-linux-androideabi-4.9/prebuilt/{host}-x86_64/bin"


def options(ndk, arch, api, standard="gnu11"):
    cpu = "armv5te" if arch == "armv5" else "armv6"
    return [f"-march={cpu}", "-mfloat-abi=soft", "-marm", "-fPIC", f"-std={standard}",
            f"--sysroot={ndk}/sysroot", "-isystem", f"{ndk}/sysroot/usr/include/arm-linux-androideabi",
            f"-D__ANDROID_API__={api}"]


def library(cache, arch, api):
    return cache / f"crypto-{arch}-{api}-3.5.10.a"


def verify(tools, path, arch):
    readelf = tools / (PREFIX + "readelf" + EXE)
    attributes = subprocess.check_output([readelf, "-A", path], text=True, stderr=subprocess.STDOUT)
    expected = "v5TE" if arch == "armv5" else "v6"
    if not any(line.strip() == f"Tag_CPU_arch: {expected}" for line in attributes.splitlines()):
        raise RuntimeError(f"unexpected ARM architecture for {arch}")


def openssl(cache, ndk, arch, api):
    output = library(cache, arch, api)
    if output.is_file():
        return output
    cc = compiler(ndk) / (PREFIX + "gcc" + EXE)
    ar = compiler(ndk) / (PREFIX + "ar" + EXE)
    with TemporaryDirectory(dir=cache) as temp:
        tmp = Path(temp)
        source = tmp / NODE / "deps/openssl"
        archive = download(cache / (NODE + ".tar.xz"), f"https://nodejs.org/dist/v22.24.0/{NODE}.tar.xz", SHA)
        with archive.open("rb") as stream:
            unpack_tar(stream, tmp, (NODE + "/deps/openssl",))
        config = "config/archs/linux-armv4/no-asm"
        data = ast.literal_eval((source / config / "openssl.gypi").read_text(encoding="utf8"))
        values = data["variables"]
        files = values["openssl_sources"] + values["openssl_sources_linux-armv4"]
        shared = ("ssl3_cbc.c", "tls_pad.c")
        files = [f for f in dict.fromkeys(files) if f.endswith(".c")
                 and (not f.startswith("openssl/ssl/") or f.endswith(shared))]
        includes = [config + "/" + p for p in data["include_dirs"]]
        includes += ["openssl", "openssl/include", "openssl/crypto", "openssl/crypto/include",
                     "openssl/crypto/modes", "openssl/crypto/ec/curve448", "openssl/crypto/ec/curve448/arch_32",
                     "openssl/providers/common/include", "openssl/providers/fips/include",
                     "openssl/providers/implementations/include", "config"]
        defines = values["openssl_defines_linux-armv4"] + [
            "OPENSSL_NO_HW", "OPENSSL_NO_ASM", "STATIC_LEGACY", "OPENSSL_API_COMPAT=0x10100001L",
            'OPENSSLDIR="/etc/ssl"', 'ENGINESDIR="/dev/null"', 'MODULESDIR="/dev/null"']
        command = [cc, *options(ndk.as_posix(), arch, api, "gnu99"), "-Os", "-w", "-ffunction-sections",
                   *("-I" + p for p in includes), *("-D" + d for d in defines)]

        def compile_file(item):
            index, name = item
            obj = f"{index}.o"
            result = subprocess.run([*command, "-c", name, "-o", obj], cwd=source, capture_output=True)
            if result.returncode:
                raise RuntimeError(result.stderr.decode(errors="replace")[:1200])
            return obj

        with task(f"compiling... > OpenSSL for {arch}") as update, ThreadPoolExecutor(max_workers=jobs()) as pool:
            objects = []
            try:
                for obj in pool.map(compile_file, enumerate(files)):
                    objects.append(obj)
                    update(len(objects), len(files), f" {len(objects)}/{len(files)}")
            finally:
                pool.shutdown(cancel_futures=True)
        for i in range(0, len(objects), 200):
            run([ar, "rcs", tmp / output.name, *objects[i:i+200]], cwd=source, check=True)
        (tmp / output.name).replace(output)
    return output
