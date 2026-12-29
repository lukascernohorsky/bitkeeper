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
root=$(pwd -P)
revision=$(git rev-parse HEAD)
verify() { sh "$root/scripts/verify-release-manifest.sh" "$@"; }
verify "$tmp/one" "$revision" "$b" "$a"
# Checkout-independent verification, from a directory containing only files.
(cd "$tmp" && verify one "$revision" "$a" "$b")

# Real command availability profiles, without changing the existing system.
# The restricted PATH contains all non-checksum commands used by the two
# scripts, and no sha256sum/sha256. Exercise actual shasum when available.
mkdir "$tmp/tools"
for cmd in git grep mktemp rm sort awk wc tr cat cmp; do
    tool=$(command -v "$cmd")
    test -x "$tool"
    ln -s "$tool" "$tmp/tools/$cmd"
done
if tool=$(command -v shasum); then
    test -x "$tool"
    ln -s "$tool" "$tmp/tools/shasum"
    PATH="$tmp/tools" /bin/sh scripts/release-manifest.sh "$a" "$b" > "$tmp/shasum"
    cmp "$tmp/one" "$tmp/shasum"
    (cd "$tmp" && PATH="$tmp/tools" /bin/sh "$root/scripts/verify-release-manifest.sh" one "$revision" "$b" "$a")
    rm "$tmp/tools/shasum"
    echo 'PASS: actual shasum-only manifest and standalone verifier'
else
    echo 'SKIP: actual shasum executable unavailable'
fi
for mode in emitter verifier; do
    rc=0
    case "$mode" in
        emitter) PATH="$tmp/tools" /bin/sh scripts/release-manifest.sh "$a" "$b" > "$tmp/nohash.out" 2> "$tmp/nohash.err" || rc=$?;;
        verifier) PATH="$tmp/tools" /bin/sh "$root/scripts/verify-release-manifest.sh" "$tmp/one" "$revision" "$a" "$b" > "$tmp/nohash.out" 2> "$tmp/nohash.err" || rc=$?;;
    esac
    test "$rc" -eq 2
    test ! -s "$tmp/nohash.out"
    grep -F 'No SHA-256 checksum command available' "$tmp/nohash.err"
done
echo 'PASS: both release manifest entrypoints reject missing checksum backend'

# A provider can fail or emit a malformed line; never publish partial TSV
# or a successful verifier result. These are inert tool-output fixtures.
cat > "$tmp/tools/shasum" <<'TOOL'
#!/bin/sh
case "$BK_HASH_FIXTURE" in
    short) printf '%063d  -\n' 0;;
    malformed) printf 'z%063d  -\n' 0;;
    failed) printf '%064d  -\n' 0; exit 7;;
    *) exit 99;;
esac
TOOL
chmod +x "$tmp/tools/shasum"
for fixture in short malformed failed; do
    for mode in emitter verifier; do
        rc=0
        case "$mode" in
            emitter) BK_HASH_FIXTURE="$fixture" PATH="$tmp/tools" /bin/sh scripts/release-manifest.sh "$a" "$b" > "$tmp/badhash.out" 2> "$tmp/badhash.err" || rc=$?;;
            verifier) BK_HASH_FIXTURE="$fixture" PATH="$tmp/tools" /bin/sh "$root/scripts/verify-release-manifest.sh" "$tmp/one" "$revision" "$a" "$b" > "$tmp/badhash.out" 2> "$tmp/badhash.err" || rc=$?;;
        esac
        case "$fixture" in failed) test "$rc" -eq 7;; *) test "$rc" -eq 2; grep -F 'Invalid SHA-256 checksum' "$tmp/badhash.err" >/dev/null;; esac
        test ! -s "$tmp/badhash.out"
    done
done
rm "$tmp/tools/shasum"
echo 'PASS: six malformed or failed checksum-provider cases rejected'
reject_verify() {
    if verify "$@" > "$tmp/out" 2>&1; then
        echo 'Accepted inconsistent release evidence' >&2; exit 1
    fi
}
reject_verify "$tmp/one" "$revision" "$a"
reject_verify "$tmp/one" "$revision" "$a" "$b" "$b"
other_revision=$(printf '%040d' 0)
reject_verify "$tmp/one" "$other_revision" "$a" "$b"
printf abcd > "$a"
reject_verify "$tmp/one" "$revision" "$a" "$b"
printf abd > "$a"
reject_verify "$tmp/one" "$revision" "$a" "$b"
printf abc > "$a"
sed '1d' "$tmp/one" > "$tmp/invalid"
reject_verify "$tmp/invalid" "$revision" "$a" "$b"
sed '$d' "$tmp/one" > "$tmp/incomplete"
reject_verify "$tmp/incomplete" "$revision" "$a" "$b"
{ cat "$tmp/one"; tail -n 1 "$tmp/one"; } > "$tmp/duplicate"
reject_verify "$tmp/duplicate" "$revision" "$a" "$b"
printf test > "$tmp/bitkeeper-extra.pkg"
reject_verify "$tmp/one" "$revision" "$a" "$b" "$tmp/bitkeeper-extra.pkg"
mkdir "$tmp/link"
ln -s "$a" "$tmp/link/${a##*/}"
reject_verify "$tmp/one" "$revision" "$tmp/link/${a##*/}" "$b"
reject_verify "$tmp/one" "$revision" "$a" "$tmp/bitkeeper-missing.pkg"
echo 'PASS: offline release verification (2 valid, 11 inconsistent evidence cases rejected)'
ln -s "$a" "$tmp/bitkeeper-link.pkg"
printf abc > "$tmp/key.pem"
for bad in "$a" "$tmp/bitkeeper-link.pkg" "$tmp/key.pem"; do
    if manifest "$a" "$bad" > "$tmp/out" 2>/dev/null; then exit 1; fi
    test ! -s "$tmp/out"
done


# Real Debian/Ubuntu artifact names: debug package and both Deb822
# companions are in the same explicitly selected hash inventory.
deb="$tmp/bitkeeper_7.3.3+git20261227121624.178b0110d7ad-1_amd64.deb"
ddeb="$tmp/bitkeeper-dbgsym_7.3.3+git20261227121624.178b0110d7ad-1_amd64.ddeb"
info="$tmp/bitkeeper_7.3.3+git20261227121624.178b0110d7ad-1_amd64.buildinfo"
ledger="$tmp/bitkeeper_7.3.3+git20261227121624.178b0110d7ad-1_amd64.changes"
printf '%s\n' main > "$deb"
printf '%s\n' debug > "$ddeb"
printf '%s\n' buildinfo > "$info"
printf '%s\n' changes > "$ledger"
manifest "$deb" "$ddeb" "$info" "$ledger" > "$tmp/debian.tsv"
manifest "$ledger" "$info" "$ddeb" "$deb" > "$tmp/debian-reordered.tsv"
cmp "$tmp/debian.tsv" "$tmp/debian-reordered.tsv"
(cd "$tmp" && verify debian.tsv "$revision" "$ledger" "$deb" "$info" "$ddeb")
reject_verify "$tmp/debian.tsv" "$revision" "$deb" "$info" "$ledger"
reject_verify "$tmp/debian.tsv" "$revision" "$deb" "$ddeb" "$ledger"
reject_verify "$tmp/debian.tsv" "$revision" "$deb" "$ddeb" "$info"
reject_verify "$tmp/debian.tsv" "$revision" "$deb" "$ddeb" "$info" "$ledger" "$ledger"
printf '%s\n' tamper > "$ddeb"
reject_verify "$tmp/debian.tsv" "$revision" "$deb" "$ddeb" "$info" "$ledger"
printf '%s\n' debug > "$ddeb"
printf '%s\n' tamper > "$info"
reject_verify "$tmp/debian.tsv" "$revision" "$deb" "$ddeb" "$info" "$ledger"
printf '%s\n' buildinfo > "$info"
printf '%s\n' tamper > "$ledger"
reject_verify "$tmp/debian.tsv" "$revision" "$deb" "$ddeb" "$info" "$ledger"
printf '%s\n' changes > "$ledger"
verify "$tmp/debian.tsv" "$revision" "$deb" "$ddeb" "$info" "$ledger"
echo 'PASS: complete Debian/Ubuntu inventory including .ddeb, .buildinfo and .changes; seven missing/duplicate/changed cases rejected'

# pkgsrc binary package names use the .tgz suffix. Keep an actual local
# compressed inert tar fixture distinct from source distfiles and .pkg.
mkdir "$tmp/pkgsrc"
printf '%s\n' '@name bitkeeper-7.3.3' '@cwd /usr/pkg' 'share/fixture.txt' > "$tmp/pkgsrc/+CONTENTS"
printf '%s\n' 'Inert package fixture' > "$tmp/pkgsrc/+COMMENT"
printf '%s\n' 'Manifest transport fixture, not an installed package' > "$tmp/pkgsrc/+DESC"
mkdir "$tmp/pkgsrc/share"
printf '%s\n' 'fixture content' > "$tmp/pkgsrc/share/fixture.txt"
pkgsrc="$tmp/bitkeeper-7.3.3.tgz"
tar -czf "$pkgsrc" -C "$tmp/pkgsrc" +CONTENTS +COMMENT +DESC share/fixture.txt
tar -tzf "$pkgsrc" > "$tmp/pkgsrc.contents"
grep -Fx '+CONTENTS' "$tmp/pkgsrc.contents"
manifest "$pkgsrc" "$a" > "$tmp/pkgsrc-one.tsv"
manifest "$a" "$pkgsrc" > "$tmp/pkgsrc-two.tsv"
cmp "$tmp/pkgsrc-one.tsv" "$tmp/pkgsrc-two.tsv"
(cd "$tmp" && verify pkgsrc-one.tsv "$revision" "$a" "$pkgsrc")
reject_verify "$tmp/pkgsrc-one.tsv" "$revision" "$a"
reject_verify "$tmp/pkgsrc-one.tsv" "$revision" "$a" "$pkgsrc" "$pkgsrc"
cp "$pkgsrc" "$tmp/other-7.3.3.tgz"
if manifest "$tmp/other-7.3.3.tgz" > "$tmp/out" 2>/dev/null; then exit 1; fi
test ! -s "$tmp/out"
reject_verify "$tmp/pkgsrc-one.tsv" "$revision" "$a" "$tmp/other-7.3.3.tgz"
echo 'PASS: pkgsrc .tgz manifest and standalone verification; separate from native installation'

# A failed or malformed byte-count provider must never publish a
# malformed manifest or be hidden by a normalizer. Preserve BSD padding.
rm "$tmp/tools/wc"
for backend in sha256sum sha256 shasum; do
    if tool=$(command -v "$backend"); then
        ln -s "$tool" "$tmp/tools/$backend"
        break
    fi
done
cat > "$tmp/tools/wc" <<'TOOL'
#!/bin/sh
case "$BK_SIZE_FIXTURE" in
    failed) printf '3\n'; exit 7;;
    empty) :;;
    zero) printf '0\n';;
    malformed) printf '3x\n';;
    split) printf '1 2\n';;
    multiline) printf '3\n3\n';;
    padded) printf '   3  \n';;
    *) exit 99;;
esac
TOOL
chmod +x "$tmp/tools/wc"
BK_SIZE_FIXTURE=padded PATH="$tmp/tools" /bin/sh scripts/release-manifest.sh "$a" "$b" > "$tmp/padded"
cmp "$tmp/one" "$tmp/padded"
BK_SIZE_FIXTURE=padded PATH="$tmp/tools" /bin/sh "$root/scripts/verify-release-manifest.sh" "$tmp/one" "$revision" "$a" "$b"
for fixture in failed empty zero malformed split multiline; do
    for mode in emitter verifier; do
        rc=0
        case "$mode" in
            emitter) BK_SIZE_FIXTURE="$fixture" PATH="$tmp/tools" /bin/sh scripts/release-manifest.sh "$a" "$b" > "$tmp/badsize.out" 2> "$tmp/badsize.err" || rc=$?;;
            verifier) BK_SIZE_FIXTURE="$fixture" PATH="$tmp/tools" /bin/sh "$root/scripts/verify-release-manifest.sh" "$tmp/one" "$revision" "$a" "$b" > "$tmp/badsize.out" 2> "$tmp/badsize.err" || rc=$?;;
        esac
        case "$fixture" in failed) test "$rc" -eq 7;; *) test "$rc" -eq 2; grep -Fx 'Invalid artifact byte count' "$tmp/badsize.err" >/dev/null;; esac
        test ! -s "$tmp/badsize.out"
    done
done
echo 'PASS: actual BSD-padded byte count accepted and twelve failed/malformed byte-count cases rejected'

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
