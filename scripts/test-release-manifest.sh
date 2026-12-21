#!/bin/sh
set -eu
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' 0
a="$tmp/bitkeeper-a.pkg"
b="$tmp/BitKeeper-Portable-i686.zip"
printf abc > "$a"
printf xyz > "$b"
manifest() { sh scripts/release-manifest.sh "$@"; }
manifest "$a" "$b" > "$tmp/one"
manifest "$b" "$a" > "$tmp/two"
cmp "$tmp/one" "$tmp/two"
grep -q "$(git rev-parse HEAD)" "$tmp/one"
grep -q 'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad' "$tmp/one"
if grep -F "$tmp" "$tmp/one"; then exit 1; fi
ln -s "$a" "$tmp/bitkeeper-link.pkg"
printf abc > "$tmp/key.pem"
for bad in "$a" "$tmp/bitkeeper-link.pkg" "$tmp/key.pem"; do
    if manifest "$a" "$bad" > "$tmp/out" 2>/dev/null; then exit 1; fi
    test ! -s "$tmp/out"
done
