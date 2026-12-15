#!/bin/sh
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
BASE=${SLITAZ:-"$ROOT/.build-workspace"}
FLAVOR="kixu-linux-x86_64"
METIER_URL="https://hg.slitaz.org/metier"
FLAVORS_URL="https://hg.slitaz.org/flavors"
HGPLAIN=1
export HGPLAIN

run_hg() {
    if command -v timeout >/dev/null 2>&1; then
        timeout 60 "$@"
    else
        "$@"
    fi
}

need_command() {
    if ! command -v "$1" >/dev/null 2>&1; then
        echo "ERROR: required host command not found: $1" >&2
        exit 1
    fi
}

need_command hg
need_command curl
need_command cpio
need_command gzip
need_command xz
need_command xorriso
need_command mformat
need_command mcopy
need_command mmd
need_command git
need_command cmake
need_command make
need_command gcc
need_command cc
need_command readelf
need_command python3

clone_or_update() {
    url=$1
    destination=$2
    if [ -d "$destination/.hg" ]; then
        echo "Updating $destination"
        # A temporary Mercurial mirror outage must not discard a usable cache.
        if ! run_hg hg -R "$destination" pull -u; then
            echo "WARNING: could not refresh $destination within 60 seconds; using cached sources."
        fi
    else
        mkdir -p "$(dirname "$destination")"
        run_hg hg clone "$url" "$destination" || {
            echo "ERROR: could not clone required source repository: $url" >&2
            exit 1
        }
    fi
}

mkdir -p "$BASE/repos" "$BASE/flavors-custom" "$BASE/iso" "$ROOT/dist"

# Build the real HCC compiler once, then stage it into the ISO.
if [ ! -x "$BASE/holyc-stage/usr/bin/hcc" ] || [ ! -s "$BASE/holyc-stage/usr/lib/libtos.a" ]; then
    SLITAZ="$BASE" sh "$ROOT/scripts/build-holyc.sh"
fi

clone_or_update "$METIER_URL" "$BASE/repos/metier"
clone_or_update "$FLAVORS_URL" "$BASE/repos/flavors"

METIER="$BASE/repos/metier/metier"
UPSTREAM_BASE="$BASE/repos/flavors/base-x86_64"
CUSTOM="$BASE/flavors-custom/$FLAVOR"

if [ ! -x "$METIER" ]; then
    echo "ERROR: metier builder not found or not executable: $METIER" >&2
    exit 1
fi
if [ ! -f "$UPSTREAM_BASE/receipt" ] || [ ! -f "$UPSTREAM_BASE/packages.list" ]; then
    echo "ERROR: official SliTaz base-x86_64 flavor is incomplete." >&2
    exit 1
fi

# Diagnostic: expose the exact upstream commands that create the BIOS loader.
# Metier's EFI and BIOS loaders can carry an embedded early-config separate
# from the final /boot/grub/grub.cfg stored in the ISO filesystem.
echo "Inspecting Metier's GRUB BIOS/EFI builder before image creation..."
grep -R -n -E 'grub-mk(image|rescue|standalone)|boot_hybrid|eltorito\.img|@slitaz' \
    "$BASE/repos/metier" --exclude-dir=.hg --exclude='*.tazpkg' 2>/dev/null | head -120 || true

# Fix the BIOS GRUB early-config before grub-mkimage embeds it. The upstream
# staging path /@slitaz/boot is absent from the final ISO, where files live under /boot.
python3 "$ROOT/scripts/patch-metier-grub.py" "$BASE/repos/metier/lib/grub.sh"
echo "Patched BIOS GRUB source excerpt:"
sed -n '312,330p' "$BASE/repos/metier/lib/grub.sh"
# Keep the cached Mercurial checkout clean for future workflow runs.
trap 'hg -R "$BASE/repos/metier" revert --no-backup lib/grub.sh >/dev/null 2>&1 || true' EXIT


rm -rf "$CUSTOM"
mkdir -p "$CUSTOM"
cp -a "$UPSTREAM_BASE/." "$CUSTOM/"

cat > "$CUSTOM/receipt" <<'RECEIPT'
FLAVOR="kixu-linux-x86_64"
SHORT_DESC="Kixu Linux terminal programming system"
VERSION="0.2"
ARCH="x86_64"
COMPRESSION="xz"
RECEIPT

# Vim and the C/C++ toolchain are the core development environment.
# Dialog provides the full-screen dark Kixu Terminal Studio interface.
for package in vim slitaz-toolchain gcc83 tazinst dialog; do
    if ! grep -qxF "$package" "$CUSTOM/packages.list"; then
        printf '%s\n' "$package" >> "$CUSTOM/packages.list"
    fi
done

mkdir -p "$CUSTOM/addfiles"
cp -a "$ROOT/overlay/." "$CUSTOM/addfiles/"
cp -a "$BASE/holyc-stage/." "$CUSTOM/addfiles/"
cp "$ROOT/flavor/distro.sh" "$CUSTOM/distro.sh"
chmod 0755 "$CUSTOM/distro.sh"

export SLITAZ="$BASE"
echo "Checking Kixu flavor package resolution..."
"$METIER" check "$FLAVOR"

echo "Building Kixu Linux ISO..."
if [ "$(id -u)" -eq 0 ]; then
    "$METIER" build "$FLAVOR" --arch x86_64 --channel cooking --compression xz --serial --output "$ROOT/dist"
else
    sudo -E env SLITAZ="$BASE" "$METIER" build "$FLAVOR" --arch x86_64 --channel cooking --compression xz --serial --output "$ROOT/dist"
fi

ISO=$(find "$ROOT/dist" -maxdepth 1 -type f -name '*.iso' -print | head -n 1)
if [ -z "$ISO" ]; then
    echo "ERROR: metier finished without producing an ISO in $ROOT/dist" >&2
    exit 1
fi

echo "Kixu ISO created: $ISO"

# Metier's stock BIOS core can retain a staging-tree file-search path.
# Replace the final menu after Metier has generated it, preserving hybrid boot data.
sh "$ROOT/scripts/patch-iso-grub.sh" "$ISO"
