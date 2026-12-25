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

# A known committed leap-day instant, independent of host date(1) and zone.
helper="$(pwd -P)/scripts/snapshot-version.sh"
mkdir -p "$tmp/snapshot/packaging"
printf '%s\n' 7.3.3 > "$tmp/snapshot/packaging/VERSION"
git -C "$tmp/snapshot" init -q
git -C "$tmp/snapshot" add packaging/VERSION
GIT_AUTHOR_DATE='2020-02-29T23:59:58+05:30' \
GIT_COMMITTER_DATE='2020-02-29T23:59:58+05:30' \
git -C "$tmp/snapshot" -c user.name=Fixture -c user.email=fixture@example.invalid \
    -c commit.gpgsign=false commit -qm fixture
for zone in UTC0 Europe/Prague Pacific/Honolulu Asia/Tokyo; do
    (
        cd "$tmp/snapshot"
        TZ="$zone"; export TZ
        date() { return 1; }
        . "$helper"
        test "$epoch" = 1583000998
        test "$snapshot" = "7.3.3+git20200229182958.$(git rev-parse --short=12 HEAD)"
    )
done
echo 'PASS: UTC snapshot identity across four host time zones without date(1)'
