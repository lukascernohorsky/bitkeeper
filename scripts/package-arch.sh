#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Prepare an unsigned, local makepkg input directory. No network or signing.
set -eu
umask 022
export LC_ALL=C TZ=UTC
cd "$(dirname "$0")/.."
commit=$(git rev-parse --verify HEAD)
rev=$(git rev-parse --short=12 "$commit")
epoch=$(git show -s --format=%ct "$commit")
stamp=$(date -u -d "@$epoch" +%Y%m%d%H%M%S)
mkdir -p build/arch
out="build/arch/$commit"
if [ -e "$out" ] || [ -L "$out" ]; then
    echo "Output already exists: $out" >&2
    exit 1
fi
work=$(mktemp -d build/arch/.stage.XXXXXX)
trap 'rm -rf "$work"' 0
trap 'exit 1' HUP INT TERM
git show "$commit:scripts/dist.sh" > "$work/dist.sh"
cmp -s "$work/dist.sh" scripts/dist.sh || {
    echo 'Commit changes to scripts/dist.sh before preparing a snapshot.' >&2
    exit 1
}
archive=$(sh scripts/dist.sh core)
test "$archive" = "build/dist/bitkeeper-$rev-core.tar.gz"
mkdir "$work/input"
file="$work/input/bitkeeper-$rev-core.tar.gz"
cp "$archive" "$file"
test "$(tar -xOzf "$file" "bitkeeper-$rev/.bk-source-revision")" = "$commit"
test "$(tar -xOzf "$file" "bitkeeper-$rev/.bk-source-epoch")" = "$epoch"
digest=$(sha256sum "$file")
digest=${digest%% *}
git show "$commit:packaging/arch/PKGBUILD.in" > "$work/template"
sed -e "s/@COMMIT@/$commit/g" -e "s/@REV@/$rev/g" \
    -e "s/@EPOCH@/$epoch/g" -e "s/@STAMP@/$stamp/g" \
    -e "s/@SHA256@/$digest/g" "$work/template" > "$work/input/PKGBUILD"
bash -n "$work/input/PKGBUILD"
mv -T "$work/input" "$out"
printf '%s\n' "$out"
