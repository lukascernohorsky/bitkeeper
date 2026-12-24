#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Check ordinary local repository storage directory names with an independent digest.
set -eu
[ "$#" -eq 1 ] || exit 2
dir=$(CDPATH= cd -- "$(dirname "$1")" && pwd -P)
bk="$dir/$(basename "$1")"
work=$(mktemp -d)
mkdir "$work/home" "$work/dotbk" "$work/tmp"
export HOME="$work/home" BK_DOTBK="$work/dotbk" BK_TMP="$work/tmp" TMPDIR="$work/tmp"
export BK_NONET=YES BK_USER=fanout-test BK_HOST=fanout.example.test
unset BK_BIN BK_CONFIG BK_REGRESSION
cleanup()
{
    for db in "$BK_DOTBK"/bk-keys-db/*; do
        [ -d "$db" ] || continue
        "$bk" uniq_server -q --dir="$db" --quit >/dev/null 2>&1 || :
    done
    rm -rf "$work"
}
trap cleanup EXIT
cd "$work"
cat >config <<'CONFIG'
description: Ordinary local storage fanout fixture
email: nobody@example.test
eoln: unix
keyword: sccs
lockwait: 0
partial_check: off
CONFIG
"$bk" setup -f -cconfig repo
cd repo
prefix()
{
    printf '%s' "$1" | openssl dgst -md5 -r | cut -c1-2
}
pathlog=$("$bk" repos --pathlog)
hostdir=$(dirname "$pathlog")
test "$(basename "$(dirname "$hostdir")")" = "$(prefix "$(basename "$hostdir")")"
for name in "ordinary-file" "file with space"; do
    printf 'ordinary local file\n' >"$name"
    "$bk" new -q "$name"
    "$bk" commit -q -y'ordinary fanout test'
    "$bk" rm "$name"
done
"$bk" gfiles BitKeeper/deleted > "$work/deleted"
count=0
while IFS= read -r path; do
    basename=$(basename "$path")
    fanout=$(basename "$(dirname "$path")")
    test "$fanout" = "$(prefix "$basename")"
    count=$((count+1))
done < "$work/deleted"
test "$count" -eq 2
echo 'PASS: repository log and two ordinary deleted-file storage prefixes match independent MD5'
