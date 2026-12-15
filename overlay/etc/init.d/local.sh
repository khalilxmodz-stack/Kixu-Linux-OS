#!/bin/sh
# Configure the live consoles before init starts their respawn getty processes.
# This file is run by SliTaz rcS after /init has optionally added the serial getty.

set_getty() {
    device=$1
    replacement=$2
    temporary="/etc/inittab.kixu.$$"

    [ -r /etc/inittab ] || return 1
    if ! awk -v device="$device" -v replacement="$replacement" '
        BEGIN { prefix = device "::respawn:" }
        index($0, prefix) == 1 {
            print replacement
            found = 1
            next
        }
        { print }
        END { if (!found) exit 3 }
    ' /etc/inittab > "$temporary"; then
        rm -f "$temporary"
        return 1
    fi

    if ! cat "$temporary" > /etc/inittab; then
        rm -f "$temporary"
        return 1
    fi
    rm -f "$temporary"
}

if ! set_getty tty1 'tty1::respawn:/sbin/getty -n -l /usr/local/bin/kixu-login 38400 tty1 linux'; then
    echo "Kixu: could not enable automatic Terminal Studio on tty1; standard login remains available." >&2
fi

# SliTaz adds this entry only when a serial port is detected (including QEMU).
# Keep it optional so machines without a UART still boot normally.
if grep -q '^ttyS0::respawn:' /etc/inittab 2>/dev/null; then
    if ! set_getty ttyS0 'ttyS0::respawn:/sbin/getty -n -l /usr/local/bin/kixu-login 115200 ttyS0 linux'; then
        echo "Kixu: could not enable automatic Terminal Studio on the serial console." >&2
    fi
fi

exit 0
