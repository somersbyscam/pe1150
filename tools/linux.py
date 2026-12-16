import struct
import subprocess
from pathlib import Path
from tempfile import TemporaryDirectory

from .sdk import HOST, install, requirements, toolchain
from .bootstrap import jobs
from .progress import run


TARGETS = {
    "linux-x64": ("amd64", "x86_64-linux-gnu", "amd64", 2, 62),
    "linux-x86": ("i386", "i686-linux-gnu", "i386", 1, 3),
    "linux-arm32": ("arm", "arm-linux-gnueabihf", "armhf", 1, 40),
    "linux-arm64": ("arm64", "aarch64-linux-gnu", "arm64", 2, 183),
    "linux-armv5": ("arm", "arm-linux-gnueabi", "armel", 1, 40),
    "linux-armv6": ("arm", "arm-linux-gnueabi", "armel", 1, 40),
}
ALPINE = {"linux-x64": ("x86_64", "x86_64"), "linux-x86": ("x86", "i386"),
          "linux-arm32": ("armv7", "armhf"), "linux-arm64": ("aarch64", "aarch64"),
          "linux-armv6": ("armhf", "armhf")}
for base in ALPINE:
    TARGETS[base + "-musl"] = TARGETS["linux-arm32" if base == "linux-armv6" else base]


LOADERS = {"amd64": "/lib64/ld-linux-x86-64.so.2", "i386": "/lib/ld-linux.so.2",
           "armel": "/lib/ld-linux.so.3", "armhf": "/lib/ld-linux-armhf.so.3",
           "arm64": "/lib/ld-linux-aarch64.so.1"}


def groups(target):
    arch = TARGETS[target][2]
    host = [HOST + "/runtime", HOST + "/cc-" + arch]
    if target.endswith("-musl"):
        alpine = ALPINE[target.removesuffix("-musl")][0]
        # alpine armhf supplies armv6 startup objects and libgcc
        libraries = [] if alpine == "armhf" else [arch + "/gcc"]
        libraries.append("musl/" + alpine)
    else:
        libraries = [arch + "/gcc", arch + "/glibc"]
    return host, libraries


def loader(target):
    if target.endswith("-musl"):
        return "/lib/ld-musl-" + ALPINE[target.removesuffix("-musl")][1] + ".so.1"
    return LOADERS[TARGETS[target][2]]


def required_space(target):
    return requirements(*groups(target))


def prepare(target):
    cpu, triple, arch, _, _ = TARGETS[target]
    host, libraries = groups(target)
    root = install(libraries)
    musl = target.endswith("-musl")
    options = []
    flags = []
    link = ["-Wl,--allow-shlib-undefined"]
    if arch == "armel":
        options += ["-marm", "-march=armv5te" if target.endswith("v5") else "-march=armv6"]
    if musl:
        flags.extend(["-d:musl", "-d:nimUse64BitCTime"])
        options.append("-Wl,--dynamic-linker=" + loader(target))
        if arch == "arm64":
            options.append("-mno-outline-atomics")
        if target == "linux-armv6-musl":
            options += ["-march=armv6k", "-mfpu=vfp", "-marm"]
            link.append("-l:libatomic.so.1")
        elif arch in ("armhf", "i386"):
            link += ["-Wl,-Bstatic", "-latomic", "-Wl,-Bdynamic"]
    else:
        link.append("-latomic")
    cc = toolchain(host, triple, arch + ("-musl" if musl else ""), root, options)
    flags += [f"--gcc.path:{cc.parent}", f"--gcc.exe:{cc.name}", f"--gcc.linkerexe:{cc.name}",
              f"--{cpu}.linux.gcc.exe:{cc.name}", f"--{cpu}.linux.gcc.linkerexe:{cc.name}",
              "--passL:" + " ".join(link)]
    probe(target, cc, link)
    return flags


def probe(target, cc, link):
    source = "#include <openssl/crypto.h>\n#include <zlib.h>\n"
    check = "OPENSSL_init_crypto(0,0) && zlibVersion()"
    libs = ["-lcrypto", "-lz", "-pthread", "-ldl"]
    source += "#include <SDL2/SDL.h>\n#include <EGL/egl.h>\n#include <GLES2/gl2.h>\n"
    check += " && SDL_Init(0) && eglGetDisplay(0) && glGetError()"
    libs.extend(["-lSDL2", "-lEGL", "-lGLESv2"])
    with TemporaryDirectory() as tmp:
        exe = Path(tmp) / "probe"
        result = subprocess.run([cc, "-x", "c", "-", "-o", exe, *libs, *link],
                                input=source + "int main(void){return " + check + ";}",
                                capture_output=True, text=True)
        if result.returncode:
            raise RuntimeError(f"{target} compiler check failed: {result.stderr[:1200]}")
        verify(target, exe)


def verify(target, exe):
    cpu, _, arch, bits, machine = TARGETS[target]
    with exe.open("rb") as binary:
        header = binary.read(64)
        if header[:6] != b"\x7fELF" + bytes((bits, 1)) or struct.unpack_from("<H", header, 18)[0] != machine:
            raise RuntimeError(f"Unexpected ELF architecture for {target}")
        if cpu == "arm" and (struct.unpack_from("<I", header, 36)[0] & 0x600) != (0x400 if arch == "armhf" else 0x200):
            raise RuntimeError(f"Unexpected ARM float ABI for {target}")
        offset = struct.unpack_from("<I", header, 28)[0] if bits == 1 else struct.unpack_from("<Q", header, 32)[0]
        size, count = struct.unpack_from("<HH", header, 42 if bits == 1 else 54)
        for i in range(count):
            binary.seek(offset + i * size)
            entry = binary.read(size)
            if struct.unpack_from("<I", entry)[0] == 3:
                binary.seek(struct.unpack_from("<I", entry, 4)[0] if bits == 1 else struct.unpack_from("<Q", entry, 8)[0])
                if binary.read(256).split(b"\0", 1)[0] == loader(target).encode():
                    return exe
                break
    raise RuntimeError(f"Unexpected dynamic loader for {target}")


def compile_game(root, work, info, target, flags):
    cpu = TARGETS[target][0]
    exe = work / info["name"]
    command = [
        "nim", "c", "--skipParentCfg", "--skipProjCfg", "--hints:off", "--warnings:off",
        "--path:src", "--path:src/gen", f"--cpu:{cpu}", *flags, "--cc:gcc", "--threads:on",
        "--mm:atomicArc", "-d:nimNoAtomicArcFastPath", "-d:nbThreads", "-d:release",
        "--checks:off", "--opt:speed", "--stackTrace:off", "--lineTrace:off",
        "--passC:-ffp-contract=off -fwrapv", f"--parallelBuild:{jobs()}",
        f"--nimcache:{work / 'nim'}", f"--out:{exe}", "src/linuxmain.nim",
    ]
    run(command, cwd=root, compiler=target)
    return verify(target, exe)
