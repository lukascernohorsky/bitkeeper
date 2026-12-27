#!/bin/sh
# Exercise the exact production helper, without either Tom library.
set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
trap 'exit 1' HUP INT TERM
case "${ROOTID_UBSAN:-0}" in
    0) set --;;
    1) set -- -fsanitize=undefined -fno-sanitize-recover=all;;
    *) echo 'ROOTID_UBSAN must be 0 or 1' >&2; exit 2;;
esac
"${CC:-cc}" -std=c99 -O2 -Wall -Wextra -Werror -pedantic "$@" \
    -Isrc src/rootid.c scripts/rootid-native-test.c -o "$work/native"
"$work/native" --interface
count=0
while read -r a b expected extra; do
    case "$a" in ""|\#*) continue;; esac
    [ -n "$b" ] && [ -n "$expected" ] && [ -z "$extra" ]
    "$work/native" "$a" "$b" "$expected"
    count=$((count + 1))
done < scripts/fixtures/rootid-vectors.tsv
[ "$count" -eq 9 ]
printf 'PASS: %s historical arithmetic fixtures and interface checks\n' "$count"
# Independent Tcl bignum oracle; fixed ordinary arithmetic cases, no device,
# no live repositories. Tcl's integer formatting supports arbitrary precision.
"${TCLSH:-tclsh}" scripts/test-rootid-native.tcl "$work/native"
