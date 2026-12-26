#!/bin/sh
# Linux system-library provider comparison; inspect only, never execute BK.
set -eu
[ "$#" -eq 3 ] || { echo "usage: $0 READELF TOMCRYPT_BK LIBCRYPTO_BK" >&2; exit 2; }
export LC_ALL=C
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
trap 'exit 1' HUP INT TERM
reader=$1
inventory() {
    label=$1; binary=$2
    "$reader" -W -h "$binary" > "$work/$label.header"
    "$reader" -W -d "$binary" > "$work/$label.dynamic"
    grep -Eq '^ *Class: +ELF(32|64)' "$work/$label.header"
    grep -Eq '^ *Machine: +.+' "$work/$label.header"
    awk '/^ *Class:|^ *Machine:/ {$1=$1; print}' "$work/$label.header" > "$work/$label.arch"
    test "$(wc -l < "$work/$label.arch")" -eq 2
    awk '
        /\(NEEDED\)/ {
            if ($0 !~ /\[[-+.A-Za-z0-9_]+\]$/) {bad=1; next}
            sub(/^.*\[/,""); sub(/\]$/,"")
            print
        }
        END {if (bad) exit 1}
    ' "$work/$label.dynamic" > "$work/$label.raw"
    test -s "$work/$label.raw"
    sort "$work/$label.raw" > "$work/$label.needed"
    sort -u "$work/$label.raw" > "$work/$label.unique"
    cmp "$work/$label.needed" "$work/$label.unique"
}
inventory default "$2"
inventory libcrypto "$3"
cmp "$work/default.arch" "$work/libcrypto.arch"
comm -23 "$work/default.needed" "$work/libcrypto.needed" > "$work/removed"
comm -13 "$work/default.needed" "$work/libcrypto.needed" > "$work/added"
# Only the two retired libraries may disappear. Static reference builds
# need not have either direct dependency.
if grep -Ev '^libtom(crypt|math)\.so([.][0-9]+)*$' "$work/removed"; then exit 1; fi
test "$(wc -l < "$work/added")" -eq 1
grep -Eqx 'libcrypto\.so\.[0-9]+([.][0-9]+)*' "$work/added"
# The experimental checksum provider does not require the TLS library.
if grep -Eq '^lib(crypto|ssl)\.so([.]|$)' "$work/default.needed" ||
   grep -Eq '^lib(ssl|tomcrypt|tommath)\.so([.]|$)' "$work/libcrypto.needed"; then
    echo "Unexpected dependency profile" >&2
    exit 1
fi
printf 'provider\tdirect_needed\n'
for label in default libcrypto; do
    while IFS= read -r name; do printf '%s\t%s\n' "$label" "$name"; done < "$work/$label.needed"
done
echo "PASS: provider adds only the system libcrypto direct dependency" >&2
