#!/bin/sh
# Compare read-only source inventory with the actual tracked Windows binaries.
set -eu
[ "$#" -eq 2 ] || { echo "usage: $0 TRACKED_FILES INVENTORY.tsv" >&2; exit 2; }
[ -f "$1" ] && [ -f "$2" ] || exit 1
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
trap 'exit 1' HUP INT TERM
LC_ALL=C
export LC_ALL
awk 'tolower($0) ~ /\.(exe|dll)$/ { print }' "$1" > "$work/expected"
test -s "$work/expected"
awk -F '\t' '
    $1=="binary" {
        if ($2 ~ /^src\/win32\/msys\// || $4 !~ /^[0-9]+$/ || $4+0 == 0 ||
            length($5)!=8 || $5 !~ /^[0-9a-f]+$/ ||
            length($6)!=64 || $6 !~ /^[0-9a-f]+$/) invalid=1
        print $2
    }
    END {if (invalid) exit 1}
' "$2" > "$work/actual"
test -s "$work/actual"
sort "$work/expected" > "$work/expected.sorted"
sort "$work/actual" > "$work/actual.sorted"
cmp "$work/expected.sorted" "$work/actual.sorted"
printf 'Verified exact tracked EXE/DLL inventory: %s files\n' "$(wc -l < "$work/expected")"
