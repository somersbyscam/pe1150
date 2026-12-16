"""Refresh the Linux SDK lock from distribution indexes and review the diff before publishing."""

import hashlib
from datetime import timedelta
from email.utils import parsedate_to_datetime
import io
import json
import lzma
import tarfile
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
from urllib.request import urlopen


DEBIAN = "https://deb.debian.org/debian"
ALPINE = "https://dl-cdn.alpinelinux.org/alpine/v3.22"
TRIPLES = {
    "amd64": "x86-64-linux-gnu",
    "arm64": "aarch64-linux-gnu",
    "armel": "arm-linux-gnueabi",
    "armhf": "arm-linux-gnueabihf",
    "i386": "i686-linux-gnu",
}


def fetch(url):
    for attempt in range(3):
        try:
            with urlopen(url, timeout=90) as response:
                return response.read()
        except OSError:
            if attempt == 2:
                raise
            time.sleep(2)


def groups(client):
    result = {}
    for host in ("amd64", "arm64"):
        result[host, "runtime"] = (
            "libc6 libgcc-s1 libstdc++6 libgmp10 libisl23 libmpc3 libmpfr6 "
            "libjansson4 libzstd1 zlib1g libbinutils libctf0 libctf-nobfd0"
        ).split()
        for arch, triple in TRIPLES.items():
            if not client and arch not in ("amd64", "arm64"):
                continue
            cross = "" if host == arch else "-" + triple
            result[host, "cc-" + arch] = ["gcc-12" + cross, "cpp-12" + cross, "binutils-" + triple]
            result[arch, "gcc"] = ["libgcc-12-dev"]
            libs = "libc6 libc6-dev linux-libc-dev libgcc-s1 libatomic1 libssl-dev libssl3 zlib1g-dev zlib1g libzstd1"
            if client:
                libs += " libsdl2-dev libsdl2-2.0-0 libegl-dev libegl1 libgles-dev libgles2 libgl-dev libglvnd-dev"
            result[arch, "glibc"] = libs.split()
        for machine in (["x86-64", "i686"] if client else ["x86-64"]):
            result[host, "win-" + machine] = [
                "gcc-mingw-w64-" + machine + "-posix", "gcc-mingw-w64-" + machine + "-posix-runtime",
                "binutils-mingw-w64-" + machine, "mingw-w64-common", "mingw-w64-" + machine + "-dev",
                "zstd", "liblz4-1", "liblzma5",
            ]
    return result


def debian(arch, names, release, snapshot):
    url = f"{DEBIAN}/dists/bookworm/main/binary-{arch}/Packages.xz"
    raw = fetch(url)
    if hashlib.sha256(raw).hexdigest() not in release:
        raise ValueError(f"Stale index for {arch}")
    data = lzma.decompress(raw)
    packages = {}
    for record in data.split(b"\n\n"):
        name = record.partition(b"\n")[0][9:].decode()
        if name not in names:
            continue
        fields = dict(line.split(": ", 1) for line in record.decode().splitlines()
                      if not line.startswith(" ") and ": " in line)
        if fields["Architecture"] not in (arch, "all"):
            raise ValueError(name)
        packages[name] = dict(url=DEBIAN + "/" + fields["Filename"], sha256=fields["SHA256"],
                              snapshot=snapshot, size=int(fields["Size"]),
                              unpacked=int(fields["Installed-Size"]) * 1024)
    if names - packages.keys():
        raise ValueError(f"{arch} missing {names - packages.keys()}")
    return packages


def alpine(arch, client, pool):
    names = "musl musl-dev linux-headers libcrypto3 openssl-dev zlib zlib-dev"
    if client:
        names += " mesa-dev mesa-egl mesa-gles sdl2 sdl2-dev"
    if arch == "armhf":
        names += " gcc libatomic libgcc"
    missing = set(names.split())
    packages = {}
    for repo in ["main", "community"]:
        if not missing:
            break
        base = f"{ALPINE}/{repo}/{arch}"
        with tarfile.open(fileobj=io.BytesIO(fetch(base + "/APKINDEX.tar.gz"))) as archive:
            records = archive.extractfile("APKINDEX").read().decode().split("\n\n")
        for record in records:
            fields = dict(line.split(":", 1) for line in record.splitlines() if ":" in line)
            name = fields.get("P")
            if name not in missing:
                continue
            missing.remove(name)
            url = f"{base}/{name}-{fields['V']}.apk"
            packages[name] = pool.submit(alpine_entry, url, int(fields["S"]), int(fields["I"]))
    if missing:
        raise ValueError(f"{arch} missing {missing}")
    return packages


def alpine_entry(url, size, unpacked):
    raw = fetch(url)
    if len(raw) != size:
        raise ValueError(url)
    return dict(url=url, size=size, unpacked=unpacked, sha256=hashlib.sha256(raw).hexdigest())


def update(directory):
    release = fetch(DEBIAN + "/dists/bookworm/Release").decode()
    date = next(s[6:] for s in release.splitlines() if s.startswith("Date: "))
    snapshot = (parsedate_to_datetime(date) + timedelta(days=1)).strftime("%Y%m%dT000000Z")
    client = (directory / "android.py").exists()
    groups_by_host = groups(client)
    lock = {"groups": {}, "packages": {}}
    for (arch, group), names in groups_by_host.items():
        lock["groups"][f"{arch}/{group}"] = [arch + "/" + name for name in names]
    with ThreadPoolExecutor(4) as pool:
        apks = {arch: alpine(arch, client, pool) for arch in
                (["x86_64", "aarch64", "x86", "armv7", "armhf"] if client else ["x86_64", "aarch64"])}
        for arch in sorted({a for a, _ in groups_by_host}):
            names = {p for (a, _), group in groups_by_host.items() if a == arch for p in group}
            for name, metadata in debian(arch, names, release, snapshot).items():
                lock["packages"][arch + "/" + name] = metadata
        for arch, packages in apks.items():
            group = lock["groups"]["musl/" + arch] = []
            for name, entry in sorted(packages.items()):
                key = f"alpine/{arch}/{name}"
                lock["packages"][key] = entry.result()
                group.append(key)
    (directory / "dependencies.json").write_text(json.dumps(lock, indent=2, sort_keys=True) + "\n", encoding="utf-8")


if __name__ == "__main__":
    update(Path(__file__).resolve().parent)
