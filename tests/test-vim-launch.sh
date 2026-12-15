#!/bin/sh
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
LAUNCHER="$ROOT/overlay/usr/local/bin/kixu-vim"
TMP=$(mktemp -d "${TMPDIR:-/tmp}/kixu-vim-test.XXXXXX")
trap 'rm -rf "$TMP"' EXIT HUP INT TERM

command -v script >/dev/null 2>&1 || {
    echo "util-linux script is required for the interactive Vim launch test." >&2
    exit 1
}

mkdir -p "$TMP/home"
cat > "$TMP/fake-vim" <<'FAKE_VIM'
#!/bin/sh
[ -t 0 ] && [ -t 1 ] || exit 91
printf 'tty-ok\n' > "$KIXU_VIM_TEST_MARKER"
printf '%s\n' "$@" >> "$KIXU_VIM_TEST_MARKER"
FAKE_VIM
chmod 0755 "$TMP/fake-vim"

script -q -e -c "HOME='$TMP/home' TERM=linux KIXU_VIM_BIN='$TMP/fake-vim' KIXU_VIM_TEST_MARKER='$TMP/marker' sh '$LAUNCHER' sample.c" /dev/null >/dev/null
grep -Fqx 'tty-ok' "$TMP/marker"
grep -Fqx 'sample.c' "$TMP/marker"

echo "Kixu Vim launcher test passed: stdin/stdout are attached to the controlling TTY and arguments are preserved."
