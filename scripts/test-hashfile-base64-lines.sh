#!/bin/sh
# Ordinary local binary-field serialization, independent Tcl reference.
set -eu
[ "$#" -eq 1 ] || { echo "usage: $0 PATH_TO_BK" >&2; exit 2; }
dir=$(CDPATH= cd -- "$(dirname "$1")" && pwd -P)
bk="$dir/$(basename "$1")"
test -x "$bk"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
trap 'exit 1' HUP INT TERM
mkdir "$work/dotbk" "$work/tmp"
export BK_DOTBK="$work/dotbk" BK_TMP="$work/tmp" TMPDIR="$work/tmp" BK_NONET=YES
cd "$work"
"${TCLSH:-tclsh}" <<'TCL'
foreach n {1 47 48 49 95 96 97} {
    set data "\u0001[string repeat A [expr {$n-1}]]"
    set file [open "input-$n" w]
    puts $file "@key base64"
    puts $file [binary encode base64 -maxlen 64 $data]
    close $file
}
TCL
for f in input-*; do
    { cat "$f"; printf '\n'; } > want
    "$bk" _hashfile_test -w "$f" > got
    cmp want got
done
echo 'PASS: seven ordinary hashfile binary-field line layouts'
