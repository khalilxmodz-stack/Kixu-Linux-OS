#!/bin/sh
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
UI="$ROOT/overlay/usr/local/bin/kixu-ui"; LAUNCHER="$ROOT/overlay/usr/local/bin/kixu"; THEME="$ROOT/overlay/etc/kixu/dialogrc"; VIM_LAUNCHER="$ROOT/overlay/usr/local/bin/kixu-vim"; AUTOLOGIN="$ROOT/overlay/usr/local/bin/kixu-login"; LOCAL_INIT="$ROOT/overlay/etc/init.d/local.sh"; PROFILE="$ROOT/overlay/etc/profile.d/kixu-autostart.sh"
[ -x "$UI" ] || { echo "Kixu UI is not executable." >&2; exit 1; }
[ -x "$LAUNCHER" ] || { echo "Kixu launcher is not executable." >&2; exit 1; }
[ -f "$VIM_LAUNCHER" ] || { echo "Kixu Vim launcher is missing." >&2; exit 1; }
[ -f "$THEME" ] || { echo "Kixu dark theme is missing." >&2; exit 1; }
sh -n "$UI"; sh -n "$LAUNCHER"; sh -n "$VIM_LAUNCHER"; sh -n "$AUTOLOGIN"; sh -n "$LOCAL_INIT"; sh -n "$PROFILE"
[ -f "$AUTOLOGIN" ] && [ -f "$LOCAL_INIT" ] && [ -f "$PROFILE" ] || { echo "Kixu live-console startup files are missing." >&2; exit 1; }
grep -Fq "getty -n -l /usr/local/bin/kixu-login" "$LOCAL_INIT"
grep -Fq "/dev/tty0|/dev/tty1|/dev/ttyS0" "$PROFILE"
grep -Fq "/usr/local/bin/kixu" "$PROFILE"
grep -Fq 'su -l "$live_user" -c' "$AUTOLOGIN"
grep -q 'screen_color = (WHITE,BLACK' "$THEME"
grep -q 'dialog_color = (WHITE,BLACK' "$THEME"
grep -q 'title_color = (CYAN,BLACK' "$THEME"
grep -q 'item_selected_color = (BLACK,CYAN' "$THEME"
for item in 'Create a new C project' 'Create a new C++ project' 'Create a new HolyC project' 'Open Vim editor' 'File Manager' 'Project Explorer' 'System Monitor' 'Appearance & Theme Settings' 'Build a project with Make' 'Run a project' 'CPU' 'RAM' 'Storage' 'USB'; do grep -q "$item" "$UI"; done
grep -q 'sed "s/CYAN/$ACCENT/g"' "$UI"
grep -q 'sys/class/power_supply' "$UI"
grep -q 'sys/bus/usb/devices' "$UI"
[ -f "$ROOT/overlay/etc/skel/.vimrc" ] || { echo "Default Vim profile is missing." >&2; exit 1; }
grep -q 'run_project()' "$UI"
grep -q 'VIM - Vi IMproved' "$ROOT/overlay/usr/local/bin/kixu-check"
grep -q 'set relativenumber' "$UI"
grep -q 'launch_vim()' "$UI"
grep -Fq '/usr/local/bin/kixu-vim "$@"' "$UI"
! grep -Eq '(^|[;&[:space:]])vim([[:space:]]|$)' "$UI" || { echo "Terminal Studio must use the dedicated Vim TTY launcher." >&2; exit 1; }
grep -Fq '< /dev/tty > /dev/tty 2>&1' "$VIM_LAUNCHER"
grep -Fq 'stty sane < /dev/tty' "$VIM_LAUNCHER"
grep -Fq 'run_clean_vim' "$VIM_LAUNCHER"
grep -Fq 'SAFE_MARKER=' "$VIM_LAUNCHER"
grep -Fq 'Retrying with the safe Kixu profile' "$VIM_LAUNCHER"
grep -q 'gcc-83' "$UI"
grep -q 'g++-83' "$UI"
grep -Fq 'autocmd BufRead,BufNewFile *.hc' "$UI"
grep -q 'kixu-holyc' "$UI"
grep -q 'kixu-holyc --run -o app main.hc' "$UI"
grep -q 'kixu-holyc -o app main.hc' "$UI"
grep -q 'run: app' "$UI"
echo "Kixu Terminal Studio checks passed."
if command -v dialog >/dev/null 2>&1; then DIALOGRC="$THEME" dialog --print-version >/dev/null; fi

# File manager must expose safe navigation and common file operations.
for item in 'Create folder' 'Create empty file' 'Preview file' 'Edit in Vim' 'Copy file' 'Move file' 'Rename file' 'Delete file' 'Open folder'; do grep -q "$item" "$UI"; done
