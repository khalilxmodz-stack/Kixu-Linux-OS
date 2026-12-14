#!/bin/sh
set -eu

if [ -z "${ROOTFS:-}" ] || [ ! -d "$ROOTFS" ]; then
    echo "Kixu distro hook: ROOTFS is not available." >&2
    exit 1
fi

for tool in vim gcc g++ make; do
    if [ ! -x "$ROOTFS/usr/bin/$tool" ]; then
        echo "Kixu build error: required tool is missing from rootfs: $tool" >&2
        exit 1
    fi
done

chmod 0755 \
    "$ROOTFS/usr/local/bin/kixu-info" \
    "$ROOTFS/usr/local/bin/kixu-check" \
    "$ROOTFS/usr/local/bin/kixu-save"

echo "Kixu runtime tools verified: vim, gcc, g++, make."
