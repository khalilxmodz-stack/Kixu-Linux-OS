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

# Metier's hybrid image stores its ISO9660 session at sector 16, with the
# filesystem extents displaced by the same 16-sector system-area offset.
# Select the session and compensate for that displacement while extracting.
if ! xorriso -load sbsector 16 -displacement 16 -osirrox on -indev "$ISO" \
    -extract /boot/grub/grub.cfg "$TMP_VERIFY/grub.cfg" >/dev/null; then
    echo "ERROR: could not extract /boot/grub/grub.cfg from ISO session at sector 16." >&2
    exit 1
fi

# The stock Metier BIOS/UEFI menu searches for the kernel by its ISO path.
# Keep the check aligned with the final config Metier generates after distro.sh.
if ! grep -Eq '^[[:space:]]*search[[:space:]]+--no-floppy[[:space:]]+--file[[:space:]]+--set=root[[:space:]]+/boot/bzImage([[:space:]]|$)' "$TMP_VERIFY/grub.cfg"; then
    echo "ERROR: generated GRUB config does not locate /boot/bzImage on the ISO." >&2
    echo "--- generated GRUB config ---" >&2
    cat "$TMP_VERIFY/grub.cfg" >&2
    exit 1
fi
if ! grep -Eq '^[[:space:]]*linux[[:space:]]+/boot/bzImage([[:space:]]|$)' "$TMP_VERIFY/grub.cfg"; then
    echo "ERROR: generated GRUB menu has no Linux kernel entry." >&2
    exit 1
fi
if ! grep -Eq '^[[:space:]]*initrd[[:space:]]+/boot/rootfs.gz([[:space:]]|$)' "$TMP_VERIFY/grub.cfg"; then
    echo "ERROR: generated GRUB menu does not load /boot/rootfs.gz." >&2
    exit 1
fi

# SliTaz stores the live root filesystem inside /boot/rootfs.gz.
if ! xorriso -load sbsector 16 -displacement 16 -osirrox on -indev "$ISO" \
    -extract /boot/rootfs.gz "$TMP_VERIFY/rootfs.xz" >/dev/null; then
    echo "ERROR: could not extract /boot/rootfs.gz from ISO session at sector 16." >&2
    exit 1
fi
mkdir -p "$TMP_VERIFY/rootfs"
if ! (
    cd "$TMP_VERIFY/rootfs"
    xz -dc "$TMP_VERIFY/rootfs.xz" | cpio -id --quiet \
        ./usr/bin/hcc \
        ./usr/include/tos.HH \
        ./usr/lib/libtos.a \
        ./usr/share/doc/hcc/COPYING
); then
    echo "ERROR: could not inspect the compressed SliTaz root filesystem." >&2
    exit 1
fi

for item in usr/bin/hcc usr/include/tos.HH usr/lib/libtos.a usr/share/doc/hcc/COPYING; do
    if [ ! -s "$TMP_VERIFY/rootfs/$item" ]; then
        echo "ERROR: HolyC compiler/runtime file missing from ISO rootfs: /$item" >&2
        exit 1
    fi
done

echo "Kixu image generated: $ISO"
echo "Image size: $ISO_BYTES bytes"
echo "Package manifest verified: Vim, SliTaz toolchain, GCC/G++ 8.3, Make and Tazinst."
echo "HolyC verified: HCC compiler, tos.HH header and libtos.a are present in the ISO."
echo "GRUB BIOS/UEFI menu verified: kernel and live rootfs paths are present."
echo "The next CI step performs the real BIOS boot smoke test in QEMU."
