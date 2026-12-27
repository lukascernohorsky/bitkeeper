#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Ordinary local source archive integrity fixtures; no BitKeeper execution.
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' 0
trap 'exit 1' HUP INT TERM
commit=0123456789abcdef0123456789abcdef01234567
rev=0123456789ab
epoch=1730000000
tree="bitkeeper-$rev"
mkdir "$work/$tree"
printf '%s\n' "$commit" > "$work/$tree/.bk-source-revision"
printf '%s\n' "$epoch" > "$work/$tree/.bk-source-epoch"
printf '%s\n' 'ordinary fixture' > "$work/$tree/file.txt"
build()
{
    (cd "$work"; tar -czf "$1" "$tree")
}
check()
{
    sh "$root/scripts/verify-source-archive.sh" "$@"
}
reject()
{
    if check "$@" > "$work/rejected.log" 2>&1; then
        echo "Unexpected acceptance: $*" >&2; exit 1
    fi
    rejected=$((rejected+1))
}
rejected=0
build "$work/good.tar.gz"
check "$work/good.tar.gz" "$commit" "$rev" "$epoch"
cp "$work/good.tar.gz" "$work/bitkeeper_7.3.3.orig.tar.gz"
check "$work/bitkeeper_7.3.3.orig.tar.gz" "$commit" "$rev" "$epoch"
reject "$work/good.tar.gz" "$commit" "$rev" 1730000001
reject "$work/good.tar.gz" "${rev}1111111111111111111111111111" "$rev" "$epoch"
reject "$work/good.tar.gz" "$commit" 0123456789ac "$epoch"
reject "$work/good.tar.gz" "$commit" "$rev" invalid
printf '%s' "$commit" > "$work/$tree/.bk-source-revision"
build "$work/no-newline.tar.gz"
# The previous command-substitution comparison silently accepted this.
test "$(tar -xOzf "$work/no-newline.tar.gz" "$tree/.bk-source-revision")" = "$commit"
reject "$work/no-newline.tar.gz" "$commit" "$rev" "$epoch"
printf '%s\n\n' "$commit" > "$work/$tree/.bk-source-revision"
build "$work/extra-newline.tar.gz"
test "$(tar -xOzf "$work/extra-newline.tar.gz" "$tree/.bk-source-revision")" = "$commit"
reject "$work/extra-newline.tar.gz" "$commit" "$rev" "$epoch"
printf '%s\n' "$commit" > "$work/$tree/.bk-source-revision"
# tar -r produces a second real member with an identical name.
(cd "$work"; tar -cf duplicate.tar "$tree"; tar -rf duplicate.tar "$tree/.bk-source-revision")
gzip -c "$work/duplicate.tar" > "$work/duplicate.tar.gz"
reject "$work/duplicate.tar.gz" "$commit" "$rev" "$epoch"
(cd "$work"; tar -cf duplicate-epoch.tar "$tree"; tar -rf duplicate-epoch.tar "$tree/.bk-source-epoch")
gzip -c "$work/duplicate-epoch.tar" > "$work/duplicate-epoch.tar.gz"
reject "$work/duplicate-epoch.tar.gz" "$commit" "$rev" "$epoch"
rm "$work/$tree/.bk-source-epoch"
build "$work/missing.tar.gz"
reject "$work/missing.tar.gz" "$commit" "$rev" "$epoch"
# An interrupted copy of an otherwise valid archive.
bytes=$(wc -c < "$work/good.tar.gz")
dd if="$work/good.tar.gz" of="$work/truncated.tar.gz" bs=1 count="$((bytes-8))" 2>/dev/null
reject "$work/truncated.tar.gz" "$commit" "$rev" "$epoch"
ln -s "$work/good.tar.gz" "$work/linked.tar.gz"
reject "$work/linked.tar.gz" "$commit" "$rev" "$epoch"
test "$rejected" -eq 11
echo "PASS source archive snapshot metadata (2 valid, $rejected rejected inconsistencies)"
