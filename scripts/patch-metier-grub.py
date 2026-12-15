#!/usr/bin/env python3
"""Patch the active Metier BIOS GRUB early-config and its required module."""
from __future__ import annotations

import sys
from pathlib import Path

LABEL = "SLITAZ_KIXU_LINUX_X86_64"
OLD_EARLY = "search --no-floppy --file --set=root $GRUB_MARK"
NEW_EARLY = (
    "search --no-floppy --label --set=root "
    + LABEL
    + r" && set prefix=(\$root)/boot/grub"
)


def newline_of(line: str) -> str:
    return "\r\n" if line.endswith("\r\n") else "\n" if line.endswith("\n") else ""


def main() -> int:
    if len(sys.argv) != 2:
        print("Usage: patch-metier-grub.py path/to/metier/lib/grub.sh", file=sys.stderr)
        return 2

    path = Path(sys.argv[1])
    if not path.is_file():
        raise RuntimeError("Metier GRUB builder not found: " + str(path))

    lines = path.read_text(encoding="utf-8").splitlines(keepends=True)

    old_matches = [i for i, line in enumerate(lines) if OLD_EARLY in line]
    new_matches = [i for i, line in enumerate(lines) if NEW_EARLY in line]
    if len(old_matches) == 1:
        i = old_matches[0]
        indent = lines[i][:len(lines[i]) - len(lines[i].lstrip())]
        ending = newline_of(lines[i])
        lines[i] = indent + NEW_EARLY + ending
        print("Patched the ACTIVE BIOS early.cfg line to search for ISO label " + LABEL)
    elif len(old_matches) == 0 and len(new_matches) == 1:
        print("The active BIOS early.cfg already searches for ISO label " + LABEL)
    else:
        raise RuntimeError(
            "Expected one active early.cfg search line (old="
            + str(len(old_matches))
            + ", corrected="
            + str(len(new_matches))
            + ")"
        )

    # Metier's BIOS grub-mkimage command spans several lines. search_label is
    # a separate GRUB module and must be embedded for --label to work.
    module_matches = [
        i for i, line in enumerate(lines)
        if "search_fs_file" in line and "configfile" in line
        and not line.lstrip().startswith("#")
    ]
    if len(module_matches) != 1:
        raise RuntimeError(
            "Expected one BIOS module-list line containing search_fs_file and configfile; found "
            + str(len(module_matches))
        )
    mi = module_matches[0]
    if "search_label" not in lines[mi]:
        lines[mi] = lines[mi].replace(
            "search_fs_file", "search_fs_file search_label", 1
        )
        print("Added the required search_label module to BIOS grub-mkimage.")
    else:
        print("The BIOS grub-mkimage module list already includes search_label.")

    updated = "".join(lines)
    if OLD_EARLY in updated or updated.count(NEW_EARLY) != 1:
        raise RuntimeError("The active BIOS early.cfg search was not corrected exactly once")
    if "search_label" not in lines[mi]:
        raise RuntimeError("search_label was not added to the BIOS module list")

    path.write_text(updated, encoding="utf-8")
    print("Verified active BIOS early-config and search_label module.")
    return 0


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except Exception as exc:
        print("ERROR: " + str(exc), file=sys.stderr)
        raise SystemExit(1)
