#!/bin/sh
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
DIST="$ROOT/dist"

ISO=$(find "$DIST" -maxdepth 1 -type f -name '*.iso' -print | head -n 1)
if [ -z "$ISO" ]; then
    echo "ERROR: no ISO found in $DIST" >&2
    exit 1
fi

PKGS=${ISO%.iso}.pkgs
if [ ! -f "$PKGS" ]; then
    echo "ERROR: package manifest not found: $PKGS" >&2
    exit 1
fi

for package in vim slitaz-toolchain tazinst; do
    if ! grep -qi "^$package[[:space:]]" "$PKGS"; then
        echo "ERROR: expected package missing from ISO manifest: $package" >&2
        exit 1
    fi
done

BOOT_LIST=$(xorriso -indev "$ISO" -ls /boot 2>&1)
printf '%s\n' "$BOOT_LIST" | grep -q 'bzImage' || {
    echo "ERROR: Linux kernel bzImage is missing from ISO." >&2
    exit 1
}
printf '%s\n' "$BOOT_LIST" | grep -q 'rootfs.gz' || {
    echo "ERROR: rootfs.gz is missing from ISO." >&2
    exit 1
}

echo "Checking BIOS/UEFI boot records..."
xorriso -indev "$ISO" -report_el_torito plain

echo "ISO structure and package manifest checks passed: $ISO"
