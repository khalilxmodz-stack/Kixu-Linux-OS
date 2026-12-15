#!/usr/bin/env python3
"""Patch Metier BIOS GRUB early-config and embed filesystem-label search support."""
from __future__ import annotations

import re
import sys
from pathlib import Path

OLD_KERNEL = "/@slitaz/boot/bzImage"
OLD_GRUB = "/@slitaz/boot/grub"
LABEL = "SLITAZ_KIXU_LINUX_X86_64"
NEW_PREFIX = r"set prefix=(\$root)/boot/grub"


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
    old_matches = [
        i for i, line in enumerate(lines)
        if "search --no-floppy --file --set=root" in line and OLD_KERNEL in line
    ]
    new_matches = [
        i for i, line in enumerate(lines)
        if "search --no-floppy --label --set=root " + LABEL in line
        and NEW_PREFIX in line
    ]

    if len(old_matches) == 1:
        i = old_matches[0]
        if OLD_GRUB not in lines[i]:
            raise RuntimeError("Unexpected GRUB prefix in the Metier BIOS early-config")
        indent = lines[i][:len(lines[i]) - len(lines[i].lstrip())]
        ending = newline_of(lines[i])
        lines[i] = (
            indent
            + "search --no-floppy --label --set=root "
            + LABEL
            + " && "
            + NEW_PREFIX
            + ending
        )
        print("Patched BIOS early-config to find the ISO by label: " + LABEL)
    elif len(old_matches) == 0 and len(new_matches) == 1:
        print("BIOS early-config already searches for ISO label " + LABEL)
    else:
        raise RuntimeError(
            "Expected one BIOS early-config line (old="
            + str(len(old_matches))
            + ", corrected="
            + str(len(new_matches))
            + ")"
        )

    output_matches = [
        i for i, line in enumerate(lines)
        if '-o "$ROOTCD/boot/grub/eltorito.img"' in line
    ]
    if len(output_matches) != 1:
        raise RuntimeError(
            "Expected one grub-mkimage BIOS output argument; found "
            + str(len(output_matches))
        )
    start = output_matches[0]
    end_candidates = [
        i for i in range(start + 1, len(lines))
        if "grub-mkimage i386-pc-eltorito failed" in lines[i]
    ]
    if not end_candidates:
        raise RuntimeError("Could not locate the end of the BIOS grub-mkimage command")
    end = end_candidates[0]
    module_lines = [
        i for i in range(start + 1, end)
        if re.search(r"\biso9660\b", lines[i])
        and re.search(r"\blinux\b", lines[i])
        and re.search(r"\bnormal\b", lines[i])
        and not lines[i].lstrip().startswith("#")
    ]
    if len(module_lines) != 1:
        excerpt_start = max(0, start - 18)
        excerpt_end = min(len(lines), end + 3)
        excerpt = "".join(lines[excerpt_start:excerpt_end])
        raise RuntimeError(
            "Expected one BIOS GRUB module list containing iso9660, linux and normal; found "
            + str(len(module_lines))
            + "\\n--- Metier BIOS grub-mkimage source excerpt ---\\n"
            + excerpt
            + "\\n--- end excerpt ---"
        )
    mi = module_lines[0]
    if not re.search(r"\bsearch_label\b", lines[mi]):
        ending = newline_of(lines[mi])
        body = lines[mi][:-len(ending)] if ending else lines[mi]
        if "||" in body:
            left, right = body.split("||", 1)
            body = left.rstrip() + " search_label ||" + right
        elif body.rstrip().endswith("\\"):
            body = body.rstrip()[:-1].rstrip() + " search_label \\"
        else:
            body = body.rstrip() + " search_label"
        lines[mi] = body + ending
        print("Added search_label to the embedded BIOS GRUB modules")
    else:
        print("BIOS GRUB module list already includes search_label")

    updated = "".join(lines)
    if OLD_KERNEL in updated or OLD_GRUB in updated:
        raise RuntimeError("A stale /@slitaz staging path remains in the BIOS GRUB builder")
    if not any(
        "search --no-floppy --label --set=root " + LABEL in line for line in lines
    ):
        raise RuntimeError("Corrected ISO label search is missing after patching")
    if not re.search(r"\bsearch_label\b", lines[mi]):
        raise RuntimeError("search_label is not present in the BIOS grub-mkimage module list")

    path.write_text(updated, encoding="utf-8")
    print("Verified BIOS early-config and search_label module before GRUB image generation.")
    return 0


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except Exception as exc:
        print("ERROR: " + str(exc), file=sys.stderr)
        raise SystemExit(1)
