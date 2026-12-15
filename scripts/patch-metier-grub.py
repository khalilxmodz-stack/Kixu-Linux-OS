#!/usr/bin/env python3
"""Patch the BIOS El Torito GRUB early-config and required module only."""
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
    output_matches = [
        i for i, line in enumerate(lines)
        if '-o "$ROOTCD/boot/grub/eltorito.img"' in line
    ]
    if len(output_matches) != 1:
        raise RuntimeError(
            "Expected one BIOS El Torito output argument; found "
            + str(len(output_matches))
        )

    output_index = output_matches[0]
    early_start = max(0, output_index - 20)
    old_matches = [
        i for i in range(early_start, output_index)
        if OLD_EARLY in lines[i]
    ]
    new_matches = [
        i for i in range(early_start, output_index)
        if NEW_EARLY in lines[i]
    ]

    if len(old_matches) == 1:
        i = old_matches[0]
        indent = lines[i][:len(lines[i]) - len(lines[i].lstrip())]
        ending = newline_of(lines[i])
        lines[i] = indent + NEW_EARLY + ending
        print("Patched the BIOS El Torito early.cfg search to use ISO label " + LABEL)
    elif len(old_matches) == 0 and len(new_matches) == 1:
        print("BIOS El Torito early.cfg already searches for ISO label " + LABEL)
    else:
        raise RuntimeError(
            "Expected one early.cfg search near the BIOS El Torito image (old="
            + str(len(old_matches))
            + ", corrected="
            + str(len(new_matches))
            + ")"
        )

    end_candidates = [
        i for i in range(output_index + 1, len(lines))
        if "grub-mkimage i386-pc-eltorito failed" in lines[i]
    ]
    if not end_candidates:
        raise RuntimeError("Could not locate the end of the BIOS grub-mkimage command")
    command_end = end_candidates[0]
    module_matches = [
        i for i in range(output_index + 1, command_end)
        if "search_fs_file" in lines[i] and "configfile" in lines[i]
        and not lines[i].lstrip().startswith("#")
    ]
    if len(module_matches) != 1:
        raise RuntimeError(
            "Expected one BIOS grub-mkimage module line with search_fs_file and configfile; found "
            + str(len(module_matches))
        )

    module_index = module_matches[0]
    if "search_label" not in lines[module_index]:
        lines[module_index] = lines[module_index].replace(
            "search_fs_file", "search_fs_file search_label", 1
        )
        print("Added search_label to the BIOS El Torito GRUB modules")
    else:
        print("BIOS El Torito GRUB modules already include search_label")

    updated = "".join(lines)
    if any(OLD_EARLY in lines[i] for i in range(early_start, output_index)):
        raise RuntimeError("Old file-based search remains in the BIOS El Torito early config")
    if sum(1 for i in range(early_start, output_index) if NEW_EARLY in lines[i]) != 1:
        raise RuntimeError("Corrected ISO-label search is not present exactly once in BIOS early config")
    if "search_label" not in lines[module_index]:
        raise RuntimeError("search_label was not included in the BIOS El Torito module list")

    path.write_text(updated, encoding="utf-8")
    print("Verified the active BIOS El Torito early-config and module list.")
    return 0


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except Exception as exc:
        print("ERROR: " + str(exc), file=sys.stderr)
        raise SystemExit(1)
