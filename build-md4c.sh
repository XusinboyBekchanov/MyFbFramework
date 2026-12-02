#!/usr/bin/env sh
# Build libmd4c.a from the vendored mff/md4c/md4c.c source.
# No fbc C header translation / C mixed compilation is involved: the C file
# is compiled with the host (or cross) gcc/clang and archived with ar.
#
# Usage:
#   sh build-md4c.sh                 -> lib/<os>-<arch>/libmd4c.a (auto-detected)
#   sh build-md4c.sh linux-arm64     -> lib/linux-arm64/libmd4c.a
#   sh build-md4c.sh macos-x64       -> lib/macos-x64/libmd4c.a
#   CC=aarch64-linux-gnu-gcc sh build-md4c.sh linux-arm64
#
# Environment: CC, AR, CFLAGS, TARGET_OS, TARGET_ARCH
# NOTE: this shell script is deliberately UTF-8 WITHOUT BOM (the shebang
# must be the first bytes on POSIX systems).

set -eu

MFF=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
SRC="$MFF/mff/md4c"

CC=${CC:-cc}
AR=${AR:-ar}
CFLAGS=${CFLAGS:--O2 -DNDEBUG -fPIC}

if [ "$#" -ge 1 ]; then
    TARGET_OS=${1%%-*}
    TARGET_ARCH=${1#*-}
else
    TARGET_OS=${TARGET_OS:-$(uname -s)}
    TARGET_ARCH=${TARGET_ARCH:-$(uname -m)}
fi

case "$TARGET_OS" in
    Linux|linux)               os=linux ;;
    Darwin|darwin)             os=macos ;;
    FreeBSD|freebsd)           os=freebsd ;;
    NetBSD|netbsd)             os=netbsd ;;
    OpenBSD|openbsd)           os=openbsd ;;
    *) os=$(printf '%s' "$TARGET_OS" | tr '[:upper:]' '[:lower:]') ;;
esac

case "$TARGET_ARCH" in
    x86_64|amd64)              arch=x64 ;;
    aarch64|arm64)             arch=arm64 ;;
    i386|i486|i586|i686|x86)   arch=x86 ;;
    armv7*|armhf)              arch=armv7 ;;
    *) arch=$(printf '%s' "$TARGET_ARCH" | tr '[:upper:]' '[:lower:]') ;;
esac

OUT_DIR="$MFF/lib/$os-$arch"
mkdir -p "$OUT_DIR"

TMP_DIR=$(mktemp -d "${TMPDIR:-/tmp}/md4c-build.XXXXXX")
trap 'rm -rf "$TMP_DIR"' EXIT HUP INT TERM

"$CC" $CFLAGS -I"$SRC" -c "$SRC/md4c.c" -o "$TMP_DIR/md4c.o"
rm -f "$OUT_DIR/libmd4c.a"
"$AR" rcs "$OUT_DIR/libmd4c.a" "$TMP_DIR/md4c.o"

echo "Built $OUT_DIR/libmd4c.a ($os-$arch)"
