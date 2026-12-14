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

if ! command -v isoinfo >/dev/null 2>&1; then
    echo "ERROR: isoinfo is required (install genisoimage)." >&2
    exit 1
fi

ISO_TYPE=$(file -b "$ISO")
printf 'ISO type: %s\n' "$ISO_TYPE"
printf '%s\n' "$ISO_TYPE" | grep -qi 'ISO 9660' || {
    echo "ERROR: output is not recognized as an ISO 9660 filesystem." >&2
    exit 1
}

ISO_META=$(isoinfo -d -i "$ISO" 2>&1)
printf '%s\n' "$ISO_META" | grep -qi 'Volume id' || {
    echo "ERROR: could not read ISO volume descriptor." >&2
    printf '%s\n' "$ISO_META" >&2
    exit 1
}
printf '%s\n' "$ISO_META" | grep -Eqi 'Eltorito|El Torito' || {
    echo "ERROR: El Torito boot record is missing." >&2
    printf '%s\n' "$ISO_META" >&2
    exit 1
}

ISO_FILES=$(isoinfo -f -i "$ISO" 2>&1)
printf '%s\n' "$ISO_FILES" | grep -qi 'bzimage' || {
    echo "ERROR: Linux kernel bzImage is missing from ISO. File listing:" >&2
    printf '%s\n' "$ISO_FILES" >&2
    exit 1
}
printf '%s\n' "$ISO_FILES" | grep -qi 'rootfs.gz' || {
    echo "ERROR: live rootfs.gz is missing from ISO. File listing:" >&2
    printf '%s\n' "$ISO_FILES" >&2
    exit 1
}

echo "Found kernel and live root filesystem in ISO."
echo "Checking hybrid BIOS/UEFI boot image..."
xorriso -indev "$ISO" -report_el_torito plain

echo "ISO structure and package manifest checks passed: $ISO"
