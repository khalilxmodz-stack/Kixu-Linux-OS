#!/usr/bin/env python3
"""Patch BIOS GRUB to locate the kernel and explicitly load Kixu's menu."""
from __future__ import annotations

import sys
from pathlib import Path

EARLY_OPEN = 'cat > "$_gdir/early.cfg" <<EOT'
NEW_EARLY_LINES = [
    r"search --no-floppy --file --set=root /boot/bzImage",
    r"set prefix=(\$root)/boot/grub",
    r"configfile (\$root)/boot/grub/grub.cfg",
]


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

    # The boot core must locate the kernel on the final ISO, set the matching
    # GRUB prefix, and explicitly load the menu. Do not rely on implicit normal-mode lookup.
    newline = "\r\n" if lines[start].endswith("\r\n") else "\n"
    desired_lines = [line + newline for line in NEW_EARLY_LINES]
    previous_lines = [line.rstrip("\r\n") for line in lines[start + 1:end]]
    if previous_lines == NEW_EARLY_LINES:
        print("BIOS El Torito early.cfg already loads /boot/grub/grub.cfg explicitly")
    else:
        lines[start + 1:end] = desired_lines
        end = start + 1 + len(desired_lines)
        print("Replaced BIOS El Torito early.cfg with explicit kernel search and configfile")

    early_lines = [
        line.rstrip("\r\n") for line in lines[start + 1:end]
    ]
    if early_lines != NEW_EARLY_LINES:
        raise RuntimeError("BIOS early.cfg does not match the expected three-command boot sequence")
    if any("@slitaz" in line or "GRUB_MARK" in line or "SLITAZ_KIXU_LINUX_X86_64" in line
           for line in early_lines):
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
            "Expected one BIOS grub-mkimage module line containing search_fs_file and configfile; found "
            + str(len(module_matches))
        )

    module_index = module_matches[0]
    # Kixu's GRUB menu selects the serial terminal. The BIOS core must embed
    # both modules or GRUB prints "can't find command serial" at every boot.
    for module in ("serial", "terminal"):
        module_tokens = lines[module_index].replace("\\\\", " ").split()
        if module not in module_tokens:
            lines[module_index] = lines[module_index].replace(
                "configfile", "configfile " + module, 1
            )

    module_tokens = lines[module_index].replace("\\\\", " ").split()
    for module in ("search_fs_file", "configfile", "serial", "terminal"):
        if module not in module_tokens:
            raise RuntimeError("Required BIOS GRUB module is missing: " + module)

    updated = "".join(lines)
    path.write_text(updated, encoding="utf-8")
    print("Verified the BIOS GRUB kernel search, prefix, and explicit configfile command.")
    print("Verified search_fs_file and configfile are included in the BIOS GRUB module list.")
    return 0


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except Exception as exc:
        print("ERROR: " + str(exc), file=sys.stderr)
        raise SystemExit(1)
