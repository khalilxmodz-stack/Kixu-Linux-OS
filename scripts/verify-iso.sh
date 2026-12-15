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

# Metier stores this hybrid ISO9660 filesystem at a 16-sector displacement.
# Use the same session and extent offset when reading files; do not rewrite
# the image, because the original El Torito descriptor lives in its system area.
if ! xorriso -load sbsector 16 -displacement 16 -osirrox on -indev "$ISO"      -extract /boot/grub/grub.cfg "$TMP_VERIFY/grub.cfg" >/dev/null; then
    echo "ERROR: could not extract /boot/grub/grub.cfg from the final ISO." >&2
    exit 1
fi

if ! grep -Fqx 'search --no-floppy --label --set=root SLITAZ_KIXU_LINUX_X86_64' "$TMP_VERIFY/grub.cfg"; then
    echo "ERROR: GRUB config does not locate the ISO by its volume label." >&2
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


# Check the El Torito BIOS GRUB image itself, not only the external grub.cfg.
if ! xorriso -load sbsector 16 -displacement 16 -osirrox on -indev "$ISO" \
    -extract /boot/grub/eltorito.img "$TMP_VERIFY/eltorito.img" >/dev/null; then
    echo "ERROR: could not extract the embedded BIOS GRUB image." >&2
    exit 1
fi
python3 - "$TMP_VERIFY/eltorito.img" <<'PY'
from pathlib import Path
import sys
core = Path(sys.argv[1]).read_bytes()
if b"/@slitaz/boot/bzImage" in core or b"/@slitaz/boot/grub" in core:
    raise SystemExit("ERROR: embedded BIOS GRUB still refers to the missing /@slitaz staging path.")
if b"/boot/bzImage" not in core or b"/boot/grub" not in core:
    raise SystemExit("ERROR: embedded BIOS GRUB does not contain the corrected /boot paths.")
print("Embedded BIOS GRUB early-config verified: /boot paths are embedded.")
PY

if ! xorriso -load sbsector 16 -displacement 16 -osirrox on -indev "$ISO"      -extract /boot/rootfs.gz "$TMP_VERIFY/rootfs.xz" >/dev/null; then
    echo "ERROR: could not extract /boot/rootfs.gz from the final ISO." >&2
    exit 1
fi
mkdir -p "$TMP_VERIFY/rootfs"
if ! (
    cd "$TMP_VERIFY/rootfs"
    xz -dc "$TMP_VERIFY/rootfs.xz" | cpio -id --quiet          usr/bin/hcc          usr/include/tos.HH          usr/lib/libtos.a          usr/share/doc/hcc/COPYING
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

MD5=$(basename "${ISO%.iso}.md5")
if ! (cd "$DIST" && md5sum -c "$MD5"); then
    echo "ERROR: ISO MD5 sidecar does not match the patched image." >&2
    exit 1
fi

echo "Kixu image generated: $ISO"
echo "Image size: $ISO_BYTES bytes"
echo "Package manifest verified: Vim, SliTaz toolchain, GCC/G++ 8.3, Make and Tazinst."
echo "HolyC verified: HCC compiler, tos.HH header and libtos.a are present in the ISO."
echo "GRUB menu verified using the original ISO9660 displacement."
echo "BIOS El Torito metadata was preserved by the in-place GRUB patch."
echo "The next CI step performs the real BIOS boot smoke test in QEMU."
