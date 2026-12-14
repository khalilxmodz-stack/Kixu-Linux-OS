#!/bin/sh
set -eu

ISO=${1:-}
if [ -z "$ISO" ] || [ ! -f "$ISO" ]; then
    echo "Usage: $0 path/to/image.iso" >&2
    exit 2
fi

WORK=$(mktemp -d "${TMPDIR:-/tmp}/kixu-grub-patch.XXXXXX")
PATCHED="$ISO.kixu-patched"
trap 'rm -rf "$WORK" "$PATCHED"' EXIT HUP INT TERM

cat > "$WORK/grub.cfg" <<'GRUB'
# Kixu Linux boot menu.
# Use the ISO volume label rather than a file search: the BIOS GRUB core
# must not inherit the build-host staging path (/@slitaz/...).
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

# Replace only the GRUB menu inside the ISO. Replay the original boot setup
# so the BIOS El Torito image, hybrid MBR and appended EFI system partition
# remain attached to the rebuilt image.
if ! xorriso -indev "$ISO" -outdev "$PATCHED" \
    -map "$WORK/grub.cfg" /boot/grub/grub.cfg \
    -boot_image any replay -commit -end; then
    echo "ERROR: could not replace the GRUB menu while preserving ISO boot metadata." >&2
    exit 1
fi

if [ ! -s "$PATCHED" ]; then
    echo "ERROR: xorriso did not produce the patched ISO." >&2
    exit 1
fi

mv "$PATCHED" "$ISO"
echo "Patched GRUB menu in-place: $ISO"
echo "BIOS/UEFI root lookup now uses ISO label SLITAZ_KIXU_LINUX_X86_64."
