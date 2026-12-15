#!/bin/sh
set -eu

ISO=${1:-}
if [ -z "$ISO" ] || [ ! -f "$ISO" ]; then
    echo "Usage: $0 path/to/image.iso" >&2
    exit 2
fi

ORIGINAL_BYTES=$(wc -c < "$ISO" | tr -d ' ')
if [ "$ORIGINAL_BYTES" -lt 8000000 ]; then
    echo "ERROR: refusing to patch an unexpectedly small source ISO ($ORIGINAL_BYTES bytes)." >&2
    exit 1
fi

WORK=$(mktemp -d "${TMPDIR:-/tmp}/kixu-grub-patch.XXXXXX")
PATCHED="$ISO.kixu-patched"
trap 'rm -rf "$WORK" "$PATCHED"' EXIT HUP INT TERM

cat > "$WORK/grub.cfg" <<'GRUB'
# Kixu Linux boot menu.
# Use the ISO volume label instead of a build-host file-search path.
set default=0
set timeout=5

search --no-floppy --label --set=root SLITAZ_KIXU_LINUX_X86_64
set prefix=($root)/boot/grub

serial --unit=0 --speed=115200
terminal_input serial console
terminal_output serial console

menuentry "Kixu Linux - Live" {
    echo "Loading Kixu Linux..."
    linux /boot/bzImage rw root=/dev/null autologin loglevel=7 console=tty0 console=ttyS0,115200
    initrd /boot/rootfs.gz
}
GRUB

# Metier's source image has its ISO9660 session at sector 16 and its file
# extents displaced by 16 sectors. These options apply only while reading
# that source image. xorriso writes a normalized output image, which it
# subsequently reopens at its normal session start.
if ! xorriso -load sbsector 16 -displacement 16 \
    -indev "$ISO" -outdev "$PATCHED" \
    -map "$WORK/grub.cfg" /boot/grub/grub.cfg \
    -boot_image any replay -commit -end; then
    echo "ERROR: xorriso could not replace GRUB while replaying the hybrid boot setup." >&2
    exit 1
fi

PATCHED_BYTES=$(wc -c < "$PATCHED" | tr -d ' ')
if [ "$PATCHED_BYTES" -lt 8000000 ]; then
    echo "ERROR: patched ISO is unexpectedly small ($PATCHED_BYTES bytes)." >&2
    exit 1
fi

# Prove the normalized patched ISO can be reopened and carries the intended
# GRUB lookup before replacing the original artifact.
if ! xorriso -osirrox on -indev "$PATCHED" \
    -extract /boot/grub/grub.cfg "$WORK/checked-grub.cfg" >/dev/null; then
    echo "ERROR: cannot read GRUB config from the patched ISO session." >&2
    exit 1
fi
if ! grep -Fqx 'search --no-floppy --label --set=root SLITAZ_KIXU_LINUX_X86_64' "$WORK/checked-grub.cfg"; then
    echo "ERROR: patched ISO does not contain the expected label-based GRUB lookup." >&2
    cat "$WORK/checked-grub.cfg" >&2
    exit 1
fi

mv "$PATCHED" "$ISO"
echo "Patched GRUB menu in hybrid ISO: $ISO"
echo "Original size: $ORIGINAL_BYTES bytes; patched size: $PATCHED_BYTES bytes"
echo "BIOS/UEFI root lookup uses ISO label SLITAZ_KIXU_LINUX_X86_64."
