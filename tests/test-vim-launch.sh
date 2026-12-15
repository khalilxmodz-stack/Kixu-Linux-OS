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
VIM_BIN=${KIXU_TEST_VIM_BIN:-$(command -v vim 2>/dev/null || true)}
[ -n "$VIM_BIN" ] && [ -x "$VIM_BIN" ] || {
    echo "A real Vim executable is required for the launch test." >&2
    exit 1
}

mkdir -p "$TMP/real-home"
printf 'iKIXU_REAL_VIM_TTY_OK\033:wq\r' |
    script -q -e -c "HOME='$TMP/real-home' TERM=xterm KIXU_VIM_BIN='$VIM_BIN' sh '$LAUNCHER' '$TMP/real-vim.txt'" /dev/null > "$TMP/real-vim.log" 2>&1
grep -Fq 'KIXU_REAL_VIM_TTY_OK' "$TMP/real-vim.txt" || {
    echo "Real Vim did not create the expected file from the pseudo-terminal." >&2
    tail -n 50 "$TMP/real-vim.log" >&2
    exit 1
}

# Simulate a user vimrc that makes the first Vim process abort. The wrapper
# must remember the bad config and retry the same editor in clean mode.
mkdir -p "$TMP/fallback-home"
printf '" test config that triggers the fallback path\n' > "$TMP/fallback-home/.vimrc"
cat > "$TMP/fake-vim" <<'FAKE_VIM'
#!/bin/sh
[ -t 0 ] && [ -t 1 ] || exit 91
case " $* " in
    *" -u NONE "*)
        printf 'safe-fallback-ok\n' > "$KIXU_VIM_TEST_MARKER"
        exit 0
        ;;
    *)
        echo "simulated Vim startup abort" >&2
        exit 134
        ;;
esac
FAKE_VIM
chmod 0755 "$TMP/fake-vim"

printf '\r' |
    script -q -e -c "HOME='$TMP/fallback-home' TERM=linux KIXU_VIM_BIN='$TMP/fake-vim' KIXU_VIM_TEST_MARKER='$TMP/fallback-marker' sh '$LAUNCHER'" /dev/null > "$TMP/fallback.log" 2>&1
grep -Fqx 'safe-fallback-ok' "$TMP/fallback-marker"
[ -f "$TMP/fallback-home/.config/kixu/vim-safe-mode" ]

echo "Kixu Vim tests passed: real Vim launched on a pseudo-terminal, and startup-crash safe-mode recovery worked."
