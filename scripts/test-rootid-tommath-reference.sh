#!/bin/sh
# Optional pre-migration confirmation of the frozen ordinary math fixtures.
# Explicitly select a prebuilt reference library; no downloads or installs.
set -eu
cd "$(dirname "$0")/.."
[ "$#" -eq 1 ] || { echo "usage: $0 PATH_TO_BUILT_LIBTOMMATH" >&2; exit 2; }
reference=$(CDPATH= cd -- "$1" && pwd)
test -s "$reference/tommath.h"
test -s "$reference/libtommath.a"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
trap 'exit 1' HUP INT TERM
"${CC:-cc}" -std=c99 -O2 -Wall -Wextra -Werror -pedantic \
    -I"$reference" scripts/rootid-tommath-reference.c "$reference/libtommath.a" \
    -o "$work/reference"
n=0
while read -r a b expected extra; do
    case "$a" in ""|\#*) continue;; esac
    [ -n "$b" ] && [ -n "$expected" ] && [ -z "$extra" ]
    if ! "$work/reference" "$a" "$b" "$expected"; then
        printf 'FAIL: reference fixture %s %s\n' "$a" "$b" >&2
        exit 1
    fi
    n=$((n + 1))
done < scripts/fixtures/rootid-vectors.tsv
[ "$n" -eq 9 ]
printf 'PASS: %s historical arithmetic reference fixtures\n' "$n"
"${CC:-cc}" -std=c99 -O2 -Wall -Wextra -Werror -pedantic \
    -Isrc -I"$reference" scripts/rootid-legacy-compare.c src/rootid.c \
    "$reference/libtommath.a" -o "$work/legacy"
"$work/legacy"
