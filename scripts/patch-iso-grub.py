#!/usr/bin/env python3
"""Patch Kixu's GRUB menu in place without rewriting the hybrid ISO."""
from __future__ import annotations

import hashlib
import struct
import sys
from pathlib import Path

SECTOR = 2048
VOLUME_DESCRIPTOR_SCAN = range(16, 80)

GRUB_CONFIG = b"""# Kixu Linux boot menu.
# Use the ISO volume label instead of a build-host file-search path.
set default=0
set timeout=5

search --no-floppy --label --set=root SLITAZ_KIXU_LINUX_X86_64
set prefix=($root)/boot/grub

serial --unit=0 --speed=115200
terminal_input serial console
terminal_output serial console

menuentry "Kixu Linux - Live" {
    echo "Loading Kixu Linux..."
    linux /boot/bzImage rw root=/dev/null autologin loglevel=7 console=tty0 console=ttyS0,115200
    initrd /boot/rootfs.gz
}
"""


def le32(buf: bytes) -> int:
    return struct.unpack("<I", buf)[0]


def read_at(path: Path, offset: int, length: int) -> bytes:
    with path.open("rb") as stream:
        stream.seek(offset)
        return stream.read(length)


def read_sector(path: Path, lba: int) -> bytes:
    return read_at(path, lba * SECTOR, SECTOR)


def find_pvd(path: Path) -> tuple[int, bytes]:
    for lba in VOLUME_DESCRIPTOR_SCAN:
        block = read_sector(path, lba)
        if len(block) == SECTOR and block[0] == 1 and block[1:6] == b"CD001" and block[6] == 1:
            return lba, block
    raise RuntimeError("Primary ISO9660 volume descriptor was not found in sectors 16..79")


def find_record(path: Path, extent: int, size: int, volume_base: int, wanted: bytes) -> tuple[int, bytes]:
    """Return the absolute byte offset and raw ISO directory record for wanted entry."""
    if size <= 0 or size > 32 * 1024 * 1024:
        raise RuntimeError(f"Refusing suspicious directory size: {size}")
    absolute = (extent + volume_base) * SECTOR
    data = read_at(path, absolute, size)
    pos = 0
    while pos < len(data):
        record_len = data[pos]
        if record_len == 0:
            pos = ((pos // SECTOR) + 1) * SECTOR
            continue
        if record_len < 34 or pos + record_len > len(data):
            raise RuntimeError("Malformed ISO9660 directory record")
        record = data[pos:pos + record_len]
        id_len = record[32]
        identifier = record[33:33 + id_len].upper()
        if identifier.endswith(b";1"):
            identifier = identifier[:-2]
        if identifier == wanted:
            return absolute + pos, record
        pos += record_len
    raise RuntimeError(f"ISO9660 entry not found: {wanted.decode('ascii', 'replace')}")


def main() -> int:
    if len(sys.argv) != 2:
        print(f"Usage: {sys.argv[0]} path/to/image.iso", file=sys.stderr)
        return 2

    iso = Path(sys.argv[1])
    if not iso.is_file() or iso.stat().st_size < 8_000_000:
        raise RuntimeError("Source ISO is missing or unexpectedly small")

    original_size = iso.stat().st_size
    pvd_lba, pvd = find_pvd(iso)

    # Metier's hybrid x86_64 image stores the ISO9660 volume in a region
    # displaced by 16 sectors. File extents are relative to that region.
    volume_base = pvd_lba - 16
    if volume_base < 0 or volume_base > 64:
        raise RuntimeError(f"Unexpected ISO volume base: {volume_base}")
    volume_id = pvd[40:72].decode("ascii", "replace").rstrip()
    if volume_id != "SLITAZ_KIXU_LINUX_X86_64":
        raise RuntimeError(f"Unexpected ISO volume label: {volume_id!r}")

    # Preserve the original BIOS El Torito descriptor and boot catalog.
    boot_record_lba = volume_base + 1
    eltorito_record = read_sector(iso, boot_record_lba)
    if not (
        eltorito_record[0] == 0
        and eltorito_record[1:6] == b"CD001"
        and eltorito_record[6] == 1
        and b"EL TORITO SPECIFICATION" in eltorito_record
    ):
        raise RuntimeError(f"El Torito boot record missing at LBA {boot_record_lba}")
    catalog_lba = le32(eltorito_record[71:75])
    catalog = read_sector(iso, catalog_lba)
    if not (catalog[0] == 1 and catalog[30:32] == b"\x55\xaa"):
        raise RuntimeError(f"Invalid El Torito boot catalog at LBA {catalog_lba}")

    root_record = pvd[156:190]
    if root_record[0] < 34 or not (root_record[25] & 2):
        raise RuntimeError("Primary volume descriptor has an invalid root directory record")
    root_extent = le32(root_record[2:6])
    root_size = le32(root_record[10:14])

    _, boot_dir_record = find_record(iso, root_extent, root_size, volume_base, b"BOOT")
    if not (boot_dir_record[25] & 2):
        raise RuntimeError("/BOOT is not a directory")
    boot_extent = le32(boot_dir_record[2:6])
    boot_size = le32(boot_dir_record[10:14])

    _, grub_dir_record = find_record(iso, boot_extent, boot_size, volume_base, b"GRUB")
    if not (grub_dir_record[25] & 2):
        raise RuntimeError("/BOOT/GRUB is not a directory")
    grub_extent = le32(grub_dir_record[2:6])
    grub_size = le32(grub_dir_record[10:14])

    _, cfg_record = find_record(iso, grub_extent, grub_size, volume_base, b"GRUB.CFG")
    if cfg_record[25] & 2:
        raise RuntimeError("/BOOT/GRUB/GRUB.CFG is unexpectedly a directory")
    cfg_extent = le32(cfg_record[2:6])
    cfg_size = le32(cfg_record[10:14])

    if len(GRUB_CONFIG) > cfg_size:
        raise RuntimeError(
            f"New GRUB menu ({len(GRUB_CONFIG)} bytes) is larger than the reserved file ({cfg_size} bytes)"
        )
    blocks = (cfg_size + SECTOR - 1) // SECTOR
    data_offset = (cfg_extent + volume_base) * SECTOR
    if data_offset + blocks * SECTOR > original_size:
        raise RuntimeError("GRUB config extent points outside the ISO")

    old_config = read_at(iso, data_offset, cfg_size)
    # Keep the directory entry and all file extents unchanged. Space padding
    # preserves the original file length and is harmless to the GRUB parser.
    payload = GRUB_CONFIG + b" " * (cfg_size - len(GRUB_CONFIG))
    with iso.open("r+b") as stream:
        stream.seek(data_offset)
        stream.write(payload)
        stream.flush()

    if read_at(iso, data_offset, cfg_size) != payload:
        with iso.open("r+b") as stream:
            stream.seek(data_offset)
            stream.write(old_config)
        raise RuntimeError("In-place GRUB config verification failed")
    if iso.stat().st_size != original_size:
        raise RuntimeError("ISO size changed during the in-place patch")
    if read_sector(iso, boot_record_lba) != eltorito_record:
        raise RuntimeError("El Torito boot record changed unexpectedly")
    if read_sector(iso, catalog_lba) != catalog:
        raise RuntimeError("El Torito boot catalog changed unexpectedly")

    # Metier writes an MD5 sidecar; refresh it after the in-place change.
    digest = hashlib.md5()
    with iso.open("rb") as stream:
        for chunk in iter(lambda: stream.read(1024 * 1024), b""):
            digest.update(chunk)
    iso.with_suffix(".md5").write_text(
        f"{digest.hexdigest()}  {iso.name}\n", encoding="ascii"
    )

    print(f"Patched /boot/grub/grub.cfg in place at LBA {cfg_extent + volume_base}.")
    print(f"ISO9660 descriptor: LBA {pvd_lba}; volume displacement: {volume_base} sectors.")
    print(f"El Torito boot record/catalog preserved at LBA {boot_record_lba}/{catalog_lba}.")
    print(f"GRUB config: {len(GRUB_CONFIG)} bytes in {cfg_size}-byte reserved extent.")
    print("ISO size and hybrid boot metadata preserved; MD5 sidecar refreshed.")
    return 0


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except Exception as exc:
        print(f"ERROR: {exc}", file=sys.stderr)
        raise SystemExit(1)
