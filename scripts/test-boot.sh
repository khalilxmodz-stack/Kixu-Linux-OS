#!/bin/sh
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
BASE=${SLITAZ:-"$ROOT/.build-workspace"}
METIER="$BASE/repos/metier/metier"
ISO=$(find "$ROOT/dist" -maxdepth 1 -type f -name '*.iso' -print | head -n 1)
LOG="$ROOT/dist/qemu-boot.log"

if [ -z "$ISO" ] || [ ! -x "$METIER" ]; then
    echo "ERROR: ISO or metier builder is missing; build the ISO first." >&2
    exit 1
fi
if ! command -v qemu-system-x86_64 >/dev/null 2>&1; then
    echo "ERROR: qemu-system-x86_64 is required for the boot test." >&2
    exit 1
fi

echo "Booting Kixu ISO in serial-console QEMU (BIOS, up to 180 seconds)..."
# The ISO is built with Metier's build-time --serial option, which adds
# console=ttyS0 to the kernel command line. For a headless test, Metier's
# --headless option already connects that serial console to stdout.
# Do not pass emu's separate --serial option here.
set +e
"$METIER" emu "$ISO" --serial --bios --memory 1024 --timeout 180 >"$LOG" 2>&1
status=$?
set -e
cat "$LOG"

# Metier's documented --serial mode explicitly attaches the serial console to this terminal.
# The ISO itself is built with --serial so GRUB and the kernel both target ttyS0.
# Metier/QEMU may return 124 when the expected timeout stops the guest.
if [ "$status" -ne 0 ] && [ "$status" -ne 124 ]; then
    echo "ERROR: QEMU returned status $status" >&2
    exit "$status"
fi

if ! grep -Eqi 'Linux version|Kixu Linux' "$LOG"; then
    echo "ERROR: the Kixu kernel did not appear on the serial console." >&2
    echo "The build-time serial console is enabled; inspect the captured QEMU log above." >&2
    exit 1
fi

# A kernel banner or login prompt alone is not a successful workspace boot.
# The serial getty must autologin and launch the actual Kixu terminal UI.
if ! grep -Fq 'KIXU TERMINAL STUDIO' "$LOG"; then
    echo "ERROR: Kixu Terminal Studio did not start automatically on the live console." >&2
    echo "--- last 100 lines of QEMU log ---" >&2
    tail -n 100 "$LOG" >&2
    exit 1
fi

echo "QEMU BIOS boot smoke test passed: the kernel booted and Kixu Terminal Studio opened automatically."
