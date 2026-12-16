import os
import shutil
import stat
import tarfile
import zipfile
from pathlib import Path


def checked(root, name):
    path = root / name
    if not path.resolve().is_relative_to(root) or path.is_symlink():
        raise ValueError(f"Unsafe archive entry {name}")
    return path


def link(root, path, target):
    if os.path.isabs(target):
        target = os.path.relpath(root / target.lstrip("/"), path.parent)
    if not (path.parent / target).resolve().is_relative_to(root):
        raise ValueError(f"Unsafe link {path}")
    path.symlink_to(target)


def unpack_zip(source, root):
    root = root.resolve()
    with zipfile.ZipFile(source) as archive:
        for entry in archive.infolist():
            dest = checked(root, entry.filename)
            if entry.is_dir():
                dest.mkdir(parents=True, exist_ok=True)
                continue
            dest.parent.mkdir(parents=True, exist_ok=True)
            mode = entry.external_attr >> 16
            if stat.S_ISLNK(mode):
                link(root, dest, archive.read(entry).decode())
            else:
                with archive.open(entry) as src, dest.open("wb") as out:
                    shutil.copyfileobj(src, out)
                if mode & 0o111:
                    dest.chmod(0o755)


def unpack_tar(stream, root, prefixes=(), package=False):
    root = root.resolve()
    hardlinks = []
    with tarfile.open(fileobj=stream, mode="r|*", ignore_zeros=True) as archive:
        for member in archive:
            name = member.name.removeprefix("./")
            if prefixes and not any(name == p or name.startswith(p + "/") for p in prefixes):
                continue
            if package and (name.startswith(".") or name.startswith(("usr/share/doc/", "usr/share/man/",
                                                                      "usr/share/locale/"))):
                continue
            if member.isdir():
                continue
            path = checked(root, name)
            path.parent.mkdir(parents=True, exist_ok=True)
            if member.issym():
                link(root, path, member.linkname)
            elif member.islnk():
                hardlinks.append((path, member.linkname))
            elif member.isfile():
                with archive.extractfile(member) as src, path.open("wb") as out:
                    shutil.copyfileobj(src, out)
                path.chmod(0o755 if member.mode & 0o111 else 0o644)
    for path, target in hardlinks:
        os.link(checked(root, target), path)


def unpack_package(path, root, deb):
    with path.open("rb") as stream:
        if deb:
            if stream.read(8) != b"!<arch>\n":
                raise ValueError("Invalid deb archive")
            while True:
                header = stream.read(60)
                if header[58:] != b"\x60\n":
                    raise ValueError("Missing data archive")
                if header.startswith(b"data.tar"):
                    break
                size = int(header[48:58])
                stream.seek(size + size % 2, 1)
        else:
            # alpine packages concatenate several gzip streams
            import gzip
            with gzip.GzipFile(fileobj=stream) as data:
                unpack_tar(data, root, package=True)
            return
        unpack_tar(stream, root, package=True)
