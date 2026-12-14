#!/bin/sh
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)

required_files="
scripts/build-iso.sh
scripts/verify-iso.sh
overlay/etc/issue
overlay/etc/motd
overlay/usr/local/bin/kixu-info
overlay/usr/local/bin/kixu-check
overlay/usr/local/bin/kixu-save
overlay/usr/share/kixu/examples/hello.c
overlay/usr/share/kixu/examples/hello.cpp
docs/usb-persistence.md
"

for file in $required_files; do
    if [ ! -f "$ROOT/$file" ]; then
        echo "ERROR: missing required file: $file" >&2
        exit 1
    fi
done

for script in scripts/build-iso.sh scripts/check-source.sh scripts/verify-iso.sh \
    overlay/usr/local/bin/kixu-info overlay/usr/local/bin/kixu-check overlay/usr/local/bin/kixu-save
do
    if [ ! -x "$ROOT/$script" ]; then
        echo "ERROR: script is not executable: $script" >&2
        exit 1
    fi
    sh -n "$ROOT/$script"
done

echo "Kixu source checks passed."
