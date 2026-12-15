# Kixu Linux

**Kixu Linux** is a lightweight, terminal-first Linux environment for C and C++ development.

The development target is **Kixu Linux Alpha 0.2**, based on the SliTaz 5.1 x86_64 text-mode flavor.

## Kixu Terminal Studio

Kixu stays a real text-mode system: no X11, Wayland, graphical desktop, or window manager is installed. Its main workspace is a full-screen keyboard-driven terminal interface built with \`dialog\`.

The visual language is inspired by macOS Terminal: a clean black interface, compact status line, restrained accent colors, clear sections, and keyboard-first navigation. It is not a graphical macOS clone.

Launch it with:

\`\`\`sh
kixu
\`\`\`

### Main menu

- **Vim** — launch the full Vim editor through `kixu-vim`, which attaches stdin/stdout directly to the active console, restores sane terminal settings on exit, and retries with a clean profile if a user vimrc causes a startup abort. The same launcher is used by File Manager's **Edit in Vim** action.
- **C / C++ project creation** — starter source files and Makefiles in \`~/projects\`.
- **File Manager** — interactive folder navigation, hidden-file visibility, create files/folders, preview/edit in Vim, copy, move, rename, delete with confirmation, and file details.
- **Project Explorer** — inspect projects and open project files.
- **Build / Run** — compile a selected project with Make or build and launch its `app` binary directly from Terminal Studio.
- **System Monitor** — CPU sampling, RAM use, filesystem capacity, uptime and load.
- **Appearance & Theme Settings** — Midnight (cyan), Amber, or Forest (green). The choice is saved in \`~/.config/kixu/theme\`.
- **Status line** — local time, battery percentage when exposed by the kernel, and USB device count.

Battery and USB values depend on hardware/kernel reporting. Missing values are shown as unavailable, not guessed. The file manager performs file operations with the current user's permissions; recursive folder deletion requires confirmation.

### Keyboard

Use Up/Down to move, Enter to select, and Escape to return. Choose **Exit to normal shell** to leave Terminal Studio. Normal Linux commands remain available.

## Development tools

- Full Vim editor with a dark, C/C++-friendly default profile (line numbers, syntax highlighting, indentation, search), launched through a dedicated interactive-TTY wrapper
- GCC/G++ 6.3 from the SliTaz toolchain for compatibility
- GCC/G++ 8.3 installed side-by-side (`gcc-83`, `g++-83`) and used by new C/C++ templates
- Make and Binutils
- HCC HolyC compiler bundled in the ISO, with `tos.HH`, `libtos.a`, Vim syntax, examples, and the `kixu-holyc` compile/run helper
- Dialog for the terminal interface
- C and C++ starter templates

### Vim launch troubleshooting

From Terminal Studio, choose **Open Vim editor** and press `i` to enter insert mode; press `Esc`, type `:q`, then press Enter to return. File Manager's **Edit in Vim** uses the same console-aware launcher. From the normal shell, run `kixu-vim` to start Vim directly. The build tests that the launcher receives a real controlling TTY, not merely that the Vim executable exists.

## Boot and USB

- x86_64 hybrid ISO built using SliTaz Metier.
- The live image automatically opens Kixu Terminal Studio on the primary text console after creating the live user. Choosing **Exit to normal shell** returns to the Linux shell; the other virtual terminals remain available for recovery.
- GitHub Actions source checks, C/C++ sample compilation, HCC build and tests, terminal UI validation, a real Vim pseudo-terminal test, ISO validation, QEMU BIOS boot smoke test, and an interactive QEMU test that opens Vim, edits and saves a file, then verifies the saved contents.
- USB installation with persistent \`/home\` via SliTaz Tazinst Frugal mode.

Writing a live ISO to USB does not by itself preserve files. A separate Frugal installation is required and erases the selected USB disk. Read [docs/usb-persistence.md](docs/usb-persistence.md) first.

## Build locally

On Debian/Ubuntu x86_64:

\`\`\`sh
sudo apt-get update
sudo apt-get install -y build-essential cmake git mercurial curl cpio gzip xz-utils xorriso mtools qemu-system-x86 dialog util-linux vim
sh scripts/check-source.sh
sh tests/test-samples.sh
sh tests/test-ui.sh
sh tests/test-vim-launch.sh
sh scripts/build-holyc.sh
sh tests/test-holyc.sh
sh scripts/build-iso.sh
sh scripts/verify-iso.sh
sh scripts/test-boot.sh
python3 scripts/test-vim-qemu.py dist/*.iso
\`\`\`

Output is written to \`dist/\`. The first build downloads SliTaz Metier, flavor sources, and required packages.

## GitHub Actions

Every push to \`main\` and manual dispatch runs source checks, compiles C/C++ samples, validates Terminal Studio, builds the ISO, validates its package manifest and boot files, and runs a BIOS boot smoke test in QEMU. Artifacts are uploaded when an ISO was produced.

## Repository layout

- \`scripts/\` — build, validation and boot-test scripts.
- \`flavor/\` — SliTaz build hook.
- \`overlay/\` — files installed into the live root filesystem.
- \`docs/\` — terminal interface and USB persistence documentation.
- \`tests/\` — source, C/C++, and Terminal Studio checks.

## Status

Early development. HCC is beta software and does not implement TempleOS-specific APIs. CI validation does not replace testing on physical BIOS and UEFI hardware.
