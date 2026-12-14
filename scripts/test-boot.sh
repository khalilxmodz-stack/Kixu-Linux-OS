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

echo "Booting Kixu ISO in headless QEMU (BIOS, 50 seconds)..."
set +e
"$METIER" emu "$ISO" --headless --serial --bios --memory 512 --timeout 50 >"$LOG" 2>&1
status=$?
set -e
cat "$LOG"

# QEMU may return 124 when the expected timeout stops the guest.
if [ "$status" -ne 0 ] && [ "$status" -ne 124 ]; then
    echo "ERROR: QEMU returned status $status" >&2
    exit "$status"
fi

if ! grep -Eqi 'Linux version|Kixu Linux|login:' "$LOG"; then
    echo "ERROR: no Linux boot or login marker was seen in the QEMU log." >&2
    exit 1
fi

echo "QEMU BIOS boot smoke test passed."
