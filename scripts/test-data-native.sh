#!/bin/sh
# Build and run the actual data.c logic with native generated headers.
set -eu
root=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
cd "$root"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
trap 'exit 1' HUP INT TERM
mkdir -p "$work/gen/fslayer" "$work/gen/string"
"${TCLSH:-tclsh}" src/libc/fslayer/gen_fslayer.tcl "$work/gen/fslayer"
"${TCLSH:-tclsh}" src/libc/string/mk_str_cfg.tcl "$root/src/libc/string" "$work/gen/string" -- "${CC:-cc}"
case "${DATA_UBSAN:-0}" in
  0) set --;;
  1) set -- -fsanitize=undefined -fno-sanitize-recover=all;;
  *) echo 'DATA_UBSAN must be 0 or 1' >&2; exit 2;;
esac
"${CC:-cc}" -std=gnu99 -O2 -Wall -Wextra -Werror "$@" -I"$work/gen" -Isrc/libc scripts/data-native-test.c -o "$work/data"
"$work/data"
printf 'PASS: production DATA growth 21 capacity cases, repeated resize, empty and ordinary append\n'
