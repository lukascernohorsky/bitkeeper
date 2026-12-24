#!/bin/sh
# Test the production identifier formatter, without either Tom library.
set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
trap 'exit 1' HUP INT TERM
case "${DIGESTFMT_UBSAN:-0}" in
    0) set --;;
    1) set -- -fsanitize=undefined -fno-sanitize-recover=all;;
    *) echo 'DIGESTFMT_UBSAN must be 0 or 1' >&2; exit 2;;
esac
"${CC:-cc}" -std=c99 -O2 -Wall -Wextra -Werror -pedantic "$@" \
    -Isrc src/digestfmt.c src/libc/hash/base64_line.c scripts/digestfmt-test.c -o "$work/digestfmt"
"$work/digestfmt" --interface
"${TCLSH:-tclsh}" scripts/test-digestfmt.tcl "$work/digestfmt"
