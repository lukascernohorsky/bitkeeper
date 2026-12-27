#!/bin/sh
# Compare a historical dynamically linked reference with a current build.
set -eu
[ "$#" -eq 2 ] || { echo "usage: $0 REFERENCE_BK QUALIFICATION_BK" >&2; exit 2; }
case "$(uname -s)" in Linux|FreeBSD) ;; *) echo 'Native ELF qualification requires Linux or FreeBSD' >&2; exit 2;; esac
resolve_bk()
{
    dir=$(CDPATH= cd -- "$(dirname -- "$1")" && pwd -P) || return 1
    test "$(basename -- "$1")" = bk && test -x "$dir/bk" && test -f "$dir/newroot.o" || return 1
    printf '%s/bk\n' "$dir"
}
reference=$(resolve_bk "$1") || { echo 'Invalid reference build' >&2; exit 2; }
candidate=$(resolve_bk "$2") || { echo 'Invalid candidate build' >&2; exit 2; }
test "$reference" != "$candidate"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
trap 'exit 1' HUP INT TERM
readelf -d "$reference" > "$work/reference.dynamic"
readelf -d "$candidate" > "$work/candidate.dynamic"
# Reference uses the system shared library. Ensure the actual binary lost
# the direct dependency and the actual newroot object has no mp_* imports.
grep -E 'NEEDED[)[:space:]].*libtommath\.so' "$work/reference.dynamic"
if grep -E 'NEEDED[)[:space:]].*libtommath\.so' "$work/candidate.dynamic"; then exit 1; fi
nm -u "$(dirname "$reference")/newroot.o" > "$work/reference.imports"
nm -u "$(dirname "$candidate")/newroot.o" > "$work/candidate.imports"
grep -E '[[:space:]]mp_init$' "$work/reference.imports"
if grep -E '[[:space:]]mp_[[:alnum:]_]+$' "$work/candidate.imports"; then exit 1; fi
grep -E '[[:space:]]bk_rootid_xor_base36$' "$work/candidate.imports"
# Also check the linked candidate for direct TomMath imports, independent of
# the dependency table. The shared libraries themselves are not rewritten.
nm -u "$candidate" > "$work/linked.imports"
if grep -E '[[:space:]]mp_[[:alnum:]_]+(@.*)?$' "$work/linked.imports"; then exit 1; fi
printf '%s\n' 'PASS: candidate binary has no direct TomMath dependency/imports'
sh "$(dirname "$0")/test-rootid-provider-compat.sh" "$reference" "$candidate"
