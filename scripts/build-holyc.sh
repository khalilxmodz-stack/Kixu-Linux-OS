#!/bin/sh
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
BASE=${SLITAZ:-"$ROOT/.build-workspace"}
REPO="$BASE/repos/holyc-lang"
BUILD="$REPO/build-kixu"
STAGE="$BASE/holyc-stage"
COMMIT="150c0e4d4059d6433c833c528728f84608ff3d03"

for tool in git cmake make gcc cc readelf; do
    command -v "$tool" >/dev/null 2>&1 || {
        echo "ERROR: HolyC compiler build needs '$tool' on the build host." >&2
        exit 1
    }
done

mkdir -p "$BASE/repos"
if [ -d "$REPO/.git" ]; then
    git -C "$REPO" fetch --depth=1 origin "$COMMIT"
else
    rm -rf "$REPO"
    git clone --no-checkout https://github.com/Jamesbarford/holyc-lang.git "$REPO"
    git -C "$REPO" fetch --depth=1 origin "$COMMIT"
fi
git -C "$REPO" checkout --detach "$COMMIT"
rm -rf "$BUILD" "$STAGE"

    # HCC's AOT object writer shares headers guarded by this build option.
cmake -S "$REPO/src" -B "$BUILD" -G "Unix Makefiles" \
    -DCMAKE_C_COMPILER=gcc \
    -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_INSTALL_PREFIX=/usr \
    -DHCC_ENABLE_JIT=ON \
    -DCMAKE_EXE_LINKER_FLAGS=-static
cmake --build "$BUILD" --parallel "${JOBS:-2}"

HCC="$REPO/hcc"
[ -x "$HCC" ] || { echo "ERROR: HCC build did not produce $HCC" >&2; exit 1; }
if readelf -l "$HCC" | grep -q 'INTERP'; then
    echo "ERROR: HCC is dynamically linked; Kixu requires a portable static compiler binary." >&2
    exit 1
fi

mkdir -p "$STAGE/usr/bin" "$STAGE/usr/include" "$STAGE/usr/lib"
cp "$HCC" "$STAGE/usr/bin/hcc"
cp "$REPO/src/holyc-lib/tos.HH" "$STAGE/usr/include/tos.HH"

LIB_BUILD=$(mktemp -d "${TMPDIR:-/tmp}/kixu-holyc-lib.XXXXXX")
SMOKE=$(mktemp -d "${TMPDIR:-/tmp}/kixu-holyc-smoke.XXXXXX")
trap 'rm -rf "$LIB_BUILD" "$SMOKE"' EXIT HUP INT TERM
(
    cd "$LIB_BUILD"
    "$HCC" --install-dir="$STAGE/usr" -fPIC -lib tos "$REPO/src/holyc-lib/all.HC"
)
[ -s "$LIB_BUILD/libtos.a" ] || { echo "ERROR: HCC did not produce libtos.a." >&2; exit 1; }
cp "$LIB_BUILD/libtos.a" "$STAGE/usr/lib/libtos.a"
mkdir -p "$STAGE/usr/share/doc/hcc"
cp "$REPO/COPYING" "$STAGE/usr/share/doc/hcc/COPYING"

# Run the upstream AOT tests against this exact compiler revision.
HCC="$HCC" "$REPO/src/tests/run.sh"

# Compile and execute Kixu's own HolyC sample before packaging it.
"$HCC" --install-dir="$STAGE/usr" \
    "$ROOT/overlay/usr/share/kixu/examples/hello.hc" -o "$SMOKE/hello-holyc"
"$SMOKE/hello-holyc" > "$SMOKE/output.txt"
grep -Fqx 'Hello from Kixu HolyC!' "$SMOKE/output.txt"

echo "HCC built and tested: $COMMIT"
echo "Static compiler: $STAGE/usr/bin/hcc"
echo "HolyC standard library: $STAGE/usr/lib/libtos.a"
