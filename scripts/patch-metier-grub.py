#!/usr/bin/env python3
"""Patch the BIOS El Torito GRUB early-config to locate the kernel file."""
from __future__ import annotations

import sys
from pathlib import Path

EARLY_OPEN = 'cat > "$_gdir/early.cfg" <<EOT'
NEW_EARLY = (
    r"search --no-floppy --file --set=root /boot/bzImage "
    r"&& set prefix=(\$root)/boot/grub"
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

    # Replace the complete embedded config. The kernel is stored at /boot/bzImage
    # in the final ISO; Metier's stock /@slitaz build-tree path is not present there.
    newline = "\r\n" if lines[start].endswith("\r\n") else "\n"
    desired = NEW_EARLY + newline
    previous = "".join(lines[start + 1:end])
    if previous == desired:
        print("BIOS El Torito early.cfg already searches for /boot/bzImage")
    else:
        lines[start + 1:end] = [desired]
        print("Replaced BIOS El Torito early.cfg with a direct /boot/bzImage search")

    early = "".join(lines[start + 1:end])
    expected_search = "search --no-floppy --file --set=root /boot/bzImage"
    if early.count(expected_search) != 1:
        raise RuntimeError("The BIOS early config must search /boot/bzImage exactly once")
    if "@slitaz" in early or "GRUB_MARK" in early or "SLITAZ_KIXU_LINUX_X86_64" in early:
        raise RuntimeError("A stale build-tree or volume-label search remains in BIOS early.cfg")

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
            "Expected one BIOS grub-mkimage module line containing search_fs_file; found "
            + str(len(module_matches))
        )

    module_index = module_matches[0]
    if "search_fs_file" not in lines[module_index]:
        raise RuntimeError("search_fs_file is missing from the BIOS GRUB module list")

    updated = "".join(lines)
    if "@slitaz" in early or "GRUB_MARK" in early:
        raise RuntimeError("Old build-tree paths remain in BIOS early.cfg")
    path.write_text(updated, encoding="utf-8")
    print("Verified BIOS early.cfg searches for the actual kernel path /boot/bzImage.")
    print("Verified the BIOS El Torito search_fs_file module is included.")
    return 0


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except Exception as exc:
        print("ERROR: " + str(exc), file=sys.stderr)
        raise SystemExit(1)
