#!/bin/sh
set -eu

ISO=${1:-}
if [ -z "$ISO" ] || [ ! -f "$ISO" ]; then
    echo "Usage: $0 path/to/image.iso" >&2
    exit 2
fi

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
if ! command -v python3 >/dev/null 2>&1; then
    echo "ERROR: python3 is required for a safe in-place GRUB patch." >&2
    exit 1
fi

exec python3 "$ROOT/scripts/patch-iso-grub.py" "$ISO"
