#!/bin/sh
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
TMP=$(mktemp -d "${TMPDIR:-/tmp}/kixu-samples.XXXXXX")
trap 'rm -rf "$TMP"' EXIT HUP INT TERM

command -v gcc >/dev/null 2>&1 || {
    echo "gcc is required for sample tests" >&2
    exit 1
}
command -v g++ >/dev/null 2>&1 || {
    echo "g++ is required for sample tests" >&2
    exit 1
}

gcc -Wall -Wextra -Werror "$ROOT/overlay/usr/share/kixu/examples/hello.c" -o "$TMP/hello-c"
g++ -Wall -Wextra -Werror -std=c++11 "$ROOT/overlay/usr/share/kixu/examples/hello.cpp" -o "$TMP/hello-cpp"

"$TMP/hello-c" | grep -q "Hello from Kixu Linux"
"$TMP/hello-cpp" | grep -q "Hello from Kixu Linux"

echo "C and C++ example tests passed."
