#!/bin/sh
set -eu

if [ -z "${ROOTFS:-}" ] || [ ! -d "$ROOTFS" ]; then
    echo "Kixu distro hook: ROOTFS is not available." >&2
    exit 1
fi

for tool in vim gcc g++ gcc-83 g++-83 make dialog hcc; do
    if [ ! -x "$ROOTFS/usr/bin/$tool" ]; then
        echo "Kixu build error: required tool is missing from rootfs: $tool" >&2
        exit 1
    fi
done

# HCC invokes the system C linker by the conventional name "cc".
if [ ! -x "$ROOTFS/usr/bin/cc" ]; then
    ln -sf gcc "$ROOTFS/usr/bin/cc"
fi

for command in kixu kixu-ui kixu-info kixu-check kixu-save kixu-holyc; do
    if [ ! -f "$ROOTFS/usr/local/bin/$command" ]; then
        echo "Kixu build error: command is missing: $command" >&2
        exit 1
    fi
    chmod 0755 "$ROOTFS/usr/local/bin/$command"
done

for file in /usr/include/tos.HH /usr/lib/libtos.a /usr/share/doc/hcc/COPYING; do
    if [ ! -s "$ROOTFS$file" ]; then
        echo "Kixu build error: HolyC runtime file is missing: $file" >&2
        exit 1
    fi
done

if [ ! -f "$ROOTFS/etc/kixu/dialogrc" ]; then
    echo "Kixu build error: dark Terminal Studio theme is missing." >&2
    exit 1
fi

# Metier's stock file-search line breaks on the BIOS GRUB loader in this
# hybrid image: its embedded prefix resolves the search path incorrectly.
# Search for the ISO volume label instead of searching for the kernel file.
FLAVOR_DIR=$(dirname "$ROOTFS")
GRUB_CFG="$FLAVOR_DIR/rootcd/boot/grub/grub.cfg"
if [ ! -f "$GRUB_CFG" ]; then
    echo "Kixu build error: generated GRUB config not found: $GRUB_CFG" >&2
    exit 1
fi
# Replace GRUB's generated root-search command with the ISO's volume label.
# Metier versions differ in option order, so do not match one exact spelling.
awk '
BEGIN {
    print "search --no-floppy --label SLITAZ_KIXU_LINUX_X86_64 --set=root"
}
/^[[:space:]]*search[[:space:]]/ { next }
{ print }
' "$GRUB_CFG" > "$GRUB_CFG.tmp"
mv "$GRUB_CFG.tmp" "$GRUB_CFG"
if ! grep -qF 'search --no-floppy --label SLITAZ_KIXU_LINUX_X86_64 --set=root' "$GRUB_CFG"; then
    echo "Kixu build error: GRUB volume-label search was not applied." >&2
    exit 1
fi

echo "Kixu runtime verified: Vim, GCC 6.3, GCC/G++ 8.3, HCC HolyC, libtos, Make, Dialog and dark Terminal Studio."
