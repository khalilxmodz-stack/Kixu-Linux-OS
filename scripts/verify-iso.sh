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

TMP_VERIFY=$(mktemp -d "${TMPDIR:-/tmp}/kixu-iso-verify.XXXXXX")
trap 'rm -rf "$TMP_VERIFY"' EXIT HUP INT TERM
if ! xorriso -osirrox on -indev "$ISO" -extract /boot/grub/grub.cfg "$TMP_VERIFY/grub.cfg" >/dev/null 2>&1; then
    echo "ERROR: could not extract GRUB configuration from ISO." >&2
    exit 1
fi
if ! grep -Fqx 'search --no-floppy --label SLITAZ_KIXU_LINUX_X86_64 --set=root' "$TMP_VERIFY/grub.cfg"; then
    echo "ERROR: ISO GRUB config does not search for the Kixu volume label." >&2
    exit 1
fi

for item in "usr/bin/hcc" "usr/include/tos.HH" "usr/lib/libtos.a" "usr/share/doc/hcc/COPYING"; do
    target="$TMP_VERIFY/${item##*/}"
    if ! xorriso -osirrox on -indev "$ISO" -extract "/$item" "$target" >/dev/null 2>&1 || [ ! -s "$target" ]; then
        echo "ERROR: HolyC compiler/runtime file missing from ISO: /$item" >&2
        exit 1
    fi
done

echo "Kixu image generated: $ISO"
echo "Image size: $ISO_BYTES bytes"
echo "Package manifest verified: Vim, SliTaz toolchain, GCC/G++ 8.3, Make and Tazinst."
echo "HolyC verified: HCC compiler, tos.HH header and libtos.a are present in the ISO."
echo "GRUB BIOS config uses the Kixu ISO volume label."
echo "The next CI step performs the real BIOS boot smoke test in QEMU."
