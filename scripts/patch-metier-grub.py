#!/usr/bin/env python3
"""Patch the early BIOS GRUB configuration embedded by the Metier builder."""
from __future__ import annotations

import sys
from pathlib import Path

OLD_KERNEL = "/@slitaz/boot/bzImage"
OLD_GRUB = "/@slitaz/boot/grub"
NEW_KERNEL = "/boot/bzImage"
NEW_GRUB = "/boot/grub"


def main() -> int:
    if len(sys.argv) != 2:
        print("Usage: patch-metier-grub.py path/to/metier/lib/grub.sh", file=sys.stderr)
        return 2

    path = Path(sys.argv[1])
    if not path.is_file():
        raise RuntimeError("Metier GRUB builder not found: " + str(path))

    source = path.read_text(encoding="utf-8")
    lines = source.splitlines(keepends=True)
    old_matches = [i for i, line in enumerate(lines) if "search --no-floppy --file --set=root" in line and OLD_KERNEL in line]
    new_matches = [i for i, line in enumerate(lines) if "search --no-floppy --file --set=root" in line and NEW_KERNEL in line and NEW_GRUB in line]

    if len(old_matches) == 1:
        index = old_matches[0]
        if OLD_GRUB not in lines[index]:
            raise RuntimeError("Unexpected GRUB prefix in Metier BIOS early-config")
        lines[index] = lines[index].replace(OLD_KERNEL, NEW_KERNEL).replace(OLD_GRUB, NEW_GRUB)
        path.write_text("".join(lines), encoding="utf-8")
        print("Patched embedded BIOS GRUB config to search /boot/bzImage and use /boot/grub.")
    elif len(old_matches) == 0 and len(new_matches) == 1:
        print("Embedded BIOS GRUB config already uses the final /boot paths.")
    else:
        raise RuntimeError("Expected exactly one BIOS GRUB early-config line; old matches=" + str(len(old_matches)) + ", corrected matches=" + str(len(new_matches)))

    updated = path.read_text(encoding="utf-8")
    if OLD_KERNEL in updated or OLD_GRUB in updated:
        raise RuntimeError("Invalid /@slitaz staging path remains in Metier BIOS GRUB builder")
    if NEW_KERNEL not in updated or NEW_GRUB not in updated:
        raise RuntimeError("Corrected BIOS GRUB /boot paths were not found after patching")
    return 0


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except Exception as exc:
        print("ERROR: " + str(exc), file=sys.stderr)
        raise SystemExit(1)
