#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Real dist.sh and vendor check entry points with an inert local Git fixture.
# No package build, BitKeeper process, fetching or external communication.
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' 0
trap 'exit 1' HUP INT TERM
repo="$work/repo"
mkdir -p "$repo/scripts" "$repo/vendor/archives" "$work/selected" "$work/content"
for script in dist.sh vendor.sh verify-source-archive.sh; do
    cp "$root/scripts/$script" "$repo/scripts/"
done
printf 'pinned dependency fixture\n' > "$work/content/README"
tar -czf "$work/selected/demo.tar.gz" -C "$work/content" README
printf 'wrong default cache\n' > "$repo/vendor/archives/demo.tar.gz"
digest=$(sha256sum < "$work/selected/demo.tar.gz")
digest=${digest%% *}
printf 'demo|1.0|demo.tar.gz|%s|https://example.invalid/demo.tar.gz\n' "$digest" > "$repo/vendor/sources.lock"
cd "$repo"
git init -q
git add scripts vendor/sources.lock
git -c user.name=Fixture -c user.email=fixture@example.invalid commit -qm fixture
commit=$(git rev-parse HEAD)
rev=$(git rev-parse --short=12 HEAD)
epoch=$(git show -s --format=%ct HEAD)
core="build/dist/bitkeeper-$rev-core.tar.gz"
full="build/dist/bitkeeper-$rev-full.tar.gz"
mkdir -p "$(dirname "$core")"
reject()
{
    if "$@" > "$work/rejected.out" 2> "$work/rejected.err"; then
        echo "Unexpected snapshot success: $*" >&2
        exit 1
    fi
    [ ! -s "$work/rejected.out" ]
}
# Existing directory was previously accepted and received a nested archive.
mkdir "$core"
reject sh scripts/dist.sh core
test -z "$(ls -A "$core")"
rmdir "$core"
test "$(sh scripts/dist.sh core)" = "$core"
sh scripts/verify-source-archive.sh "$core" "$commit" "$rev" "$epoch"
cp "$core" "$work/core.reference"
test "$(sh scripts/dist.sh core)" = "$core"
cmp "$core" "$work/core.reference"
printf 'unrelated existing result\n' > "$core"
cp "$core" "$work/other"
reject sh scripts/dist.sh core
cmp "$core" "$work/other"
rm "$core"
ln -s "$work/missing" "$core"
reject sh scripts/dist.sh core
test -L "$core"
rm "$core"
mkdir "$core.lock"
reject sh scripts/dist.sh core
test ! -e "$core"
rmdir "$core.lock"
test "$(sh scripts/dist.sh core)" = "$core"
cmp "$core" "$work/core.reference"
echo 'PASS core direct output, identical repeat, directory, different file, dangling link and busy lock'
# Default cache has the wrong bytes; selected cache is valid. The old
# implementation verified the selected path but copied from the default.
reject sh scripts/dist.sh full
test ! -e "$full"
out=$(BK_VENDOR_ARCHIVES="$work/selected" sh scripts/dist.sh full)
test "$out" = "$full"
sh scripts/verify-source-archive.sh "$full" "$commit" "$rev" "$epoch"
tar -xOzf "$full" "bitkeeper-$rev/vendor/archives/demo.tar.gz" > "$work/bundled"
cmp "$work/bundled" "$work/selected/demo.tar.gz"
cp "$full" "$work/full.reference"
test "$(BK_VENDOR_ARCHIVES="$work/selected" sh scripts/dist.sh full)" = "$full"
cmp "$full" "$work/full.reference"
rm "$full"
# A checksum tool that writes the expected digest but exits nonzero
# must not get credit for verification; the real local archive stays unchanged.
mkdir "$work/bin"
cat > "$work/bin/sha256sum" <<TOOL
#!/bin/sh
printf '%s  -\\n' '$digest'
exit 7
TOOL
chmod +x "$work/bin/sha256sum"
reject env PATH="$work/bin:$PATH" BK_VENDOR_ARCHIVES="$work/selected" sh scripts/dist.sh full
test ! -e "$full"
# The ordinary default path remains valid if its contents really match.
cp "$work/selected/demo.tar.gz" vendor/archives/demo.tar.gz
test "$(sh scripts/dist.sh full)" = "$full"
cmp "$full" "$work/full.reference"
echo 'PASS actual full archive selects and verifies copied cache bytes, failed checksum rejected, stdout path only'
# Git archive would add a second metadata entry if such a file were tracked.
printf '%s\n' 'tracked conflict' > .bk-source-revision
git add .bk-source-revision
git -c user.name=Fixture -c user.email=fixture@example.invalid commit -qm duplicate
newrev=$(git rev-parse --short=12 HEAD)
reject sh scripts/dist.sh core
test ! -e "build/dist/bitkeeper-$newrev-core.tar.gz"
echo 'PASS conflicting tracked snapshot metadata rejected before publication'
