#!/bin/sh
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
RUNNER="$ROOT/overlay/usr/local/bin/kixu-holyc"
SAMPLE="$ROOT/overlay/usr/share/kixu/examples/hello.hc"
VIMRC="$ROOT/overlay/etc/skel/.vimrc"
SYNTAX="$ROOT/overlay/usr/share/vim/vimfiles/syntax/holyc.vim"
STAGE=${SLITAZ:-"$ROOT/.build-workspace"}/holyc-stage/usr
HCC=${HCC:-"$STAGE/bin/hcc"}

sh -n "$RUNNER"
[ -f "$SAMPLE" ] || { echo "HolyC sample is missing." >&2; exit 1; }
[ -f "$SYNTAX" ] || { echo "HolyC Vim syntax file is missing." >&2; exit 1; }
[ -x "$HCC" ] || { echo "Built HCC compiler is missing: $HCC" >&2; exit 1; }
[ -s "$STAGE/include/tos.HH" ] || { echo "HolyC standard header is missing." >&2; exit 1; }
[ -s "$STAGE/lib/libtos.a" ] || { echo "HolyC standard library is missing." >&2; exit 1; }
grep -q 'holyc' "$VIMRC"
grep -q 'U0' "$SYNTAX"
grep -q 'HCC syntax' "$SAMPLE"

TMP=$(mktemp -d "${TMPDIR:-/tmp}/kixu-holyc.XXXXXX")
trap 'rm -rf "$TMP"' EXIT HUP INT TERM

"$HCC" --install-dir="$STAGE" "$SAMPLE" -o "$TMP/direct-hcc"
"$TMP/direct-hcc" > "$TMP/direct.log"
grep -Fqx 'Hello from Kixu HolyC!' "$TMP/direct.log"

HCC="$HCC" HCC_INSTALL_DIR="$STAGE" "$RUNNER" --run -o "$TMP/launcher-hcc" "$SAMPLE" > "$TMP/launcher.log"
grep -Fqx 'Hello from Kixu HolyC!' "$TMP/launcher.log"

(cd "$TMP" && HCC="$HCC" HCC_INSTALL_DIR="$STAGE" "$RUNNER" --run -o launcher-relative "$SAMPLE") > "$TMP/relative.log"
grep -Fqx 'Hello from Kixu HolyC!' "$TMP/relative.log"

echo "HolyC HCC AOT compiler, runtime library, launcher, compile and run tests passed."
