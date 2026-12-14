#!/bin/sh
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
RUNNER="$ROOT/overlay/usr/local/bin/kixu-holyc"
SAMPLE="$ROOT/overlay/usr/share/kixu/examples/hello.hc"
VIMRC="$ROOT/overlay/etc/skel/.vimrc"
SYNTAX="$ROOT/overlay/usr/share/vim/vimfiles/syntax/holyc.vim"
sh -n "$RUNNER"
[ -f "$SAMPLE" ] || { echo "HolyC sample is missing." >&2; exit 1; }
[ -f "$SYNTAX" ] || { echo "HolyC Vim syntax file is missing." >&2; exit 1; }
grep -q 'holyc' "$VIMRC"
grep -q 'U0' "$SYNTAX"
grep -q 'HolyC' "$SAMPLE"
TMP=$(mktemp -d "${TMPDIR:-/tmp}/kixu-holyc.XXXXXX")
trap 'rm -rf "$TMP"' EXIT HUP INT TERM
mkdir -p "$TMP/bin"
cat > "$TMP/bin/hclang" <<'FAKE_HCLANG'
#!/bin/sh
set -eu
[ "$1" = "-o" ] || exit 2
out=$2
cat > "$out" <<'FAKE_PROGRAM'
#!/bin/sh
echo "HolyC fake compiler OK"
FAKE_PROGRAM
chmod 0755 "$out"
FAKE_HCLANG
chmod 0755 "$TMP/bin/hclang"
(cd "$TMP" && PATH="$TMP/bin:$PATH" "$RUNNER" --run "$SAMPLE") | grep -q 'HolyC fake compiler OK'
echo "HolyC editor integration and compiler launcher tests passed."
