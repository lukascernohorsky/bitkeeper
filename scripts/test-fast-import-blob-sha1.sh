#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Ordinary unmarked blobs, referenced by Git's independently calculated SHA-1.
set -eu
[ "$#" -eq 1 ] || exit 2
dir=$(CDPATH= cd -- "$(dirname "$1")" && pwd -P)
bk="$dir/$(basename "$1")"
work=$(mktemp -d)
mkdir "$work/home" "$work/dotbk" "$work/tmp" "$work/import"
export HOME="$work/home" BK_DOTBK="$work/dotbk" BK_TMP="$work/tmp" TMPDIR="$work/tmp"
export BK_NONET=YES BK_USER=import-test BK_HOST=import.example.test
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
printf 'ordinary imported text\n' > text
dd if=/dev/zero of=binary bs=4096 count=2 2>/dev/null
printf 'ordinary payload\n' >> binary
text_id=$(git -c init.defaultObjectFormat=sha1 hash-object text)
binary_id=$(git -c init.defaultObjectFormat=sha1 hash-object binary)
test "${#text_id}" = 40
test "${#binary_id}" = 40
{
    for file in text binary; do
        printf 'blob\ndata %s\n' "$(wc -c <"$file" | tr -d '[:space:]')"
        cat "$file"
        printf '\n'
    done
    printf 'commit refs/heads/master\nmark :1\ncommitter Import Test <import@example.test> 1735000000 +0000\ndata 15\nordinary import\n'
    printf 'M 100644 %s text\nM 100644 %s binary\n\n' "$text_id" "$binary_id"
} > stream
cd import
"$bk" fast-import < ../stream
"$bk" get -qkp -r+ text > ../text.got
"$bk" get -qkp -r+ binary > ../binary.got
cmp ../text ../text.got
cmp ../binary ../binary.got
echo 'PASS: Git SHA-1 unmarked text and multiblock binary blob imports'
