#!/usr/bin/env bash
set -eu

guide() {
    cat <<'EOF'
[synonim]
./build.sh -a original.apk [-p platform] [-o directory] [options...]
-a, --apk       > original 1.1.5.0 APK
-o, --output    > release output directory
                  default > build/<platform>
-p, --platform  > build platform
                  default > linux-x64
                  options > windows: win-x64, win-x86
                            linux glibc: linux-x64, linux-x86, linux-armv8, linux-armv7, linux-armv6, linux-armv5
                            linux musl: linux-x64-musl, linux-x86-musl, linux-armv8-musl, linux-armv7-musl, linux-armv6-musl
                            android: android-armv8, android-armv7, android-armv6, android-armv5, android-x64, android-x86
    --package   > android package id
                  default > from apk
    --minsdk    > minimum android api
                  default > 23 (9 for armv5/v6)
    --targetsdk > target android api
                  default > 35 (armv5/v6: 24 for min API 9-13, 27 for 14+)
-?, -h, --help  > get help
missing tools are downloaded to /var/tmp/synonim/
EOF
}

if (( !$# )); then guide; exit; fi
for option in "$@"; do
    case "$option" in -h|--help|'-?'|help|'/?') guide; exit;; esac
done
if [[ $OSTYPE != linux* ]]; then
    echo '[!] error: use a Linux host' >&2
    exit 1
fi
root=${BASH_SOURCE[0]}
if [[ $root == */* ]]; then root=${root%/*}; else root=.; fi
for python in python3 python; do
    if path=$(type -P "$python") && "$path" -c 'import sys; sys.exit(sys.version_info < (3,10))' 2>/dev/null; then
        exec "$path" "$root/tools/release.py" "$@"
    fi
done
echo '[!] error: Python 3.10+ required on PATH' >&2
exit 1
