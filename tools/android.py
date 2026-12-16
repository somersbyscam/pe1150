import os
import re
import struct
from pathlib import Path
from tempfile import TemporaryDirectory
from xml.sax.saxutils import quoteattr
from zipfile import ZipFile, ZIP_DEFLATED

from .bootstrap import download, jobs, find_tool, installed, install_folder, temporary
from . import legacy
from .archives import unpack_zip
from .progress import MIB, run, task
from .apk import VERSION, branding, extract, icons, strings

TARGETS = {
    "android-armv5": ("arm", "armeabi", "armv5"),
    "android-armv6": ("arm", "armeabi", "armv6"),
    "android-arm64": ("arm64", "arm64-v8a", "aarch64-linux-android"),
    "android-arm32": ("arm", "armeabi-v7a", "armv7a-linux-androideabi"),
    "android-x64": ("amd64", "x86_64", "x86_64-linux-android"),
    "android-x86": ("i386", "x86", "i686-linux-android"),
}
REPOSITORY = "https://dl.google.com/android/repository/"
CRYPTO = "https://raw.githubusercontent.com/KDAB/android_openssl/b71f1470962019bd89534a2919f5925f93bc5779/ssl_3"
HOST = "windows" if os.name == "nt" else "linux"
EXE = ".exe" if os.name == "nt" else ""
HASHES = {
    "android-ndk-r14b-linux-x86_64.zip": "0ecc2017802924cf81fffc0f51d342e3e69de6343da892ac9fa1cd79bc106024",
    "android-ndk-r14b-windows-x86_64.zip": "6c90f9462066ddc15035ac5f5fc51bcfac577dc31b31538a4e24f812c869b9c9",
    "android-ndk-r16b-linux-x86_64.zip": "bcdea4f5353773b2ffa85b5a9a2ae35544ce88ec5b507301d8cf6a76b765d901",
    "android-ndk-r16b-windows-x86_64.zip": "4c6b39939b29dfd05e27c97caf588f26b611f89fe95aad1c987278bd1267b562",
    "android-ndk-r27c-linux.zip": "59c2f6dc96743b5daf5d1626684640b20a6bd2b1d85b13156b90333741bad5cc",
    "build-tools_r35_linux.zip": "bd3a4966912eb8b30ed0d00b0cda6b6543b949d5ffe00bea54c04c81e1561d88",
    "android-ndk-r27c-windows.zip": "27e49f11e0cee5800983d8af8f4acd5bf09987aa6f790d4439dda9f3643d2494",
    "build-tools_r35_windows.zip": "5753c679a1b90bcf6fbc9945a2ce39dfb9e74f1df0831a1e1866ae5b594326f0",
    "platform-35_r02.zip": "0988cacad01b38a18a47bac14a0695f246bc76c1b06c0eeb8eb0dc825ab0c8e0",
    "arm64-v8a": "530e8e9f1a249f31e358a3a91be2b07a426841bdb4fb60279f4e22a423376425",
    "armeabi-v7a": "8df5e68377f74e9987f22320c4196ad764bf0b66cf21ec10153cf7a2eb61d391",
    "x86_64": "663a93b63035235bd4600b175ca070ce3af6ca3535fa67f6874e1dbe65302982",
    "x86": "3252cbcfa1435fc43b7b6f9e50add55c6e2f5d700d198837680d62d925333812",
}


def unpack(cache, archive, folder, required):
    dest = cache / folder
    if not installed(dest, required):
        with TemporaryDirectory(dir=cache) as temp:
            zipfile = download(Path(temp) / archive, REPOSITORY + archive, HASHES[archive])
            unpack_zip(zipfile, Path(temp))
            install_folder(Path(temp) / folder, dest, required)
    return dest


def java_home():
    javac = find_tool("javac", ["-version"], r"javac (\d+)", (17,), ("java" + EXE, "keytool" + EXE))
    if not javac:
        raise RuntimeError("JDK 17+ required on PATH for Android (javac, java and keytool)")
    return javac.parent


def sdk_levels(args):
    old_arm = TARGETS[args.platform][1] == "armeabi"
    floor = 9 if old_arm else 23
    minimum = args.minsdk if args.minsdk is not None else floor
    limit = (24 if minimum < 14 else 27) if old_arm else 35
    target = args.targetsdk if args.targetsdk is not None else limit
    if not floor <= minimum <= target <= limit:
        raise ValueError(f"{args.platform} requires {floor} <= minsdk <= targetsdk <= {limit}")
    return minimum, target


def packages(abi, minimum):
    if abi == "armeabi":
        tools = legacy.compiler(Path("."))
        required = [tools / (legacy.PREFIX + name + EXE) for name in ("gcc", "ar", "strip", "readelf", "ld.bfd")]
        ndk = "android-ndk-r14b" if minimum < 14 else "android-ndk-r16b"
        required.append(f"platforms/android-{legacy.platform_api(minimum)}/arch-arm/usr/lib/libc.so")
        yield f"{ndk}-{HOST}-x86_64.zip", ndk, 4000, required
    else:
        tools = Path(f"toolchains/llvm/prebuilt/{HOST}-x86_64/bin")
        required = [tools / (name + EXE) for name in ("clang", "llvm-strip")]
        yield f"android-ndk-r27c-{HOST}.zip", "android-ndk-r27c", 4400, required
    required = ["aapt2" + EXE, "zipalign" + EXE, "lib/d8.jar", "lib/apksigner.jar", "core-lambda-stubs.jar"]
    yield f"build-tools_r35_{HOST}.zip", "android-15", 200, required
    yield "platform-35_r02.zip", "android-35", 200, ["android.jar"]


def required_space(args):
    cache = temporary() / "android"
    _, abi, arch = TARGETS[args.platform]
    minimum = sdk_levels(args)[0]
    size = sum(size for _, folder, size, files in packages(abi, minimum) if not installed(cache / folder, files))
    if abi == "armeabi" and not legacy.library(cache, arch, minimum).is_file():
        size += 500
    return (size + 32) * MIB


def resolve(cache, platform, minimum, java, update):
    cache.mkdir(parents=True, exist_ok=True)
    _, abi, arch = TARGETS[platform]
    components = []
    for archive, folder, _, files in packages(abi, minimum):
        components.append(unpack(cache, archive, folder, files))
        update(len(components), 4)
    ndk, tools, sdk = components
    if abi == "armeabi":
        compiler = legacy.compiler(ndk)
        crypto = legacy.openssl(cache, ndk, arch, minimum)
    else:
        compiler = ndk / f"toolchains/llvm/prebuilt/{HOST}-x86_64/bin"
        crypto = download(cache / f"crypto-{abi}.a", f"{CRYPTO}/{abi}/libcrypto.a", HASHES[abi])
    return java, compiler, tools, sdk / "android.jar", crypto


def package_name(blob):
    pool = list(strings(blob))
    pos = 8
    while pos + 8 <= len(blob):
        kind, header, size = struct.unpack_from("<HHI", blob, pos)
        if size < 8 or pos + size > len(blob):
            break
        if kind == 0x102:
            element = pos + header
            name, first, stride, count = struct.unpack_from("<IHHH", blob, element + 4)
            if pool[name] == "manifest":
                for index in range(count):
                    attr = element + first + index * stride
                    key, raw, _, value = struct.unpack_from("<4I", blob, attr + 4)
                    if pool[key] == "package":
                        return pool[value if raw == 0xffffffff else raw]
        pos += size
    raise ValueError("Missing original package name")


def import_filters():
    formats = ("mcpack", "mcworld", "mcaddon", "mctemplate")
    paths = []
    for ext in formats:
        for suffix in (ext, ext.upper()):
            for dots in range(1, 7):
                pattern = r".*\\." * dots + suffix
                paths.append(f'<data android:pathPattern="{pattern}" />')
    types = [f'<data android:mimeType="application/{prefix}{ext}" />'
             for ext in formats for prefix in ("", "x-", "vnd.minecraft.")]
    schemes = ['<data android:scheme="content" />', '<data android:scheme="file" />']
    named = [*schemes, '<data android:host="*" />', *paths]
    filters = []
    for actions, data in [
        (["VIEW"], named),
        (["VIEW"], [*named, '<data android:mimeType="*/*" />']),
        (["VIEW"], [*schemes, *types]),
        (["SEND"], [*types, '<data android:mimeType="application/octet-stream" />',
                    '<data android:mimeType="application/zip" />']),
    ]:
        elements = [f'<action android:name="android.intent.action.{action}" />' for action in actions]
        elements.append('<category android:name="android.intent.category.DEFAULT" />')
        filters.append("<intent-filter>\n" + "\n".join(elements + data) + "\n</intent-filter>")
    return "\n".join(filters)


def prepare(args, apk, stage):
    minimum, target = sdk_levels(args)
    with ZipFile(apk) as archive:
        info = branding(archive)
        short = next((text for text in strings(archive.read("resources.arsc"))
                      if text == info["name"] + " PE"), info["title"])
        package = package_name(archive.read("AndroidManifest.xml")) if args.package is None else args.package
        if len(package) > 223 or not re.fullmatch(r"[a-zA-Z][a-zA-Z0-9_]*(\.[a-zA-Z][a-zA-Z0-9_]*)+", package):
            raise ValueError("Expected a package name like org.example.game")
        drawable = stage / "res/drawable-nodpi"
        drawable.mkdir(parents=True)
        icons(archive, drawable)
        extract(archive, stage / "assets")
    manifest = Path(__file__).parents[1] / "shell/android/AndroidManifest.xml"
    (stage / "AndroidManifest.xml").write_text(manifest.read_text(encoding="utf-8").format(
        package=package, version=VERSION, title=quoteattr(short), minimum=minimum, target=target,
        theme="Theme.NoTitleBar.Fullscreen" if minimum < 21 else "Theme.Material.NoActionBar.Fullscreen",
        imports=import_filters()
    ), encoding="utf-8")
    return info, minimum


def compile_game(root, platform, work, minimum, toolchain):
    cpu, abi, triple = TARGETS[platform]
    _, compiler, _, _, crypto = toolchain
    work.mkdir(exist_ok=True)
    library = work / "libsynonim.so"
    if abi == "armeabi":
        ndk = compiler.parents[4]
        cc, exe = "gcc", legacy.PREFIX + "gcc" + EXE
        options = legacy.options(ndk.as_posix(), triple, minimum)
        flags = " ".join(f'"{arg}"' for arg in options)
        flags += " -Dz_crc_t=uLongf"
        api = legacy.platform_api(minimum)
        if minimum < 21:
            flags += f' -include "{(root / "shell/android/legacy.h").as_posix()}"'
        sysroot = ndk / f"platforms/android-{api}/arch-arm"
        link = f'{options[0]} -mfloat-abi=soft -fuse-ld=bfd --sysroot="{sysroot.as_posix()}"'
    else:
        cc, exe = "clang", "clang" + EXE
        flags = link = f"--target={triple}{minimum}"
    command = [
        "nim", "c", "--skipParentCfg", "--skipProjCfg", "--hints:off", "--warnings:off",
        "--path:src", "--path:src/gen", "--os:android", f"--cpu:{cpu}", f"--cc:{cc}",
        f"--{cc}.path:{compiler}", f"--{cc}.exe:{exe}", f"--{cc}.linkerexe:{exe}",
        "--noMain:on", "--threads:on", "--mm:atomicArc", "-d:nimNoAtomicArcFastPath",
        "-d:nbThreads", "-d:release", "--checks:off", "--opt:speed", "--stackTrace:off",
        "--lineTrace:off", f"--passC:{flags} -fPIC -ffp-contract=off -fwrapv -fvisibility=hidden",
        f"--passL:{link} -shared -Wl,--no-undefined,-soname,libsynonim.so,-z,max-page-size=16384",
        f'--passL:"{crypto.as_posix()}" -landroid -lm -latomic -ldl -llog',
        f"--parallelBuild:{jobs()}",
        f"--nimcache:{work / 'nim'}", f"--out:{library}", "src/android.nim",
    ]
    if minimum < 18:
        command.insert(-1, "-d:legacyGles")
    run(command, cwd=root, compiler=platform)
    bits, machine = {"arm": (1, 40), "arm64": (2, 183), "i386": (1, 3), "amd64": (2, 62)}[cpu]
    with library.open("rb") as stream:
        header = stream.read(20)
    if header[:6] != b"\x7fELF" + bytes((bits, 1)) or header[16:20] != struct.pack("<HH", 3, machine):
        raise RuntimeError(f"Unexpected Android library architecture for {abi}")
    if abi == "armeabi":
        legacy.verify(compiler, library, triple)
    return library


def resources(root, stage, minimum, toolchain, update):
    java, _, tools, jar, _ = toolchain
    classes = stage / "classes"
    classes.mkdir()
    run([java / f"javac{EXE}", "-source", "8", "-target", "8", "-bootclasspath", str(jar) + os.pathsep + str(tools / "core-lambda-stubs.jar"),
         "-encoding", "UTF-8", "-d", classes, *sorted((root / "shell/android").glob("*.java"))])
    update(1, 5)
    with ZipFile(stage / "classes.jar", "w") as archive:
        for path in classes.rglob("*.class"):
            archive.write(path, path.relative_to(classes).as_posix())
    run([java / f"java{EXE}", "-cp", tools / "lib/d8.jar", "com.android.tools.r8.D8",
         "--min-api", str(minimum), "--lib", jar, "--output", stage, stage / "classes.jar"])
    update(2, 5)
    aapt = tools / f"aapt2{EXE}"
    run([aapt, "compile", "--dir", "res", "-o", "res.zip"], cwd=stage)
    update(3, 5)
    run([aapt, "link", "-I", jar, "--manifest", "AndroidManifest.xml", "-o",
         "base.apk", "res.zip"], cwd=stage)
    update(4, 5)
    with ZipFile(stage / "base.apk", "a", compression=ZIP_DEFLATED) as archive:
        archive.write(stage / "classes.dex", "classes.dex")
        archive.write(root / "shell/android/openssl.txt", "licenses/openssl.txt")
        paths = sorted((stage / "assets").rglob("*"))
        for index, path in enumerate(paths):
            update(4 * len(paths) + index, 5 * len(paths))
            if path.is_file():
                archive.write(path, path.relative_to(stage).as_posix())


def sign(stage, cache, abi, library, filename, toolchain):
    java, compiler, tools, _, _ = toolchain
    stripped = stage / "libsynonim.so"
    strip = legacy.PREFIX + "strip" if abi == "armeabi" else "llvm-strip"
    run([compiler / (strip + EXE), "--strip-unneeded", "-o", stripped, library])
    with ZipFile(stage / "base.apk", "a", compression=ZIP_DEFLATED) as archive:
        archive.write(stripped, f"lib/{abi}/libsynonim.so")
    run([tools / f"zipalign{EXE}", "-P", "16", "4", "base.apk", "aligned.apk"], cwd=stage)
    key = cache / "android-debug.jks"
    if not key.exists():
        with TemporaryDirectory(dir=cache) as tmp:
            candidate = Path(tmp) / key.name
            run([java / f"keytool{EXE}", "-genkeypair", "-keystore", candidate,
                     "-alias", "androiddebugkey", "-storepass", "android", "-keypass", "android",
                     "-keyalg", "RSA", "-keysize", "2048", "-validity", "10000",
                     "-dname", "CN=Android Debug,O=Android,C=US"])
            try:
                if os.name == "nt":
                    candidate.rename(key)
                else:
                    os.link(candidate, key)
            except FileExistsError:
                if not key.is_file():
                    raise
    signer = [java / f"java{EXE}", "-jar", tools / "lib/apksigner.jar"]
    run([*signer, "sign", "--ks", key, "--ks-pass", "pass:android", "--v4-signing-enabled",
         "false", "--out", filename, "aligned.apk"], cwd=stage)
    run([*signer, "verify", filename], cwd=stage)
    run([tools / f"zipalign{EXE}", "-c", "-P", "16", "4", filename], cwd=stage)


def build(args, apk, root, work, stage, output, java):
    info, minimum = prepare(args, apk, stage)
    filename = info["name"] + ".apk"
    dest = output / filename
    if dest.resolve() == apk or (dest.exists() and dest.samefile(apk)):
        raise ValueError("Choose an output separate from the source APK")
    abi = TARGETS[args.platform][1]
    with task(f"preparing SDK, NDK and OpenSSL for {args.platform}...") as update:
        toolchain = resolve(temporary() / "android", args.platform, minimum, java, update)
    with task("compiling... > java and resources") as update:
        resources(root, stage, minimum, toolchain, update)
    library = compile_game(root, args.platform, work / f"api-{minimum}", minimum, toolchain)
    with task("preparing signed apk...") as update:
        sign(stage, work.parent, abi, library, filename, toolchain)
        update(1, 2)
        output.mkdir(parents=True, exist_ok=True)
        (stage / filename).replace(dest)
    return dest
