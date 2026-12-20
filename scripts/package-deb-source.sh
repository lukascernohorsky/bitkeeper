#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Produce unsigned Debian 13+ testing sources from the committed core archive.
set -eu
umask 022
export LC_ALL=C TZ=UTC
cd "$(dirname "$0")/.."
commit=$(git rev-parse --verify HEAD)
rev=$(git rev-parse --short=12 "$commit")
epoch=$(git show -s --format=%ct "$commit")
export SOURCE_DATE_EPOCH="$epoch"
upstream="7.3.3+git$(date -u -d "@$epoch" +%Y%m%d%H%M%S).$rev"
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
archive=$(sh scripts/dist.sh core)
orig="bitkeeper_$upstream.orig.tar.gz"
debtar="bitkeeper_$version.debian.tar.xz"
dsc="bitkeeper_$version.dsc"
cp "$archive" "$work/$orig"
cd "$work"
tar -xzf "$orig"
tree="bitkeeper-$rev"
test "$(cat "$tree/.bk-source-revision")" = "$commit"
test "$(cat "$tree/.bk-source-epoch")" = "$epoch"
test ! -e "$tree/debian"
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
dpkg-source -x "output/$dsc" extracted
cmp "$tree/.bk-source-revision" extracted/.bk-source-revision
cmp "$tree/.bk-source-epoch" extracted/.bk-source-epoch
diff -r "$tree/debian" extracted/debian
test -x extracted/debian/rules
test -x extracted/configure
mv -T output "$out"
printf 'Unsigned Debian testing sources: %s\n' "$out"
