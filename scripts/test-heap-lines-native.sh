#!/bin/sh
# Native defensive Linux fixture: actual heap and line-array implementations.
set -eu
root=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
cd "$root"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
trap 'exit 1' HUP INT TERM
mkdir -p "$work/gen/fslayer" "$work/gen/string"
"${TCLSH:-tclsh}" src/libc/fslayer/gen_fslayer.tcl "$work/gen/fslayer"
"${TCLSH:-tclsh}" src/libc/string/mk_str_cfg.tcl "$root/src/libc/string" "$work/gen/string" -- "${CC:-cc}"
"${TCLSH:-tclsh}" src/cmd.tcl "$work/gen"
case "${HEAP_LINES_UBSAN:-0}" in
  0) set --;;
  1) set -- -fsanitize=undefined -fno-sanitize-recover=all;;
  *) echo 'HEAP_LINES_UBSAN must be 0 or 1' >&2; exit 2;;
esac
"${CC:-cc}" -std=gnu99 -O2 "$@" -ffunction-sections -fdata-sections -I"$work/gen" -Isrc/libc -Isrc -Wl,--gc-sections scripts/heap-lines-native-test.c -o "$work/heap-lines"
"$work/heap-lines"
printf 'PASS: production little-endian heap records and array header/growth\n'
