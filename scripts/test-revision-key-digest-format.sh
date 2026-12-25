#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Exact ordinary historical revision fingerprints using a local independent
# digest/format oracle; no network or user repositories.
set -eu
[ "$#" -eq 1 ] || { echo "usage: $0 PATH_TO_BK" >&2; exit 2; }
dir=$(CDPATH= cd -- "$(dirname "$1")" && pwd -P)
bk="$dir/$(basename "$1")"
test -x "$bk"
work=$(mktemp -d)
mkdir "$work/home" "$work/dotbk" "$work/tmp"
export HOME="$work/home" BK_DOTBK="$work/dotbk" BK_TMP="$work/tmp" TMPDIR="$work/tmp"
export BK_NONET=YES BK_USER=revisionkey-test BK_HOST=revisionkey.example.test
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
trap 'exit 1' HUP INT TERM
cd "$work"
cat >config <<'CONFIG'
description: Ordinary revision fingerprint fixture
email: nobody@example.test
eoln: unix
keyword: sccs
lockwait: 0
partial_check: off
CONFIG
"$bk" setup -f -cconfig source
(
    cd source
    "$bk" newroot -q -k0123456789abcdef
    printf 'first ordinary revision\n' > 'filename with space'
    "$bk" new -q 'filename with space'
    "$bk" commit -q -y'ordinary first revision'
    "$bk" edit -q 'filename with space'
    printf 'second ordinary revision\n' >> 'filename with space'
    "$bk" delta -q -y'ordinary second revision' 'filename with space'
    "$bk" commit -q -y'ordinary second revision
with a second line'
)
"$bk" setup -P -f -cconfig product
(cd product; "$bk" newroot -q -k1111111111111111)
# Capture exact key, modern fingerprint, compatibility fingerprint and root
# suffix before and after the product's ordinary attach operation.
capture()
{
    repo=$1 prefix=$2
    (
        cd "$repo"
        for file in ChangeSet 'filename with space'; do
            for rev in 1.0 1.1 1.2; do
                "$bk" prs -r"$rev" -hnd':KEY:\n:MD5KEY:\n:MD5KEY_COMPAT:\n:RANDOM|1.0:' "$file" > "$work/$prefix-$(basename "$file")-$rev"
                # Both historic key forms must still find the same revision.
                expected=$("$bk" prs -r"$rev" -hnd:KEY: "$file")
                for kind in MD5KEY MD5KEY_COMPAT; do
                    md5=$("$bk" prs -r"$rev" -hnd:"$kind": "$file")
                    test "$("$bk" prs -r"$md5" -hnd:KEY: "$file")" = "$expected"
                done
            done
        done
    )
}
capture source standalone
(
    cd source
    for rev in 1.1 1.2 1.3; do
        "$bk" prs -r"$rev" -hnd:CHASH: ChangeSet > "$work/comment-$rev"
    done
)
(cd product; "$bk" attach -q "$work/source" component)
capture product/component component
"${TCLSH:-tclsh}" <<'TCL'
proc digest {text} {
    # Use OpenSSL CLI as an independent byte-level reference, not BK's
    # digest API or output to compute expected fingerprints.
    set path [file join [pwd] oracle-input]
    set f [open $path wb]
    puts -nonewline $f $text
    close $f
    set out [exec openssl dgst -md5 -binary $path | openssl base64 -A]
    return [string map {/ - + _ = {}} $out]
}
# SCCS stores each nonempty comment including its final newline. The
# displayed :C: keyword trims that newline, so use known fixture bytes.
foreach {rev comment} {1.1 {Initial repository create} 1.2 {ordinary first revision} 1.3 {ordinary second revision
with a second line}} {
    set f [open comment-$rev rb]
    set actual [string trimright [read $f] "\n"]
    close $f
    if {$actual ne [digest "$comment\n"]} {error "revision $rev: comment digest differs"}
}
puts "PASS: three ordinary revision comment hashes preserve exact stored newline bytes"
set count 0
set distinct 0
foreach path [concat [glob standalone-*] [glob component-*]] {
    set f [open $path rb]
    set lines [split [read $f] "\n"]
    close $f
    lassign $lines key actual compat root
    set fields [split $key |]
    if {[llength $fields] ni {4 5}} {error "$path: unexpected revision key"}
    set date [lindex $fields 2]
    set epoch [clock scan $date -gmt 1 -format %Y%m%d%H%M%S]
    set prefix [format %08x $epoch]
    set normalized $key
    set pathname [lindex $fields 1]
    if {[string match */ChangeSet $pathname]} {
        set normalized [join [lreplace $fields 1 1 ChangeSet] |]
    }
    if {[llength $fields] == 5} {append normalized [lindex $fields 4]}
    set expected $prefix[digest $normalized]
    set expectedCompat $prefix[digest $key$root]
    if {$actual ne $expected || $compat ne $expectedCompat} {
        error "$path: historical revision fingerprint differs"
    }
    if {$actual ne $compat} {incr distinct}
    incr count
}
if {$count != 12 || !$distinct} {error "incomplete modern/compatibility key coverage"}
puts "PASS: $count ordinary standalone/component revision keys match independent modern and compatibility fingerprints and find the same revisions ($distinct differ)"
TCL
