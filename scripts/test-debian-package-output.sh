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
ddeb="$work/out/bitkeeper-dbgsym_$suffix.ddeb"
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
    # Debian's dpkg-genchanges does not recognize Ubuntu's .ddeb suffix.
    # Generate genuine .deb metadata with the actual tools, then model
    # Ubuntu debhelper's rename and recompute the changed buildinfo ledger.
    ubuntu_debug=no
    if test -f "$ddeb"; then
        test ! -e "$debug" && test ! -L "$debug"
        mv "$ddeb" "$debug"
        ubuntu_debug=yes
    fi
    if test -f "$debug"; then
        printf '\nPackage: bitkeeper-dbgsym\nSection: debug\nArchitecture: any\nDescription: inert debug fixture\n' >> debian/control
        printf '%s debug optional\n' "${debug##*/}" >> debian/files
    fi
    dpkg-genbuildinfo --build=binary --admindir="$work/db" -u"$work/out" -O"$info"
    dpkg-genchanges -b -u"$work/out" > "$changes"
    if [ "$ubuntu_debug" = yes ]; then
        mv "$debug" "$ddeb"
        OLD_DEBUG="${debug##*/}" NEW_DEBUG="${ddeb##*/}" perl -pi -e '
            s/\Q$ENV{OLD_DEBUG}\E/$ENV{NEW_DEBUG}/g' "$info" "$changes"
        md5=$(md5sum "$info"); md5=${md5%% *}
        sha1=$(sha1sum "$info"); sha1=${sha1%% *}
        sha256=$(sha256sum "$info"); sha256=${sha256%% *}
        size=$(wc -c < "$info")
        awk -v file="${info##*/}" -v md5="$md5" -v sha1="$sha1" -v sha256="$sha256" -v size="$size" '
            /^Files:/{hash=md5}
            /^Checksums-Sha1:/{hash=sha1}
            /^Checksums-Sha256:/{hash=sha256}
            /^[^ ]/ && !/^(Files|Checksums-Sha1|Checksums-Sha256):/{hash=""}
            /^ / && $NF==file && hash!="" {$1=hash; $2=size; $0=" " $0; n++}
            {print}
            END {if(n!=3) exit 1}' "$changes" > "$changes.new"
        mv "$changes.new" "$changes"
    fi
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
# Ubuntu emits the same binary control identity with a distinct extension.
build "$ddeb" bitkeeper-dbgsym "$version" "$arch"
reject verify
metadata
pass test "$(verify)" = "$primary"
cp "$ddeb" "$debug"
reject verify
rm "$debug"
cp "$ddeb" "$work/out/bitkeeper_$suffix.ddeb"
reject verify
rm "$work/out/bitkeeper_$suffix.ddeb"
cp "$ddeb" "$work/out/unexpected.ddeb"
reject verify
rm "$work/out/unexpected.ddeb"
mv "$ddeb" "$work/stash/debug.ddeb"
reject verify
ln -s "$work/stash/debug.ddeb" "$ddeb"
reject verify
rm "$ddeb"
ln -s "$work/missing" "$ddeb"
reject verify
rm "$ddeb"
: > "$ddeb"
reject verify
rm "$ddeb"
for field in package version architecture; do
    case "$field" in
        package) build "$ddeb" unrelated "$version" "$arch";;
        version) build "$ddeb" bitkeeper-dbgsym 1.0-1 "$arch";;
        architecture) build "$ddeb" bitkeeper-dbgsym "$version" all;;
    esac
    reject verify
done
mv "$work/stash/debug.ddeb" "$ddeb"
pass test "$(verify)" = "$primary"
# Verify both .ddeb ledger references, including forged size/hash and omission.
for document in "$changes" "$info"; do
    cp "$document" "$work/stash/debug-document"
    for field in digest size omit duplicate; do
        awk -v mode="$field" '
            /^Checksums-Sha256:/{insha=1; print; next}
            insha && /^ / && $3 ~ /[.]ddeb$/ && !done {
                done=1
                if(mode=="omit") next
                if(mode=="duplicate") print
                if(mode=="digest") {$1=sprintf("%064d",0); $0=" " $0}
                if(mode=="size") {$2=$2+1; $0=" " $0}
            }
            {print}
            END {if(!done) exit 1}' "$work/stash/debug-document" > "$document"
        reject verify
    done
    cp "$work/stash/debug-document" "$document"
done
pass test "$(verify)" = "$primary"
# Actual debug archive bytes must match its SHA256 ledger, not merely identity.
printf x >> "$ddeb"
reject verify
rm "$ddeb"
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
rm "$work/out/stale.changes"
ln -s "$work/missing" "$ddeb"
reject bk_debian_fresh_output "$work/out"
rm "$ddeb"
: > "$ddeb"
reject bk_debian_fresh_output "$work/out"
printf 'PASS: %s Debian binary output metadata checks using real inert packages\n' "$count"
