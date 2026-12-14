# Kixu Linux

**Kixu Linux** is a lightweight, terminal-only Linux environment for C and C++ development.

The next milestone is **Kixu Linux Alpha 0.2**, based on the SliTaz 5.1 x86_64 text-mode flavor.

## Design

Kixu does not install X11, Wayland, a desktop environment, or a graphical window manager. Its main workspace is a full-screen terminal interface called **Kixu Terminal Studio**.

Terminal Studio uses a black background, cyan highlights, a compact title bar and keyboard-driven menus. Its visual direction takes inspiration from the dark macOS Terminal aesthetic while remaining a native text interface.

Start it from the normal shell:

```sh
kixu
```

See [docs/terminal-interface.md](docs/terminal-interface.md).

## Development tools

- Vim editor.
- GCC and G++ from the SliTaz toolchain.
- Make and Binutils.
- Dialog for the full-screen terminal interface.
- Starter project templates for C and C++.

Terminal Studio can create starter projects, open source files in Vim, build Makefile projects, and check the compiler toolchain. Projects are stored in `~/projects`.

## Boot and USB

- x86_64 hybrid ISO, built for BIOS and UEFI by SliTaz Metier.
- QEMU BIOS serial-console smoke test in GitHub Actions.
- USB installation with persistent `/home` via SliTaz Tazinst Frugal mode.

Writing the live ISO to USB alone does not preserve files. A separate Frugal installation is required and erases the selected USB disk. Read [docs/usb-persistence.md](docs/usb-persistence.md) before preparing a USB drive.

## Build locally

On a Debian/Ubuntu x86_64 build host, install:

```sh
sudo apt-get update
sudo apt-get install -y mercurial curl cpio gzip xz-utils xorriso mtools
```

Then run:

```sh
./scripts/check-source.sh
./tests/test-samples.sh
./tests/test-ui.sh
./scripts/build-iso.sh
./scripts/verify-iso.sh
./scripts/test-boot.sh
```

The first build downloads the SliTaz Metier and flavor sources plus required binary packages. Output is written to `dist/`.

## GitHub Actions

Every push to `main` and manual workflow dispatch runs source checks, compiles C/C++ examples, validates the Terminal Studio interface, builds the ISO, checks its package manifest and boot files, and runs a BIOS boot smoke test in QEMU. The ISO and logs are uploaded as artifacts even when the boot test fails, to aid diagnosis.

## Repository layout

- `scripts/` — build, validation and boot-test scripts.
- `flavor/` — SliTaz build hook.
- `overlay/` — Kixu files installed into the live root filesystem.
- `docs/` — terminal interface and USB persistence notes.
- `tests/` — source, C/C++, and Terminal Studio checks.

## Status

Early development. CI validation does not replace testing on physical BIOS and UEFI machines.
