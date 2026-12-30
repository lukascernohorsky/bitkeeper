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
    # Use actual artifact names with the genuine tools. dpkg-genchanges
    # hashes .ddeb but excludes it from Binary; dpkg-genbuildinfo includes
    # both the debug package identity and its hash.
    debug_file=
    if test -f "$debug"; then debug_file=$debug; fi
    if test -f "$ddeb"; then
        test -z "$debug_file" || exit 1
        debug_file=$ddeb
    fi
    if [ -n "$debug_file" ]; then
        printf '\nPackage: bitkeeper-dbgsym\nSection: debug\nArchitecture: any\nDescription: inert debug fixture\n' >> debian/control
        printf '%s debug optional\n' "${debug_file##*/}" >> debian/files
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
# Ubuntu emits the same binary control identity with a distinct extension.
build "$ddeb" bitkeeper-dbgsym "$version" "$arch"
reject verify
metadata
pass grep -Fxq "Binary: bitkeeper bitkeeper-dbgsym" "$info"
pass grep -Fxq "Binary: bitkeeper" "$changes"
pass test "$(verify)" = "$primary"
# The two genuine Binary views differ only for .ddeb; their checksum ledgers
# must still list every actual artifact. Swapping either Binary view fails.
cp "$changes" "$work/stash/changes"
sed "s/^Binary: .*/Binary: bitkeeper bitkeeper-dbgsym/" "$work/stash/changes" > "$changes"
reject verify
mv "$work/stash/changes" "$changes"
cp "$info" "$work/stash/info"
sed "s/^Binary: .*/Binary: bitkeeper/" "$work/stash/info" > "$info"
reject verify
mv "$work/stash/info" "$info"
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
# Exercise the real publication path with complete actual dpkg products.
public="$work/public"
mkdir "$public" "$work/pub-mock"
printf 'unrelated package fixture\n' > "$public/other.pkg"
publish() {
    bk_debian_publish_binary_output "$work/out" "$public" "$version" "$arch" \
        "$root/scripts/check-debian-binary-metadata.pl"
}
published_ok() {
    test "$(publish)" = "$public/${primary##*/}" || return 1
    test "$(bk_debian_binary_output "$public" "$version" "$arch" "$root/scripts/check-debian-binary-metadata.pl")" = "$public/${primary##*/}" || return 1
    for f in "$work/out"/*.deb "$work/out"/*.ddeb "$work/out"/*.changes "$work/out"/*.buildinfo; do
        if test "$f" = "$work/out/*.ddeb" && test ! -e "$f"; then continue; fi
        cmp "$f" "$public/${f##*/}" || return 1
    done
    test "$(cat "$public/other.pkg")" = 'unrelated package fixture' || return 1
    test ! -e "$public/.debian-publish.lock"
}
clean_public() {
    rm -f "$public"/*.deb "$public"/*.ddeb "$public"/*.changes "$public"/*.buildinfo
}
only_unrelated() {
    # No public Debian artifact, own lock, or hidden stage remains.
    test "$(find "$public" -mindepth 1 -maxdepth 1 -print)" = "$public/other.pkg" &&
        test "$(cat "$public/other.pkg")" = 'unrelated package fixture'
}
pass published_ok
reject publish
pass test "$(cat "$public/other.pkg")" = 'unrelated package fixture'
clean_public
pass only_unrelated

build "$ddeb" bitkeeper-dbgsym "$version" "$arch"
metadata
pass published_ok
clean_public
pass only_unrelated
mkdir "$public/.debian-publish.lock"
reject publish
pass test -d "$public/.debian-publish.lock"
rmdir "$public/.debian-publish.lock"
pass only_unrelated
ln -s "$work/missing" "$public/${primary##*/}"
reject publish
pass test -L "$public/${primary##*/}"
rm "$public/${primary##*/}"
pass only_unrelated

# Deterministic local file-copy and publication failures. All package
# bytes and metadata remain genuine; only the selected ordinary filesystem
# operation is failed in this isolated fixture. The link failure is after
# at least one successful link, so it actually exercises rollback.
real_cp=$(command -v cp); real_ln=$(command -v ln)
export real_cp real_ln
cat > "$work/pub-mock/cp" <<'MOCK'
#!/bin/sh
if test "$#" -eq 3 && test "$1" = --; then
    case "$pub_case:$2" in
        copy:*.changes)
            printf 'COPY_FAIL\n' >> "$pub_witness"
            exit 7;;
        altered:*.deb)
            "$real_cp" "$@" || exit 1
            printf 'changed copy\n' >> "$3${2##*/}"
            printf 'ALTER_COPY\n' >> "$pub_witness"
            exit 0;;
    esac
fi
exec "$real_cp" "$@"
MOCK
cat > "$work/pub-mock/ln" <<'MOCK'
#!/bin/sh
if test "$#" -eq 4 && test "$1" = -T; then
    case "$pub_case:$3" in
        link:*.changes)
            printf 'LINK_FAIL\n' >> "$pub_witness"
            exit 7;;
        competing:*.changes)
            printf 'competing output fixture\n' > "$4"
            printf 'COMPETING\n' >> "$pub_witness"
            exit 7;;
        final:*.deb)
            "$real_ln" "$@" || exit 1
            printf 'changed final bytes\n' >> "$4"
            printf 'FINAL_CHANGE\n' >> "$pub_witness"
            exit 0;;
    esac
    "$real_ln" "$@" || exit 1
    printf 'LINK_OK\n' >> "$pub_witness"
    exit 0
fi
exec "$real_ln" "$@"
MOCK
chmod +x "$work/pub-mock/cp" "$work/pub-mock/ln"
failed_publish() (
    pub_case=$1
    pub_witness="$work/witness-$pub_case"
    PATH="$work/pub-mock:$PATH"
    export pub_case pub_witness PATH
    publish
)
for pub_case in copy altered link final; do
    reject failed_publish "$pub_case"
    pass only_unrelated
    pass test "$(verify)" = "$primary"
done
pass grep -Fxq COPY_FAIL "$work/witness-copy"
pass grep -Fxq ALTER_COPY "$work/witness-altered"
pass grep -Fxq LINK_OK "$work/witness-link"
pass grep -Fxq LINK_FAIL "$work/witness-link"
pass grep -Fxq FINAL_CHANGE "$work/witness-final"
reject failed_publish competing
pass grep -Fxq LINK_OK "$work/witness-competing"
pass grep -Fxq COMPETING "$work/witness-competing"
pass test "$(cat "$public/${changes##*/}")" = 'competing output fixture'
rm "$public/${changes##*/}"
pass only_unrelated
pass test "$(verify)" = "$primary"
# Verify a real package set can be retried after each controlled failure.
pass published_ok
clean_public
pass only_unrelated
# Reject a symlink destination without disturbing the real output directory.
mv "$public" "$work/real-public"
ln -s "$work/real-public" "$public"
reject publish
pass test -L "$public"
rm "$public"
mv "$work/real-public" "$public"
pass only_unrelated

rm "$ddeb"
metadata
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

# The same dpkg-dev environment can independently qualify unsigned sources.
sh "$root/scripts/test-debian-source-package.sh"

sh "$root/scripts/test-debian-cli-profile.sh"
