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

# The SliTaz image is a hybrid BIOS/UEFI ISO and has an MBR in its system
# area. Some file(1) versions identify that MBR before probing ISO 9660.
# Read the ISO9660 descriptors directly instead of relying on file(1).
ISO_META=$(isoinfo -d -i "$ISO" 2>&1) || {
    echo "ERROR: isoinfo could not read the ISO9660 volume descriptor." >&2
    printf '%s\n' "$ISO_META" >&2
    exit 1
}
printf '%s\n' "$ISO_META" | grep -qi 'Volume id' || {
    echo "ERROR: ISO9660 volume descriptor is missing." >&2
    printf '%s\n' "$ISO_META" >&2
    exit 1
}
printf '%s\n' "$ISO_META" | grep -Eqi 'Eltorito|El Torito' || {
    echo "ERROR: El Torito boot record is missing." >&2
    printf '%s\n' "$ISO_META" >&2
    exit 1
}

ISO_FILES=$(isoinfo -f -i "$ISO" 2>&1) || {
    echo "ERROR: isoinfo could not list ISO files." >&2
    printf '%s\n' "$ISO_FILES" >&2
    exit 1
}
printf '%s\n' "$ISO_FILES" | grep -qi 'BZIMAGE' || {
    echo "ERROR: Linux kernel bzImage is missing from ISO. File listing:" >&2
    printf '%s\n' "$ISO_FILES" >&2
    exit 1
}
printf '%s\n' "$ISO_FILES" | grep -qi 'ROOTFS.GZ' || {
    echo "ERROR: live rootfs.gz is missing from ISO. File listing:" >&2
    printf '%s\n' "$ISO_FILES" >&2
    exit 1
}

echo "ISO9660 descriptors, El Torito boot record, kernel, and rootfs verified."
echo "ISO package manifest verified: $ISO"
