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

for command in kixu kixu-ui kixu-info kixu-check kixu-save kixu-holyc kixu-login; do
    if [ ! -f "$ROOTFS/usr/local/bin/$command" ]; then
        echo "Kixu build error: command is missing: $command" >&2
        exit 1
    fi
    chmod 0755 "$ROOTFS/usr/local/bin/$command"
done

if [ -f "$ROOTFS/etc/init.d/local.sh" ]; then
    chmod 0755 "$ROOTFS/etc/init.d/local.sh"
else
    echo "Kixu build error: live-console initialization hook is missing." >&2
    exit 1
fi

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

# Metier writes the final GRUB configuration after this distro hook.
# Do not patch the intermediate rootcd copy here: it is regenerated later.
# scripts/verify-iso.sh validates the final GRUB menu extracted from the ISO,
# and scripts/test-boot.sh confirms that the BIOS loader reaches the kernel in QEMU.

echo "Kixu runtime verified: Vim, GCC 6.3, GCC/G++ 8.3, HCC HolyC, libtos, Make, Dialog and dark Terminal Studio."
