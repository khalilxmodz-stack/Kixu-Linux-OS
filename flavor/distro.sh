#!/bin/sh
set -eu

if [ -z "${ROOTFS:-}" ] || [ ! -d "$ROOTFS" ]; then
    echo "Kixu distro hook: ROOTFS is not available." >&2
    exit 1
fi

for tool in vim gcc g++ make dialog; do
    if [ ! -x "$ROOTFS/usr/bin/$tool" ]; then
        echo "Kixu build error: required tool is missing from rootfs: $tool" >&2
        exit 1
    fi
done

for command in kixu kixu-ui kixu-info kixu-check kixu-save; do
    if [ ! -f "$ROOTFS/usr/local/bin/$command" ]; then
        echo "Kixu build error: command is missing: $command" >&2
        exit 1
    fi
    chmod 0755 "$ROOTFS/usr/local/bin/$command"
done

if [ ! -f "$ROOTFS/etc/kixu/dialogrc" ]; then
    echo "Kixu build error: dark Terminal Studio theme is missing." >&2
    exit 1
fi

echo "Kixu runtime verified: Vim, GCC, G++, Make, Dialog and dark Terminal Studio."
