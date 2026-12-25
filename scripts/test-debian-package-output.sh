#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Build tiny inert deb fixtures via the real dpkg-deb tool; never execute BK.
set -eu
export LC_ALL=C
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
. "$root/scripts/debian-package-output.sh"
work=$(mktemp -d)
trap 'rm -rf "$work"' 0
trap 'exit 1' HUP INT TERM
mkdir "$work/out" "$work/stash"
version=2:7.3.3+git20261226000000.abcdef012345-1
arch=$(dpkg-architecture -qDEB_HOST_ARCH)
suffix="${version#*:}_$arch"
primary="$work/out/bitkeeper_$suffix.deb"
debug="$work/out/bitkeeper-dbgsym_$suffix.deb"
changes="$work/out/bitkeeper_$suffix.changes"
info="$work/out/bitkeeper_$suffix.buildinfo"
count=0
pass() {
    "$@" || { echo "Unexpected fixture failure: $*" >&2; exit 1; }
    count=$((count + 1))
}
reject() {
    if "$@" > "$work/log" 2>&1; then
        echo "Unexpected fixture acceptance: $*" >&2; exit 1
    fi
    count=$((count + 1))
}
build() {
    mkdir -p "$work/tree/DEBIAN" "$work/tree/usr/share/doc/fixture"
    printf 'Package: %s\nVersion: %s\nArchitecture: %s\nMaintainer: Test <test@example.invalid>\nDescription: inert test package\n' "$2" "$3" "$4" > "$work/tree/DEBIAN/control"
    printf 'fixture\n' > "$work/tree/usr/share/doc/fixture/data"
    dpkg-deb --build --root-owner-group "$work/tree" "$1" >/dev/null
}
verify() { bk_debian_binary_output "$work/out" "$version" "$arch"; }
pass bk_debian_fresh_output "$work/out"
reject verify
build "$primary" bitkeeper "$version" "$arch"
reject verify
printf 'fixture changes\n' > "$changes"
reject verify
printf 'fixture buildinfo\n' > "$info"
pass test "$(verify)" = "$primary"
reject bk_debian_fresh_output "$work/out"
build "$debug" bitkeeper-dbgsym "$version" "$arch"
pass test "$(verify)" = "$primary"
rm "$debug"
cp "$primary" "$work/out/unexpected.deb"
reject verify
rm "$work/out/unexpected.deb"
cp "$changes" "$work/out/unexpected.changes"
reject verify
rm "$work/out/unexpected.changes"
cp "$info" "$work/out/unexpected.buildinfo"
reject verify
rm "$work/out/unexpected.buildinfo"
mv "$primary" "$work/stash/primary"
for field in package version architecture; do
    case "$field" in
        package) build "$primary" unrelated "$version" "$arch";;
        version) build "$primary" bitkeeper 1.0-1 "$arch";;
        architecture) build "$primary" bitkeeper "$version" all;;
    esac
    reject verify
done
printf 'not a deb\n' > "$primary"
reject verify
: > "$primary"
reject verify
rm "$primary"
ln -s "$work/stash/primary" "$primary"
reject verify
rm "$primary"
ln -s "$work/missing" "$primary"
reject verify
rm "$primary"
mv "$work/stash/primary" "$primary"
mv "$info" "$work/stash/info"
ln -s "$work/stash/info" "$info"
reject verify
rm "$info"
mv "$work/stash/info" "$info"
pass test "$(verify)" = "$primary"
mv "$primary" "$changes" "$info" "$work/stash/"
pass bk_debian_fresh_output "$work/out"
ln -s "$work/missing" "$work/out/stale.changes"
reject bk_debian_fresh_output "$work/out"
printf 'PASS: %s Debian binary output metadata checks using real inert packages\n' "$count"
