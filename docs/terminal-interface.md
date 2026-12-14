# Kixu Terminal Studio

Kixu is a text-mode Linux system. Terminal Studio is a full-screen TUI built with \`dialog\`; it does not start X11, Wayland, or a graphical desktop.

## Launch and navigation

Run \`kixu\` from a shell. Use Up/Down and Enter to navigate; Escape returns to the previous menu. Exit returns to the ordinary shell.

## Workspace tools

- Full Vim editor with a dark default profile (`~/.vimrc` is created only when one does not already exist), syntax highlighting, line numbers, search, and four-space indentation.
- C/C++ project templates using GCC/G++ 8.3 (`gcc-83` / `g++-83`) with `make`, `make run`, and `make clean` targets. GCC/G++ 6.3 remain installed for compatibility.
- HolyC project template (`main.hc`) with Vim file detection and syntax highlighting. `kixu-holyc --run main.hc` uses `hclang` when separately installed.
- File Manager with loop-based navigation, parent-folder traversal, hidden files, folder/file creation, preview/edit, copy/move/rename/delete confirmation, and metadata view.
- Project Explorer rooted at \`~/projects\`.
- Make-based project builds and a Run Project action that compiles when needed, then runs `./app` in the terminal.
- System Monitor reading \`/proc/stat\`, \`/proc/meminfo\`, \`/proc/loadavg\`, \`df\`, and uptime.
- Appearance settings with Midnight/Cyan, Amber, and Forest/Green accent palettes.

## Status line and hardware

The backtitle status line shows local time, battery capacity when a \`/sys/class/power_supply/BAT*\` device is available, and the number of USB device entries exposing \`idVendor\` under \`/sys/bus/usb/devices\`.

The monitor lists USB vendor/product IDs when exposed by the kernel. Hardware fields are conditional: systems without a battery or with limited USB sysfs support show an unavailable/empty state.

## Theme persistence

The global default is \`/etc/kixu/dialogrc\`. The selected theme name is saved to \`~/.config/kixu/theme\`. At launch, Terminal Studio copies the default dialog theme to user config and changes the accent color, preserving preferences without changing system files.

## Requirements

The \`dialog\`, \`vim\`, \`make\`, \`gcc\`, and \`g++\` commands are supplied by the Kixu flavor packages. Procfs/sysfs and \`df\` provide monitoring data.
