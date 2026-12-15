#!/bin/sh
# Called late in SliTaz boot, after system.sh has selected the VGA console
# and /init has added its optional serial getty entry.
set -eu

if grep -q '^ttyS0::respawn:' /etc/inittab 2>/dev/null; then
    temporary="/etc/inittab.kixu.$$"
    if awk '
        /^ttyS0::respawn:/ {
            print "ttyS0::respawn:/sbin/getty -n -l /usr/local/bin/kixu-login 115200 ttyS0 linux"
            found++
            next
        }
        { print }
        END { if (found < 1) exit 1 }
    ' /etc/inittab > "$temporary"; then
        chmod 0644 "$temporary"
        if mv "$temporary" /etc/inittab; then
            # BusyBox init rereads its action table on SIGHUP. The kernel
            # serial console now autologs into Kixu for QEMU diagnostics.
            kill -HUP 1 2>/dev/null || true
        else
            rm -f "$temporary"
            echo "Kixu: could not install the serial getty configuration." >&2
        fi
    else
        rm -f "$temporary"
        echo "Kixu: serial getty was detected but could not be configured." >&2
    fi
fi

exit 0
