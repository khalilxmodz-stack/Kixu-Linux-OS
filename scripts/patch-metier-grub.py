#!/usr/bin/env python3
"""Patch the BIOS El Torito GRUB early-config and required module only."""
from __future__ import annotations

import sys
from pathlib import Path

LABEL = "SLITAZ_KIXU_LINUX_X86_64"
EARLY_OPEN = 'cat > "$_gdir/early.cfg" <<EOT'
NEW_EARLY = (
    "search --no-floppy --label --set=root "
    + LABEL
    + r" && set prefix=(\$root)/boot/grub"
)


def main() -> int:
    if len(sys.argv) != 2:
        print("Usage: patch-metier-grub.py path/to/metier/lib/grub.sh", file=sys.stderr)
        return 2

    path = Path(sys.argv[1])
    if not path.is_file():
        raise RuntimeError("Metier GRUB builder not found: " + str(path))

    lines = path.read_text(encoding="utf-8").splitlines(keepends=True)
    openings = [i for i, line in enumerate(lines) if line.strip() == EARLY_OPEN]
    if len(openings) != 1:
        raise RuntimeError(
            "Expected exactly one BIOS early.cfg heredoc; found " + str(len(openings))
        )

    start = openings[0]
    endings = [
        i for i in range(start + 1, len(lines))
        if lines[i].strip() == "EOT"
    ]
    if not endings:
        raise RuntimeError("Could not find the end of the BIOS early.cfg heredoc")
    end = endings[0]

    # Replace the entire embedded config, not just one legacy search line.
    # Metier currently emits a second fallback pointing into its build tree
    # (/@slitaz/boot); leaving it behind makes GRUB fail after label search.
    newline = "\r\n" if lines[start].endswith("\r\n") else "\n"
    desired = NEW_EARLY + newline
    previous = "".join(lines[start + 1:end])
    if previous == desired:
        print("BIOS El Torito early.cfg already contains only the ISO-label search")
    else:
        lines[start + 1:end] = [desired]
        print("Replaced the complete BIOS El Torito early.cfg with the ISO-label search")

    early = "".join(lines[start + 1:end])
    if early.count("search --no-floppy --label --set=root " + LABEL) != 1:
        raise RuntimeError("Correct ISO-label search is not present exactly once")
    if "@slitaz" in early or "GRUB_MARK" in early or "search --file" in early:
        raise RuntimeError("A stale build-tree search remains in BIOS early.cfg")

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
    if "@slitaz" in early or "GRUB_MARK" in early:
        raise RuntimeError("Old build-tree paths remain in BIOS early.cfg")
    if "search_label" not in lines[module_index]:
        raise RuntimeError("search_label was not included in the BIOS El Torito module list")

    path.write_text(updated, encoding="utf-8")
    print("Verified that BIOS early.cfg contains no legacy fallback path.")
    print("Verified the BIOS El Torito early-config and module list.")
    return 0


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except Exception as exc:
        print("ERROR: " + str(exc), file=sys.stderr)
        raise SystemExit(1)
