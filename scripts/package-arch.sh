#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Prepare an unsigned, local makepkg input directory. No network or signing.
set -eu
umask 022
export LC_ALL=C TZ=UTC
cd "$(dirname "$0")/.."
. ./scripts/snapshot-version.sh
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
sh scripts/verify-source-archive.sh "$file" "$commit" "$rev" "$epoch"
git show "$commit:packaging/arch/PKGBUILD.in" > "$work/template"
sh scripts/render-package-recipe.sh "$work/template" "$file" "$base_version" "$commit" "$rev" "$epoch" "$stamp" "$work/input/PKGBUILD"
bash -n "$work/input/PKGBUILD"
sh scripts/package-publish-dir.sh "$work/input" "$out"
printf '%s\n' "$out"
