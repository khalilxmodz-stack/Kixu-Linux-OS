#!/bin/sh
set -eu

if [ -z "${ROOTFS:-}" ] || [ ! -d "$ROOTFS" ]; then
    echo "Kixu distro hook: ROOTFS is not available." >&2
    exit 1
fi

chmod 0755 \
    "$ROOTFS/usr/local/bin/kixu-info" \
    "$ROOTFS/usr/local/bin/kixu-check" \
    "$ROOTFS/usr/local/bin/kixu-save"

echo "Kixu runtime commands installed."
