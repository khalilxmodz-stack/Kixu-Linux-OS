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

for package in vim slitaz-toolchain gcc83 tazinst; do
    if ! grep -qi "^$package[[:space:]]" "$PKGS"; then
        echo "ERROR: expected package missing from ISO manifest: $package" >&2
        exit 1
    fi
done

ISO_BYTES=$(wc -c < "$ISO" | tr -d ' ')
if [ "$ISO_BYTES" -lt 8000000 ]; then
    echo "ERROR: ISO is unexpectedly small ($ISO_BYTES bytes)." >&2
    exit 1
fi

echo "Kixu image generated: $ISO"
echo "Image size: $ISO_BYTES bytes"
echo "Package manifest verified: Vim, SliTaz toolchain, GCC/G++ 8.3, Make and Tazinst."
echo "The next CI step performs the real BIOS boot smoke test in QEMU."
