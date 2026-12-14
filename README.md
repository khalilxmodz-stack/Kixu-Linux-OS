# Kixu Linux

**Kixu Linux** is a lightweight, terminal-first Linux distribution for C and C++ development.

The first milestone is **Kixu Linux Alpha 0.1**, based on the SliTaz 5.1 x86_64 text-mode flavor.

## Goals

- Terminal-only environment; no graphical desktop is installed.
- Vim as the default code editor.
- GCC and G++ toolchain for C and C++.
- Make and Binutils supplied by the SliTaz toolchain.
- Bootable hybrid ISO for x86_64 BIOS and UEFI systems.
- USB installation with a persistent `/home` directory.
- Small base system, with no unrelated desktop applications.

## Current build design

The ISO is assembled from the official SliTaz `base-x86_64` flavor using the upstream `metier` builder. Kixu adds the Vim editor, the SliTaz development toolchain and its own command-line helpers.

The toolchain version follows the SliTaz 5.1 package repository. The exact installed package set is recorded beside the ISO in a `.pkgs` file.

## USB persistence

Writing the ISO to a USB stick creates a live, read-only system. It does **not** automatically preserve files.

For a USB stick that keeps your files, boot the Kixu live system and use the SliTaz Tazinst **frugal** mode. It prepares the selected USB device and keeps `/home` persistent. This operation erases the selected USB device, so identify the whole disk carefully before confirming. Run `tazinst writefs` as root after installing packages or changing system settings that you also want to preserve.

See [docs/usb-persistence.md](docs/usb-persistence.md).

## Build locally

On a Debian/Ubuntu x86_64 build host, install:

```sh
sudo apt-get update
sudo apt-get install -y mercurial curl cpio gzip xz-utils xorriso mtools
```

Then run:

```sh
./scripts/check-source.sh
./scripts/build-iso.sh
./scripts/verify-iso.sh
```

The first build downloads the current SliTaz `metier` and `flavors` sources and the required binary packages. Build output is written to `dist/`.

## GitHub Actions

Every push to `main` and every manual workflow dispatch runs source checks, builds the ISO, validates its boot image and uploads the ISO plus metadata as workflow artifacts.

## Repository layout

- `scripts/` — build and validation scripts.
- `overlay/` — Kixu files installed into the live root filesystem.
- `docs/` — USB persistence and build notes.
- `tests/` — source and toolchain smoke tests.

## Status

Early development. A successful CI build validates the image structure; real hardware testing is still required before calling the USB boot and hardware support fully verified.
