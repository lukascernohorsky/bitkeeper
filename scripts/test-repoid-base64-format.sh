#!/bin/sh
# Local, ordinary repository initialization and exact historical suffix shape.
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
# Test identity only. FreeBSD VM's default hostname can be unqualified;
# use the same local override as the reciprocal repository fixture and
# the regression harness. Keep the actual host-name check enabled.
export BK_HOST=repoid.example.test BK_USER=repoid-test
test "$("$bk" gethost)" = "$BK_HOST"
cd "$work"
cat > config <<'CONFIG'
description: Local repository ID formatting fixture
email: nobody@example.test
eoln: unix
keyword: sccs
lockwait: 0
partial_check: off
CONFIG
"$bk" setup -f -cconfig repo
"${TCLSH:-tclsh}" <<'TCL'
set f [open repo/BitKeeper/log/repo_id rb]
set line [read $f]
close $f
if {![regexp {^[^|]+\|[^|]+\|[^|]+\|[^|]+\|([A-Za-z0-9+/]{4})\n$} $line whole suffix]} {
    error "unexpected repository identifier format"
}
set decoded [binary decode base64 $suffix]
if {[string length $decoded] != 3 || [binary encode base64 $decoded] ne $suffix} {
    error "repository identifier suffix is not canonical Base64"
}
TCL
echo 'PASS: actual local repository identifier has canonical three-byte suffix'
