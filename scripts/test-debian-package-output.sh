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
# Real Debian metadata for tiny inert packages. The empty isolated dpkg
# database is intentional: this fixture has no declared build dependencies.
mkdir -p "$work/meta/debian" "$work/db"
: > "$work/db/status"
cat > "$work/meta/control.primary" <<'CONTROL'
Source: bitkeeper
Section: devel
Priority: optional
Maintainer: Test <test@example.invalid>
Standards-Version: 4.7.0

Package: bitkeeper
Architecture: any
Description: inert fixture
CONTROL
printf 'bitkeeper (%s) UNRELEASED; urgency=medium\n\n  * Inert fixture.\n\n -- Test <test@example.invalid>  Sat, 26 Dec 2026 00:00:00 +0000\n' "$version" > "$work/meta/debian/changelog"
metadata() (
    cd "$work/meta"
    cp control.primary debian/control
    printf '%s devel optional\n' "${primary##*/}" > debian/files
    if test -f "$debug"; then
        printf '\nPackage: bitkeeper-dbgsym\nSection: debug\nArchitecture: any\nDescription: inert debug fixture\n' >> debian/control
        printf '%s debug optional\n' "${debug##*/}" >> debian/files
    fi
    dpkg-genbuildinfo --build=binary --admindir="$work/db" -u"$work/out" -O"$info"
    dpkg-genchanges -b -u"$work/out" > "$changes"
)
verify() { bk_debian_binary_output "$work/out" "$version" "$arch" "$root/scripts/check-debian-binary-metadata.pl"; }
pass bk_debian_fresh_output "$work/out"
reject verify
build "$primary" bitkeeper "$version" "$arch"
reject verify
metadata
mv "$info" "$work/stash/info"
reject verify
mv "$work/stash/info" "$info"
pass test "$(verify)" = "$primary"
reject bk_debian_fresh_output "$work/out"
build "$debug" bitkeeper-dbgsym "$version" "$arch"
reject verify
metadata
pass test "$(verify)" = "$primary"
rm "$debug"
reject verify
metadata
pass test "$(verify)" = "$primary"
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
# Preserve the genuine files and mutate one metadata record at a time.
for document in "$changes" "$info"; do
    cp "$document" "$work/stash/document"
    for field in Source Version Architecture Binary; do
        sed "s/^$field: .*/$field: wrong-value/" "$work/stash/document" > "$document"
        reject verify
    done
    # Change one SHA256 checksum or byte count without changing any archive.
    awk '/^Checksums-Sha256:/{insha=1; print; next}
         insha && /^ /&&!done {$1=sprintf("%064d",0); $0=" " $0; done=1} {print}' \
         "$work/stash/document" > "$document"
    reject verify
    awk '/^Checksums-Sha256:/{insha=1; print; next}
         insha && /^ /&&!done {$2=$2+1; $0=" " $0; done=1} {print}' \
         "$work/stash/document" > "$document"
    reject verify
    awk '/^Checksums-Sha256:/{insha=1; print; next}
         insha && /^ /&&!done {done=1; next} {print}' \
         "$work/stash/document" > "$document"
    reject verify
    awk '/^Checksums-Sha256:/{insha=1; print; next}
         insha && /^ /&&!done {print; done=1} {print}' \
         "$work/stash/document" > "$document"
    reject verify
    awk '/^Checksums-Sha256:/{insha=1; print; next}
         insha && /^ /&&!done {$3="unrelated.deb"; $0=" " $0; done=1} {print}' \
         "$work/stash/document" > "$document"
    reject verify
    cat "$work/stash/document" > "$document"
    printf '\nSource: unrelated\n' >> "$document"
    reject verify
    cp "$work/stash/document" "$document"
done
# Same control metadata but different package payload is not the same build.
mv "$primary" "$work/stash/original.deb"
build "$primary" bitkeeper "$version" "$arch"
printf 'changed payload\n' > "$work/tree/usr/share/doc/fixture/data"
dpkg-deb --build --root-owner-group "$work/tree" "$primary" >/dev/null
reject verify
mv "$work/stash/original.deb" "$primary"
pass test "$(verify)" = "$primary"
mv "$primary" "$changes" "$info" "$work/stash/"
pass bk_debian_fresh_output "$work/out"
ln -s "$work/missing" "$work/out/stale.changes"
reject bk_debian_fresh_output "$work/out"
printf 'PASS: %s Debian binary output metadata checks using real inert packages\n' "$count"
