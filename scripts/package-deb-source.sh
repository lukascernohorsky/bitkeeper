#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Produce unsigned Debian 13+ testing sources from the committed core archive.
set -eu
umask 022
export LC_ALL=C TZ=UTC
cd "$(dirname "$0")/.."
root=$PWD
. ./scripts/snapshot-version.sh
export SOURCE_DATE_EPOCH="$epoch"
upstream=$snapshot
version="$upstream-1"
out="$PWD/build/debian-source/$commit"
mkdir -p build/debian-source
if [ -e "$out" ] || [ -L "$out" ]; then
    echo "Output already exists: $out" >&2
    exit 1
fi
work=$(mktemp -d "$PWD/build/debian-source/.stage.XXXXXX")
trap 'rm -rf "$work"' EXIT
trap 'exit 1' HUP INT TERM
git show "$commit:scripts/dist.sh" > "$work/dist.sh"
cmp -s "$work/dist.sh" scripts/dist.sh || {
    echo 'Commit changes to scripts/dist.sh before preparing a snapshot.' >&2
    exit 1
}
archive=$(sh scripts/dist.sh core)
test "$archive" = "build/dist/bitkeeper-$rev-core.tar.gz"
orig="bitkeeper_$upstream.orig.tar.gz"
debtar="bitkeeper_$version.debian.tar.xz"
dsc="bitkeeper_$version.dsc"
cp "$archive" "$work/$orig"
sh scripts/verify-source-archive.sh "$work/$orig" "$commit" "$rev" "$epoch"
cd "$work"
tar -xzf "$orig"
tree="bitkeeper-$rev"
test "$(cat "$tree/.bk-source-revision")" = "$commit"
test "$(cat "$tree/.bk-source-epoch")" = "$epoch"
test ! -e "$tree/debian" && test ! -L "$tree/debian"
# A committed .pc directory is not this unpatched quilt upload recipe.
test ! -e "$tree/.pc" && test ! -L "$tree/.pc"
cp -R "$tree/packaging/debian" "$tree/debian"
chmod 0755 "$tree/debian/rules"
test "$(cat "$tree/debian/source/format")" = '3.0 (quilt)'
# Use the public placeholder from committed control. Never read local identity.
maintainer=$(sed -n 's/^Maintainer: //p' "$tree/debian/control")
test -n "$maintainer"
printf 'bitkeeper (%s) UNRELEASED; urgency=medium\n\n  * Testing snapshot %s.\n\n -- %s  %s\n' \
    "$version" "$commit" "$maintainer" "$(date -Ru -d "@$epoch")" > "$tree/debian/changelog"
if [ ! -e "$tree/debian/copyright" ]; then
    {
        echo 'Testing snapshot only. The Debian copyright inventory is pending review.'
        cat "$tree/LICENSE" "$tree/NOTICE"
    } > "$tree/debian/copyright"
fi
test -s "$tree/debian/copyright"
dpkg-source -Zxz -b "$tree"
mkdir output
mv "$orig" "$debtar" "$dsc" output/
# Verify the upload set independently of dpkg-source extraction; the
# original upstream archive must still be the exact committed snapshot.
perl "$root/scripts/check-debian-source-metadata.pl" output "$version" >&2
cmp "$root/$archive" "output/$orig"
sh "$root/scripts/verify-source-archive.sh" "output/$orig" "$commit" "$rev" "$epoch"
dpkg-source -x "output/$dsc" extracted
cmp "$tree/.bk-source-revision" extracted/.bk-source-revision
cmp "$tree/.bk-source-epoch" extracted/.bk-source-epoch
# dpkg-source may create its normal unpatched quilt housekeeping
# directory. Verify precisely its four ordinary files, including the
# empty applied-patches list, rather than ignoring an arbitrary tree.
if [ -e extracted/.pc ] || [ -L extracted/.pc ]; then
    test -d extracted/.pc && test ! -L extracted/.pc
    mkdir expected-pc
    : > expected-pc/applied-patches
    printf '%s\n' series > expected-pc/.quilt_series
    printf '%s\n' debian/patches > expected-pc/.quilt_patches
    printf '%s\n' 2 > expected-pc/.version
    diff -qr --no-dereference expected-pc extracted/.pc
    test ! -e "$tree/.pc" && test ! -L "$tree/.pc"
    mv expected-pc "$tree/.pc"
fi
# The current quilt recipe has no patches. Every reconstructed source
# and Debian metadata path, content and symlink target must match.
diff -qr --no-dereference "$tree" extracted
# Git archives record executable files separately from ordinary files;
# verify the executable-path inventory, not only configure and rules.
(cd "$tree"; find . -type f -perm /111 -print) > expected-exec
(cd extracted; find . -type f -perm /111 -print) > actual-exec
sort expected-exec > expected-exec.sorted
sort actual-exec > actual-exec.sorted
cmp expected-exec.sorted actual-exec.sorted
test -x extracted/debian/rules
test -x extracted/configure
sh "$root/scripts/package-publish-dir.sh" output "$out"
printf 'Unsigned Debian testing sources: %s\n' "$out"
