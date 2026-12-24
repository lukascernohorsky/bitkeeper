#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
set -eu
[ "$#" -eq 1 ] || exit 2
dir=$(CDPATH= cd -- "$(dirname "$1")" && pwd -P)
bk="$dir/$(basename "$1")"
work=$(mktemp -d)
mkdir "$work/home" "$work/dotbk" "$work/tmp"
export HOME="$work/home" BK_DOTBK="$work/dotbk" BK_TMP="$work/tmp" TMPDIR="$work/tmp"
export BK_NONET=YES BK_USER=bam-test BK_HOST=bam.example.test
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
description: Local binary artifact identifier fixture
email: nobody@example.test
eoln: unix
keyword: sccs
lockwait: 0
partial_check: off
BAM: 1k
CONFIG
"$bk" setup -f -cconfig config-repo
for size in 8191 8192 8193 96000; do
cd "$work"
export SIZE="$size"
"${TCLSH:-tclsh}" <<'TCL'
set f [open payload wb]
set data [string repeat "ordinary\x00fixture\n" 6000]
puts -nonewline $f [string range $data 0 [expr {$::env(SIZE)-1}]]
close $f
TCL
openssl dgst -md5 -binary payload > payload.md5
"${TCLSH:-tclsh}" <<'TCL' > want
set f [open payload rb]; set data [read $f]; close $f
set f [open payload.md5 rb]; set md5 [read $f]; close $f
set encoded [string trimright [string map [list + _ / -] [binary encode base64 $md5]] =]
puts "[format %08x [zlib adler32 $data 0]].$encoded"
TCL
cd config-repo
name="ordinary-binary-$size"
cp ../payload "$name"
BK_CONFIG='BAM:1k!' "$bk" new -q "$name"
"$bk" prs -hr+ -nd:ENC: "$name" | grep -Fx BAM
"$bk" prs -hr+ -nd:BAMHASH: "$name" > ../got
cmp ../want ../got
"$bk" get -qkp -r+ "$name" > ../decoded
cmp ../payload ../decoded
done
echo 'PASS: ordinary binary artifact ID matches independent checksum formatting and reads back'
