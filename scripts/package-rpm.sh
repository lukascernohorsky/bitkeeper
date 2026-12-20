#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Prepare an isolated rpmbuild tree containing only committed source inputs.
set -eu
umask 022
export LC_ALL=C TZ=UTC
cd "$(dirname "$0")/.."
commit=$(git rev-parse --verify HEAD)
rev=$(git rev-parse --short=12 "$commit")
epoch=$(git show -s --format=%ct "$commit")
stamp=$(date -u -d "@$epoch" +%Y%m%d%H%M%S)
mkdir -p build/rpm
out="$PWD/build/rpm/$commit"
if [ -e "$out" ] || [ -L "$out" ]; then
    echo "Output already exists: $out" >&2
    exit 1
fi
work=$(mktemp -d build/rpm/.stage.XXXXXX)
trap 'rm -rf "$work"' 0
trap 'exit 1' HUP INT TERM
git show "$commit:scripts/dist.sh" > "$work/dist.sh"
cmp -s "$work/dist.sh" scripts/dist.sh || {
    echo 'Commit changes to scripts/dist.sh before preparing a snapshot.' >&2
    exit 1
}
archive=$(sh scripts/dist.sh core)
test "$archive" = "build/dist/bitkeeper-$rev-core.tar.gz"
for dir in BUILD BUILDROOT RPMS SOURCES SPECS SRPMS; do
    mkdir -p "$work/top/$dir"
done
file="$work/top/SOURCES/bitkeeper-$rev-core.tar.gz"
cp "$archive" "$file"
test "$(tar -xOzf "$file" "bitkeeper-$rev/.bk-source-revision")" = "$commit"
test "$(tar -xOzf "$file" "bitkeeper-$rev/.bk-source-epoch")" = "$epoch"
digest=$(sha256sum "$file")
digest=${digest%% *}
git show "$commit:packaging/rpm/bitkeeper.spec.in" > "$work/template"
sed -e "s/@COMMIT@/$commit/g" -e "s/@REV@/$rev/g" \
    -e "s/@EPOCH@/$epoch/g" -e "s/@STAMP@/$stamp/g" \
    -e "s/@SHA256@/$digest/g" "$work/template" > "$work/top/SPECS/bitkeeper.spec"
mv -T "$work/top" "$out"
printf '%s\n' "$out"
