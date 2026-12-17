#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Build the external LibTomMath variant shipped in the verified Tcl archive.
# Only this upstream GNU makefile is used; no Windows POSIX environment.
set -eu
[ "$#" -eq 3 ] || { echo "usage: $0 ARCH TOOLCHAIN_BIN OUTPUT" >&2; exit 2; }
arch=$1
bin=$2
out=$3
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
case "$arch" in
    x86_64) digits=64; bits=60; format=COFF-x86-64;;
    aarch64) digits=64; bits=60; format=COFF-ARM64;;
    i686) digits=32; bits=28; format=COFF-i386;;
    *) exit 2;;
esac
test ! -e "$out"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' 0
trap 'exit 1' HUP INT TERM
export BK_VENDOR_ARCHIVES="$tmp/archives" BK_VENDOR_SOURCES="$tmp/sources"
sh "$root/scripts/vendor.sh" fetch tcl
sh "$root/scripts/vendor.sh" extract tcl
version=$(awk -F '|' '$1 == "tcl" {print $2}' "$root/vendor/sources.lock")
digest=$(awk -F '|' '$1 == "tcl" {print $4}' "$root/vendor/sources.lock")
src="$BK_VENDOR_SOURCES/tcl-$version/libtommath"
cc="$bin/$arch-w64-mingw32-clang"
test -f "$src/makefile.mingw"
test -f "$src/tommath.def"
test ! -e "$src/libtommath.dll"
test ! -e "$src/libtommath.dll.a"
patch_file="$root/vendor/patches/tcl-libtommath-clang-ieee754.patch"
# Apply only to the freshly verified archive. Refuse fuzzy or reversed patches.
patch --batch --forward --fuzz=0 -d "$(dirname "$src")" -p1 < "$patch_file"
# Match Tcl win/rules.vc's external TomMath ABI. In particular MSVC's
# default 32-bit digits cannot satisfy the 64-bit Tcl configuration.
make -C "$src" -f makefile.mingw CC="$cc" STRIP="$bin/llvm-strip" \
    CFLAGS="-O2 -DMP_${digits}BIT" LTM_LDFLAGS=-static libtommath.dll
test -s "$src/libtommath.dll"
test -s "$src/libtommath.dll.a"
mkdir -p "$out"
cp "$src/libtommath.dll" "$out/"
"$cc" -std=c17 -Wall -Wextra -Werror -O2 "-DMP_${digits}BIT" \
    -I"$src" "-DBK_EXPECTED_DIGIT_BITS=$bits" \
    "$root/scripts/tcl-tommath-abi.c" "$src/libtommath.dll.a" -static \
    -o "$out/tommath-abi.exe"
"$bin/llvm-readobj" --file-headers --coff-imports --coff-exports "$out/libtommath.dll" > "$out/imports-exports.txt"
grep -q "^Format: $format$" "$out/imports-exports.txt"
grep -Eq 'Name: mp_init[[:space:]]*$' "$out/imports-exports.txt"
grep -Eq 'Name: mp_set_u64[[:space:]]*$' "$out/imports-exports.txt"
grep -Eq 'Name: mp_set_double[[:space:]]*$' "$out/imports-exports.txt"
if grep -Ei 'Name: (msys[^ ]*|cygwin[^ ]*|libgcc[^ ]*|libwinpthread[^ ]*)\.dll' "$out/imports-exports.txt"; then exit 1; fi
hash() { sha256sum "$1" | awk '{print $1}'; }
{
    printf 'arch=%s\narchive_sha256=%s\n' "$arch" "$digest"
    printf 'dll_sha256=%s\n' "$(hash "$out/libtommath.dll")"
    printf 'def_sha256=%s\n' "$(hash "$src/tommath.def")"
    printf 'probe_sha256=%s\n' "$(hash "$out/tommath-abi.exe")"
    printf 'patch_sha256=%s\n' "$(hash "$patch_file")"
} > "$out/provenance.txt"
printf 'BK_WINDOWS_TCL_TOMMATH_CROSS_OK arch=%s digit_bits=%s\n' "$arch" "$bits"
