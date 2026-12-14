import platform
import shutil
import struct
import subprocess
from pathlib import Path
from tempfile import TemporaryDirectory

from .progress import MIB, run, task
from .bootstrap import HOST, bundle, host_packages, jobs, publish, temporary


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
PACKAGES = ["libsdl2-dev", "libsdl2-2.0-0", "libegl-dev", "libegl1", "libgles-dev",
            "libgles2", "libgl-dev", "libglvnd-dev", "libssl-dev", "zlib1g-dev", "zlib1g"]


def alpine_folder(arch):
    return temporary() / (f"alpine-3.22-{arch}" + ("-gcc" if arch == "armhf" else ""))


def required_space(target):
    _, triple, arch, _, _ = TARGETS[target]
    if target.endswith("-musl"):
        sdk = alpine_folder(ALPINE[target.removesuffix("-musl")][0])
    else:
        sdk = temporary() / (platform.freedesktop_os_release().get("VERSION_CODENAME", "") + "-" + arch)
    size = 0 if sdk.is_dir() else 450
    if not shutil.which(triple + "-gcc"):
        size += 600
    return size * MIB


def dependencies(arch, native):
    distro = platform.freedesktop_os_release()
    release = distro.get("VERSION_CODENAME")
    if native and shutil.which("dnf"):
        return host_packages("SDL2-devel", "libglvnd-devel", "openssl-devel", "zlib-devel")
    if native and shutil.which("pacman"):
        return host_packages("sdl2-compat", "libglvnd", "openssl", "zlib")
    if distro["ID"] not in ("debian", "ubuntu") or not release:
        raise RuntimeError("automatic glibc SDK unavailable for this distribution")
    name = f"{release}-{arch}"
    dest = temporary() / name
    if dest.is_dir():
        return dest
    with task(f"downloading libraries for {arch}..."), TemporaryDirectory(dir=dest.parent) as temp:
        base = Path(temp)
        lists = base / "lists"
        (lists / "partial").mkdir(parents=True)
        sources = base / "sources.list"
        if distro["ID"] == "ubuntu":
            repo = "archive.ubuntu.com/ubuntu" if arch in ("i386", "amd64") else "ports.ubuntu.com/ubuntu-ports"
            components = "main universe"
        else:
            repo = "deb.debian.org/debian"
            components = "main"
        sources.write_text(f"deb [arch={arch}] https://{repo} {release} {components}\n")
        apt = ["apt-get", "-o", f"Dir::Cache={base}", "-o", f"APT::Architecture={arch}", "-o", f"Dir::State::lists={lists}",
               "-o", f"Dir::Etc::sourcelist={sources}", "-o", "Dir::Etc::sourceparts=-",
               "-o", "Acquire::Languages=none", "-o", "Acquire::Retries=2", "-o", "APT::Update::Error-Mode=any"]
        run([*apt, "update"], cwd=base, check=True)
        ssl = "libssl3" if release in ("bookworm", "jammy") else "libssl3t64"
        run([*apt, "download", *PACKAGES, ssl], cwd=base, check=True)
        for package in base.glob("*.deb"):
            run(["dpkg-deb", "-x", package, base / "sdk"], check=True)
        publish(base / "sdk", dest)
    return dest


def alpine_sdk(arch):
    dest = alpine_folder(arch)
    if dest.is_dir():
        return dest
    hashes = {
        "x86_64": "27694aaa55fd7a9e3ef596e0ad4eb66802308bb20172b17030cd5f4d8ae9bac2",
        "aarch64": "821565fa8f3953eefd12497b166b4b50add2f7c57fb312e75862f5867e06fefe",
    }
    if HOST not in hashes:
        raise RuntimeError("automatic Alpine SDK unavailable for this host")
    repo = "https://dl-cdn.alpinelinux.org/alpine/v3.22"
    url = f"{repo}/releases/{HOST}/alpine-minirootfs-3.22.6-{HOST}.tar.gz"
    apk = bundle("alpine-tools-" + HOST, url, hashes[HOST],
                 "./lib", "./usr/lib", "./sbin/apk", "./usr/share/apk/keys")
    with task(f"downloading libraries for {arch}..."), TemporaryDirectory(dir=dest.parent) as folder:
        sdk = Path(folder) / "sysroot"
        sdk.mkdir()
        command = [apk / f"lib/ld-musl-{HOST}.so.1", "--library-path", f"{apk}/lib:{apk}/usr/lib",
                   apk / "sbin/apk", "--arch", arch, "--root", sdk, "--keys-dir", apk / "usr/share/apk/keys",
                   "--repositories-file", "/dev/null", "--no-cache", "-X", repo + "/main", "-X", repo + "/community",
                   "fetch", "musl-dev", "musl", "linux-headers", "mesa-dev", "mesa-egl", "mesa-gles",
                   "sdl2", "sdl2-dev", "libcrypto3", "openssl-dev", "zlib", "zlib-dev"]
        if arch == "armhf":
            command.extend(["gcc", "libatomic", "libgcc"])
        run(command, cwd=folder)
        for package in Path(folder).glob("*.apk"):
            if shutil.which("bsdtar"):
                run(["bsdtar", "-xf", package, "--exclude", ".*", "-C", sdk], check=True)
            else:
                run(["tar", "-xzf", package, "--ignore-zeros", "--warning=no-unknown-keyword",
                                "--exclude=.*", "-C", sdk], check=True)
        publish(sdk, dest)
    return dest


def musl_flags(target, cc):
    arch, loader = ALPINE[target.removesuffix("-musl")]
    sdk = alpine_sdk(arch)
    lib = sdk / "usr/lib"
    headers = subprocess.check_output([cc, "-print-file-name=include"], text=True).strip()
    compile_flags = f'-nostdinc -isystem "{sdk}/usr/include" -isystem "{headers}"'
    link_flags = (f'--sysroot="{sdk}" -B"{lib}/" -static-libgcc -L"{lib}" '
                  f'-Wl,--dynamic-linker=/lib/ld-musl-{loader}.so.1,--allow-shlib-undefined')
    if arch == "aarch64":
        compile_flags += " -mno-outline-atomics"
    if arch in ("armv7", "x86"):
        link_flags += " -Wl,-Bstatic -latomic -Wl,-Bdynamic"
    if arch == "armhf":
        compile_flags += " -march=armv6k -mfpu=vfp -marm"
        runtime = next(lib.glob("gcc/*/*/libgcc.a"), None)
        if runtime is None:
            raise RuntimeError("ARMv6 musl requires matching startup objects and libgcc")
        link_flags += f' -B"{runtime.parent}/" -l:libatomic.so.1'
    return [f"--passC:{compile_flags}", f"--passL:{link_flags}"]


def prepare(target):
    cpu, triple, arch, _, _ = TARGETS[target]
    musl = target.endswith("-musl")
    native = HOST in {"amd64": ("x86_64", "amd64"), "i386": ("i386", "i686"),
                      "arm": ("armv7l", "armv8l"), "arm64": ("aarch64", "arm64")}[cpu]
    if arch == "armel":
        native = HOST in ("armv5tel", "armv6l")
    cc = "gcc" if native else triple + "-gcc"
    if not shutil.which(cc):
        if shutil.which("apt-get"):
            if native:
                host_packages("gcc", "libc6-dev", "binutils")
            else:
                host_packages("gcc-" + triple.replace("_", "-"), f"libc6-dev-{arch}-cross")
        elif native:
            host_packages("gcc", "binutils")
    if not shutil.which(cc):
        raise RuntimeError(f"Missing {cc} on PATH")
    machine = subprocess.check_output([cc, "-dumpmachine"], text=True).strip()
    prefix = machine.split("-")[0]
    if prefix != triple.split("-")[0] and not (cpu == "i386" and prefix in ("i386", "i486", "i586")):
        raise RuntimeError(f"{cc} targets {machine}, expected {triple}")
    flags = [f"--gcc.exe:{cc}", f"--gcc.linkerexe:{cc}",
             f"--{cpu}.linux.gcc.exe:{cc}", f"--{cpu}.linux.gcc.linkerexe:{cc}"]
    modules = ["sdl2 >= 2.0.22", "egl", "glesv2", "libcrypto >= 3", "zlib"]
    system_libs = (native and shutil.which("pkg-config")
                   and run(["pkg-config", "--exists", *modules], check=False) == 0)
    if musl:
        flags.extend(["-d:musl", "-d:nimUse64BitCTime"])
        if "musl" not in machine or not system_libs:
            flags.extend(musl_flags(target, cc))
        return flags
    if "musl" in machine:
        raise RuntimeError("Use a GNU compiler for glibc or select the -musl target")
    compiler_root = Path(shutil.which(cc)).resolve().parent.parent.parent
    if compiler_root.is_relative_to(temporary()) and (compiler_root / "usr" / triple / "lib/libc.so").is_file():
        flags.extend([f'--passC:--sysroot="{compiler_root}"', f'--passL:--sysroot="{compiler_root}"'])
    if arch == "armel":
        flags.append("--passC:-marm -march=" + ("armv5te" if target.endswith("v5") else "armv6"))
    if system_libs:
        return flags
    sdk = dependencies(arch, native)
    multi = subprocess.check_output([cc, "-print-multiarch"], text=True).strip() or triple
    include = sdk / "usr/include"
    dirs = [sdk / "usr/lib" / multi, sdk / "lib" / multi, sdk / "usr/lib64", sdk / "usr/lib"]
    libs = " ".join(f'-L"{lib}"' for lib in dirs if lib.is_dir())
    flags.extend([f'--passC:-isystem "{include / multi}" -isystem "{include}"',
                  f'--passL:{libs} -latomic -Wl,--allow-shlib-undefined'])
    return flags


def compile_game(root, work, info, target, flags):
    cpu, _, _, bits, machine = TARGETS[target]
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
    with exe.open("rb") as binary:
        header = binary.read(52)
    if header[:6] != b"\x7fELF" + bytes((bits, 1)) or struct.unpack_from("<H", header, 18)[0] != machine:
        raise RuntimeError(f"Unexpected ELF architecture for {target}")
    if cpu == "arm" and bool(struct.unpack_from("<I", header, 36)[0] & 0x400) != (TARGETS[target][2] == "armhf"):
        raise RuntimeError("Unexpected ARM float ABI")
    with exe.open("rb") as binary:
        if (b"/ld-musl-" in binary.read(4096)) != target.endswith("-musl"):
            raise RuntimeError(f"Unexpected dynamic loader for {target}")
    return exe
