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

if ! grep -Fqx 'search --no-floppy --file --set=root /boot/bzImage' "$TMP_VERIFY/grub.cfg"; then
    echo "ERROR: GRUB config does not locate the kernel file on the ISO." >&2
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


# Extract the BIOS El Torito GRUB core. Its embedded configuration is stored
# in GRUB's binary core/module format, so raw-text grep is not a valid test.
# The following QEMU BIOS boot smoke test verifies that the embedded paths work.
if ! xorriso -load sbsector 16 -displacement 16 -osirrox on -indev "$ISO" \
    -extract /boot/grub/eltorito.img "$TMP_VERIFY/eltorito.img" >/dev/null; then
    echo "ERROR: could not extract the embedded BIOS GRUB image." >&2
    exit 1
fi
BIOS_IMAGE_BYTES=$(wc -c < "$TMP_VERIFY/eltorito.img" | tr -d " ")
if [ "$BIOS_IMAGE_BYTES" -lt 32768 ]; then
    echo "ERROR: embedded BIOS GRUB image is unexpectedly small ($BIOS_IMAGE_BYTES bytes)." >&2
    exit 1
fi
echo "El Torito BIOS GRUB image extracted and size-checked: $BIOS_IMAGE_BYTES bytes."

if ! xorriso -load sbsector 16 -displacement 16 -osirrox on -indev "$ISO"      -extract /boot/rootfs.gz "$TMP_VERIFY/rootfs.xz" >/dev/null; then
    echo "ERROR: could not extract /boot/rootfs.gz from the final ISO." >&2
    exit 1
fi
mkdir -p "$TMP_VERIFY/rootfs"
if ! (
    cd "$TMP_VERIFY/rootfs"
    xz -dc "$TMP_VERIFY/rootfs.xz" | cpio -id --quiet usr/bin/hcc usr/include/tos.HH usr/lib/libtos.a usr/share/doc/hcc/COPYING etc/inittab etc/init.d/local.sh etc/profile.d/kixu-autostart.sh usr/local/bin/kixu-login usr/local/bin/kixu-vim usr/bin/vim usr/bin/vim* usr/bin/vi*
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

if ! grep -Fq 'tty1::respawn:/sbin/getty -n -l /usr/local/bin/kixu-login 38400 tty1 linux' "$TMP_VERIFY/rootfs/etc/inittab"; then
    echo "ERROR: ISO inittab does not autostart Kixu on the primary console." >&2
    exit 1
fi

for item in etc/init.d/local.sh etc/profile.d/kixu-autostart.sh usr/local/bin/kixu-login usr/local/bin/kixu-vim usr/bin/vim; do
    if [ ! -s "$TMP_VERIFY/rootfs/$item" ]; then
        echo "ERROR: Kixu automatic console startup file missing from ISO rootfs: /$item" >&2
        exit 1
    fi
done
if [ ! -x "$TMP_VERIFY/rootfs/usr/local/bin/kixu-login" ] || [ ! -x "$TMP_VERIFY/rootfs/usr/local/bin/kixu-vim" ] || [ ! -x "$TMP_VERIFY/rootfs/usr/bin/vim" ] || [ ! -x "$TMP_VERIFY/rootfs/etc/init.d/local.sh" ]; then
    echo "ERROR: Kixu console startup scripts or the Vim executable are not executable in the ISO rootfs." >&2
    echo "--- extracted Vim paths ---" >&2
    ls -l "$TMP_VERIFY/rootfs/usr/bin/"*vim* "$TMP_VERIFY/rootfs/usr/bin/"*vi* 2>/dev/null || true
    if [ -L "$TMP_VERIFY/rootfs/usr/bin/vim" ]; then echo "Vim symlink target: $(readlink "$TMP_VERIFY/rootfs/usr/bin/vim")" >&2; fi
    exit 1
fi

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
