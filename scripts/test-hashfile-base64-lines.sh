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
# Old ordinary alternate layouts are normalized to the exact same
# canonical binary field; the reference is independent Tcl output.
"${TCLSH:-tclsh}" <<'TCL'
set data "\u0001[string repeat A 95]Z"
set canon [binary encode base64 -maxlen 64 $data]
set full [binary encode base64 $data]
foreach {name value newline} [list canonical $canon "\n" \
    crlf [string map [list "\n" "\r\n"] $canon] "\r\n" \
    unwrapped $full "\n" spaced [string map [list A "A "] $canon] "\n" \
    blank "\n$canon" "\n"] {
    set f [open "layout-$name" wb]
    puts -nonewline $f "@key base64${newline}$value$newline"
    close $f
}
set f [open layout-want wb]
puts -nonewline $f "@key base64\n$canon\n\n"
close $f
TCL
for f in layout-canonical layout-crlf layout-unwrapped layout-spaced layout-blank; do
    "$bk" _hashfile_test -w "$f" > got
    cmp layout-want got
done
echo 'PASS: five ordinary hashfile input layouts normalize identically'
# Long, ordinarily formatted historical fields: test exact normalization of
# consecutive records and both sides of the native 48-byte group boundary.
"${TCLSH:-tclsh}" <<'TCL'
foreach n {48 49 96 97 192 255 256} {
    set data "\u0001[string repeat A [expr {$n-1}]]"
    set canon [binary encode base64 -maxlen 64 $data]
    set full [binary encode base64 $data]
    set spaced [string map [list A "A \t"] $full]
    set unpadded [string trimright $full =]
    set formatted [string map [list A "A\r\v\f"] $full]
    foreach {name value newline} [list unwrapped $full "\n" spaced $spaced "\n" \
        crlf $full "\r\n" unpadded $unpadded "\n" formatted $formatted "\n"] {
        set f [open "wide-$n-$name" wb]
        puts -nonewline $f "@key base64${newline}$value${newline}@next${newline}ordinary$newline"
        close $f
    }
    set f [open "wide-$n-want" wb]
    puts -nonewline $f "@key base64\n$canon\n\n@next\nordinary\n"
    close $f
}
TCL
for n in 48 49 96 97 192 255 256; do
    for form in unwrapped spaced crlf unpadded formatted; do
        "$bk" _hashfile_test -w "wide-$n-$form" > got
        cmp "wide-$n-want" got
    done
done
echo 'PASS: thirty-five ordinary long hashfile layouts retain the following field'
