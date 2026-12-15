#!/bin/sh
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)

required_files="
scripts/build-iso.sh
scripts/build-holyc.sh
scripts/patch-metier-grub.py
scripts/verify-iso.sh
scripts/test-boot.sh
scripts/test-vim-qemu.py
flavor/distro.sh
overlay/etc/init.d/local.sh
overlay/etc/profile.d/kixu-autostart.sh
overlay/usr/local/bin/kixu-login
overlay/etc/issue
overlay/etc/motd
overlay/etc/kixu/dialogrc
overlay/etc/skel/.vimrc
overlay/usr/share/vim/vimfiles/syntax/holyc.vim
overlay/usr/local/bin/kixu
overlay/usr/local/bin/kixu-ui
overlay/usr/local/bin/kixu-vim
overlay/usr/local/bin/kixu-info
overlay/usr/local/bin/kixu-check
overlay/usr/local/bin/kixu-save
overlay/usr/local/bin/kixu-holyc
overlay/usr/share/kixu/examples/hello.c
overlay/usr/share/kixu/examples/hello.cpp
overlay/usr/share/kixu/examples/hello.hc
docs/usb-persistence.md
docs/holyc.md
docs/terminal-interface.md
tests/test-samples.sh
tests/test-ui.sh
tests/test-vim-launch.sh
tests/test-holyc.sh
"

for file in $required_files; do
    if [ ! -f "$ROOT/$file" ]; then
        echo "ERROR: missing required file: $file" >&2
        exit 1
    fi
done

for script in scripts/build-iso.sh scripts/build-holyc.sh scripts/check-source.sh scripts/verify-iso.sh scripts/test-boot.sh \
    flavor/distro.sh tests/test-samples.sh tests/test-ui.sh tests/test-vim-launch.sh tests/test-holyc.sh \
    overlay/usr/local/bin/kixu overlay/usr/local/bin/kixu-ui overlay/usr/local/bin/kixu-vim \
    overlay/etc/init.d/local.sh overlay/usr/local/bin/kixu-login overlay/usr/local/bin/kixu-info overlay/usr/local/bin/kixu-check overlay/usr/local/bin/kixu-save overlay/usr/local/bin/kixu-holyc
do
    sh -n "$ROOT/$script"
done

sh -n "$ROOT/overlay/etc/profile.d/kixu-autostart.sh"

python3 - "$ROOT/scripts/patch-metier-grub.py" "$ROOT/scripts/test-vim-qemu.py" <<'PY'
import ast
from pathlib import Path
import sys
for path in sys.argv[1:]:
    ast.parse(Path(path).read_text(encoding="utf-8"))
PY

echo "Kixu source checks passed."
