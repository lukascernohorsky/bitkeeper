#!/bin/sh
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
check() {
    sh "$root/scripts/check-windows-binary-inventory.sh" "$work/tracked" "$work/inventory"
}
reject() {
    if check > "$work/rejected" 2>&1; then echo "Invalid evidence accepted" >&2; exit 1; fi
}
sha=0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef
printf 'src/t/test.txt\nsrc/win32/a.dll\nsrc/win32/b.EXE\n' > "$work/tracked"
printf 'binary\tsrc/win32/a.dll\t\t5\t1234abcd\t%s\t\nbinary\tsrc/win32/b.EXE\t\t7\t1234abcd\t%s\t\n' "$sha" "$sha" > "$work/good"
cp "$work/good" "$work/inventory"; check
: > "$work/inventory"; reject
head -1 "$work/good" > "$work/inventory"; reject
cat "$work/good" "$work/good" > "$work/inventory"; reject
sed 's/b.EXE/c.EXE/' "$work/good" > "$work/inventory"; reject
sed 's/1234abcd/invalid/' "$work/good" > "$work/inventory"; reject
sed "s/$sha/short/" "$work/good" > "$work/inventory"; reject
: > "$work/tracked"; cp "$work/good" "$work/inventory"; reject
echo 'PASS: tracked binary inventory, seven invalid evidence cases'
