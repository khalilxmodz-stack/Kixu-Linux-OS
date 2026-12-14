# Kixu Terminal Studio

Kixu stays a text-mode Linux system. It does not install X11, Wayland, a desktop environment, or a graphical window manager.

The visual shell is a full-screen terminal user interface built with SliTaz's `dialog` package. It uses a black background, cyan highlights, a compact top title and keyboard-driven menus. It is inspired by the restrained dark appearance of macOS Terminal, while remaining a native text interface.

## Start

At the shell prompt, run:

```sh
kixu
```

Or run `kixu-ui` directly.

## Included actions

- Open Vim.
- Create starter C and C++ projects.
- Open a source file in Vim.
- Build a project with Make.
- Check the GCC/G++ toolchain.
- View system information and keyboard help.

Projects are created in `~/projects`. The starter Makefiles use GCC for C and G++ for C++.

Press Escape to leave a menu. Choose **Exit to normal shell** to return to the regular command prompt. The interface does not replace the shell: all normal Linux commands remain available.

## Theme

The global dialog theme is installed at `/etc/kixu/dialogrc`. It uses black panels, cyan borders and selection highlights, and white text. No graphical desktop or GPU acceleration is required.
