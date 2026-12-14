#!/bin/sh
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
UI="$ROOT/overlay/usr/local/bin/kixu-ui"
LAUNCHER="$ROOT/overlay/usr/local/bin/kixu"
THEME="$ROOT/overlay/etc/kixu/dialogrc"

[ -x "$UI" ] || { echo "Kixu UI is not executable." >&2; exit 1; }
[ -x "$LAUNCHER" ] || { echo "Kixu launcher is not executable." >&2; exit 1; }
[ -f "$THEME" ] || { echo "Kixu dark theme is missing." >&2; exit 1; }

sh -n "$UI"
sh -n "$LAUNCHER"

grep -q 'screen_color = (WHITE,BLACK' "$THEME"
grep -q 'dialog_color = (WHITE,BLACK' "$THEME"
grep -q 'title_color = (CYAN,BLACK' "$THEME"
grep -q 'item_selected_color = (BLACK,CYAN' "$THEME"

for item in 'Create a new C project' 'Create a new C++ project' 'Open Vim editor' 'Build a project with Make'; do
    grep -q "$item" "$UI"
done

if command -v dialog >/dev/null 2>&1; then
    DIALOGRC="$THEME" dialog --print-version >/dev/null
fi

echo "Kixu dark Terminal Studio checks passed."
