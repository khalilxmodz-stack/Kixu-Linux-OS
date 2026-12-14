#!/bin/sh
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)

required_files="
scripts/build-iso.sh
scripts/verify-iso.sh
scripts/test-boot.sh
flavor/distro.sh
overlay/etc/issue
overlay/etc/motd
overlay/etc/kixu/dialogrc
overlay/etc/skel/.vimrc
overlay/usr/local/bin/kixu
overlay/usr/local/bin/kixu-ui
overlay/usr/local/bin/kixu-info
overlay/usr/local/bin/kixu-check
overlay/usr/local/bin/kixu-save
overlay/usr/share/kixu/examples/hello.c
overlay/usr/share/kixu/examples/hello.cpp
docs/usb-persistence.md
docs/terminal-interface.md
tests/test-samples.sh
tests/test-ui.sh
"

for file in $required_files; do
    if [ ! -f "$ROOT/$file" ]; then
        echo "ERROR: missing required file: $file" >&2
        exit 1
    fi
done

for script in scripts/build-iso.sh scripts/check-source.sh scripts/verify-iso.sh scripts/test-boot.sh \
    flavor/distro.sh tests/test-samples.sh tests/test-ui.sh tests/test-holyc.sh \
    overlay/usr/local/bin/kixu overlay/usr/local/bin/kixu-ui \
    overlay/usr/local/bin/kixu-info overlay/usr/local/bin/kixu-check overlay/usr/local/bin/kixu-save overlay/usr/local/bin/kixu-holyc
do
    sh -n "$ROOT/$script"
done

echo "Kixu source checks passed."
