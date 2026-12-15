import re
import struct
from pathlib import Path
from zipfile import BadZipFile, ZipFile

from tools.hud import install_hud
from tools.progress import task


VERSION = "1.1.5.0"
FOLDERS = {"behavior_packs", "commands", "resource_packs", "sounds", "store", "structures"}
FILES = {"background.images", "Empty.txt", "startup.images", "uniforms.json"}
EXTENSIONS = {
    ".fontdata", ".fragment", ".fsb", ".h", ".jpg", ".json", ".lang", ".material",
    ".nbt", ".png", ".tga", ".txt", ".vertex", ".zipe",
}


def strings(blob: bytes):
    # the first chunk contains the android string pool
    offset = struct.unpack_from("<H", blob, 2)[0]
    kind, header, size, count, _, flags, start = struct.unpack_from("<HH5I", blob, offset)
    if kind != 1 or offset + size > len(blob) or header + count * 4 > start or start > size:
        raise ValueError("Invalid Android string pool")
    for index in range(count):
        entry = struct.unpack_from("<I", blob, offset + header + index * 4)[0]
        pos = offset + start + entry
        if flags & 0x100:
            pos += 2 if blob[pos] & 0x80 else 1
            length = blob[pos]
            if length & 0x80:
                pos += 1
                length = ((length & 0x7f) << 8) | blob[pos]
            yield blob[pos + 1:pos + 1 + length].decode("utf-8", "replace")
        else:
            length = struct.unpack_from("<H", blob, pos)[0]
            if length & 0x8000:
                pos += 2
                length = ((length & 0x7fff) << 16) | struct.unpack_from("<H", blob, pos)[0]
            yield blob[pos + 2:pos + 2 + length * 2].decode("utf-16le", "replace")


def branding(archive: ZipFile) -> dict:
    if VERSION not in strings(archive.read("AndroidManifest.xml")):
        raise ValueError(f"Expected an original {VERSION} APK")
    for path in ("startup.images", "uniforms.json", "resource_packs/vanilla/manifest.json",
                 "resource_packs/vanilla/ui/start_screen.json"):
        archive.getinfo("assets/" + path)
    locale = archive.read("assets/resource_packs/vanilla/texts/en_US.lang").decode("utf-8-sig")
    labels = dict(line.split("=", 1) for line in locale.splitlines() if "=" in line)
    name = labels["resourcePack.vanilla.name"].strip()
    copyright = labels["menu.copyright"].strip()
    company = copyright.lstrip("© ").strip()
    titles = [s for s in strings(archive.read("resources.arsc")) if s.startswith(name + " - ")]
    if not titles or not re.fullmatch(r"[A-Za-z][A-Za-z0-9 ]*", name):
        raise ValueError("Missing application name in APK")
    # the demo label includes an extra suffix
    title = min(titles, key=len)
    if not re.fullmatch(r"[\w -]+", title) or not re.fullmatch(r"©[\w ]+", copyright):
        raise ValueError("Unexpected application labels in APK")
    return dict(name=name, title=title, exe=name + ".exe", copyright=copyright, company=company)


def icons(archive: ZipFile, assets: Path) -> bytes:
    images = {}
    for entry in archive.infolist():
        if not re.fullmatch(r"res/drawable-[a-z]+dpi-v4/icon\.png", entry.filename):
            continue
        png = archive.read(entry)
        width, height = struct.unpack_from(">II", png, 16)
        if not png.startswith(b"\x89PNG\r\n\x1a\n") or not 0 < width == height <= 256:
            raise ValueError("Invalid application icon")
        images[width] = png
    if not images:
        raise ValueError("Missing application icons in APK")
    directory = bytearray(struct.pack("<HHH", 0, 1, len(images)))
    payload = bytearray()
    offset = 6 + 16 * len(images)
    for size, png in sorted(images.items()):
        edge = size % 256
        directory.extend(struct.pack("<BBBBHHII", edge, edge, 0, 0, 1, 32, len(png), offset))
        payload.extend(png)
        offset += len(png)
    (assets / "icon.png").write_bytes(images[max(images)])
    return bytes(directory + payload)


def resources(info: dict, cache: Path, icon: bytes) -> Path:
    cache.mkdir(parents=True, exist_ok=True)
    (cache / "icon.ico").write_bytes(icon)
    version = VERSION.replace(".", ",")
    rc = cache / "app.rc"
    rc.write_text(f'''#pragma code_page(65001)
1 ICON "icon.ico"
1 VERSIONINFO
 FILEVERSION {version}
 PRODUCTVERSION {version}
 FILEOS 0x40004
 FILETYPE 1
BEGIN
    BLOCK "StringFileInfo"
    BEGIN
        BLOCK "040904B0"
        BEGIN
            VALUE "CompanyName", "{info['company']}"
            VALUE "FileDescription", "{info['title']}"
            VALUE "FileVersion", "{VERSION}"
            VALUE "InternalName", "{info['name']}"
            VALUE "LegalCopyright", "{info['copyright']}"
            VALUE "OriginalFilename", "{info['exe']}"
            VALUE "ProductName", "{info['title']}"
            VALUE "ProductVersion", "{VERSION}"
        END
    END
    BLOCK "VarFileInfo"
    BEGIN
        VALUE "Translation", 0x409, 1200
    END
END
''', encoding="utf-8")
    return rc


def extract(archive: ZipFile, data: Path):
    with task(f"reading {Path(archive.filename).name}...") as update:
        extract_assets(archive, data, update)


def extract_assets(archive, data, update):
    data.mkdir(parents=True, exist_ok=True)
    root = data.resolve()
    created = {data}
    skin_textures = set()
    entries = archive.infolist()
    for index, entry in enumerate(entries):
        update(index, len(entries))
        if entry.is_dir() or not entry.filename.startswith("assets/"):
            continue
        parts = entry.filename.split("/")[1:]
        if parts[:2] in (["resource_packs", "education"], ["resource_packs", "vanilla_vr"]):
            continue
        if parts == ["resource_packs", "vanilla", "ui", "test_anims_screen.json"]:
            continue
        if len(parts) == 1:
            if parts[0] not in FILES:
                continue
        elif parts[0] not in FOLDERS or Path(parts[-1]).suffix not in EXTENSIONS:
            continue
        if any(not part or part.endswith((".", " ")) or re.search(r'[\\:*?"<>|]', part) for part in parts):
            raise ValueError(f"Invalid asset path {entry.filename}")
        target = data.joinpath(*parts)
        if target.parent not in created:
            if not target.parent.resolve().is_relative_to(root):
                raise ValueError(f"Invalid asset directory {target.parent}")
            target.parent.mkdir(parents=True, exist_ok=True)
            created.add(target.parent)
        if target.is_symlink():
            raise ValueError(f"Unexpected symbolic link {target}")
        content = archive.read(entry)
        target.write_bytes(content)
        if parts[:3] == ["resource_packs", "skins", "skinpacks"] and parts[-1].endswith(".png"):
            if content.startswith(b"\x89PNG\r\n\x1a\n") and len(content) >= 33:
                skin_textures.add("/".join(parts))
    index_path = data / "skintextures.txt"
    if index_path.is_symlink():
        raise ValueError(f"Unexpected symbolic link {index_path}")
    index_path.write_bytes("\n".join(sorted(skin_textures)).encode("utf-8"))
    install_hud(data / "resource_packs/vanilla")
    if not (data / "Empty.txt").exists():
        (data / "Empty.txt").touch()


def prepare(apk: Path, output: Path, cache: Path, *, windows=True) -> dict:
    assets = output / "assets"
    try:
        with ZipFile(apk) as archive:
            info = branding(archive)
            assets.mkdir(parents=True, exist_ok=True)
            icon = icons(archive, assets)
            if windows:
                (assets / "icon.ico").write_bytes(icon)
                info["rc"] = resources(info, cache, icon)
            else:
                info["exe"] = info["name"]
            for key in ("title", "copyright"):
                (assets / f"{key}.txt").write_text(info[key], encoding="utf-8")
            extract(archive, output / "data")
            return info
    except (BadZipFile, KeyError, IndexError, struct.error) as error:
        raise ValueError(f"Invalid or incomplete APK {apk.name} ({error})") from error
