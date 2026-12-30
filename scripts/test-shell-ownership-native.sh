#!/bin/sh
# Host-only defensive Ubuntu qualification: test the actual production shell().
set -eu
root=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
cd "$root"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
trap 'exit 1' HUP INT TERM
mkdir -p "$work/gen/fslayer" "$work/gen/string"
"${TCLSH:-tclsh}" src/libc/fslayer/gen_fslayer.tcl "$work/gen/fslayer"
"${TCLSH:-tclsh}" src/libc/string/mk_str_cfg.tcl "$root/src/libc/string" "$work/gen/string" -- "${CC:-cc}"
case "${SHELL_OWNERSHIP_UBSAN:-0}" in
  0) set --;;
  1) set -- -fsanitize=undefined -fno-sanitize-recover=all;;
  *) echo 'SHELL_OWNERSHIP_UBSAN must be 0 or 1' >&2; exit 2;;
esac
"${CC:-cc}" -std=gnu99 -O2 "$@" -ffunction-sections -fdata-sections -I"$work/gen" -Isrc/libc -c src/libc/utils/system.c -o "$work/system.o"
"${CC:-cc}" -std=gnu99 -O2 -Wall -Wextra -Werror "$@" -Wl,--gc-sections scripts/shell-ownership-native-test.c "$work/system.o" -o "$work/shell-test"
"$work/shell-test"
printf 'PASS: production shell lookup, explicit/fallback selection and independent owned strings\n'
