#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Inspect ELF metadata only. Never load or execute the inspected files.
# Output a validated selected-files TSV for the separate pkg_info inventory.
set -eu
[ "$#" -eq 3 ] || { echo "usage: $0 READELF BK-ELF soname-path-origin.tsv" >&2; exit 2; }
export LC_ALL=C
reader=$1
binary=$2
map=$3
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
sh "$root/scripts/check-freebsd-test-release.sh" --if-freebsd >&2
fail() { printf '%s\n' "pkgsrc ELF map: $*" >&2; exit 1; }
file_path() {
    case "$1" in /*) ;; *) return 1;; esac
    [ -f "$1" ] && [ ! -L "$1" ]
}
file_path "$binary" || fail "use the real absolute BitKeeper executable"
[ -f "$map" ] && [ ! -L "$map" ] || fail "use a regular map file"
work=$(mktemp -d)
trap 'rm -rf "$work"' 0
trap 'exit 1' HUP INT TERM
# Four explicit selected library files. No directory search or inference
# from metadata, and no aliases or duplicate names/paths/origins.
if ! awk -F '\t' '
    NF!=3 || $2 !~ /^\/[A-Za-z0-9_+./~-]+$/ || $2 ~ /\/\.?\.?(\/|$)/ ||
        names[$1]++ || paths[$2]++ || origins[$3]++ {bad=1; next}
    $3=="security/openssl" && $1=="libcrypto.so.3" {print; n++;next}
    $3=="devel/pcre2" && $1 ~ /^libpcre2-8\.so\.[0-9]+([.][0-9]+)*$/ {print;n++;next}
    $3=="archivers/lz4" && $1 ~ /^liblz4\.so\.[0-9]+([.][0-9]+)*$/ {print;n++;next}
    $3=="devel/zlib" && $1 ~ /^libz\.so\.[0-9]+([.][0-9]+)*$/ {print;n++;next}
    {bad=1}
    END{if(bad || n!=4) exit 1}
' "$map" > "$work/map"; then
    fail "expected four distinct versioned system-library names, paths and origins"
fi
header() {
    "$reader" -W -h "$1" > "$work/header" || fail "ELF header reader failed: $1"
    if ! awk '
        /^[[:space:]]*Class:/ {if (++c!=1 || $2 !~ /^ELF(32|64)$/ || NF!=2) bad=1; cls=$2}
        /^[[:space:]]*Data:/ {if (++d!=1 || NF<2) bad=1; $1=$1; data=$0}
        /^[[:space:]]*Machine:/ {if (++m!=1 || NF<2) bad=1; $1=$1; machine=$0}
        END{if(bad || c!=1 || d!=1 || m!=1)exit 1; print cls;print data;print machine}
    ' "$work/header" > "$2"; then fail "invalid ELF architecture: $1"; fi
}
dynamic() {
    "$reader" -W -d "$1" > "$work/dynamic" || fail "ELF dynamic reader failed: $1"
    tag=$2
    if ! awk -v tag="($tag)" '
        index($0,tag) {
            if ($0 !~ /\[[-+.A-Za-z0-9_]+\][[:space:]]*$/) {bad=1;next}
            sub(/^.*\[/,"");sub(/\][[:space:]]*$/,"")
            if(seen[$0]++)bad=1; n++
            print
        }
        END{if(bad || !n) exit 1}
    ' "$work/dynamic" > "$3"; then fail "invalid or absent $tag entries: $1"; fi
}
header "$binary" "$work/binary.arch"
grep -Eq '^[[:space:]]*Type:[[:space:]]+(DYN|EXEC)([[:space:]]|$)' "$work/header" ||
    fail "not a dynamic ELF executable"
"$reader" -W -l "$binary" > "$work/program" || fail "ELF program reader failed"
grep -Eq '^[[:space:]]*INTERP[[:space:]]' "$work/program" || fail "no ELF interpreter"
dynamic "$binary" NEEDED "$work/needed"
if grep -Eq '^lib(ssl|tomcrypt|tommath)\.so([.]|$)' "$work/needed"; then
    fail "unexpected direct SSL or retired TomCrypt/TomMath dependency"
fi
# Reject ambiguous multiple ABI versions of any selected direct provider.
if ! awk '
    /^libcrypto\.so([.]|$)/ {crypto++}
    /^libpcre2-8\.so([.]|$)/ {pcre++}
    /^liblz4\.so([.]|$)/ {lz4++}
    /^libz\.so([.]|$)/ {zlib++}
    END{exit !(crypto==1 && pcre==1 && lz4==1 && zlib==1)}
' "$work/needed"; then fail "missing or ambiguous direct system-library provider"; fi
# Check directly requested identities, not the dynamic loader's resolution.
# The separate package inventory verifies the real files' local ownership.
tab=$(printf '\t')
while IFS="$tab" read -r name path origin; do
    grep -Fx "$name" "$work/needed" >/dev/null || fail "missing direct dependency: $name"
    file_path "$path" || fail "missing real library file: $path"
    header "$path" "$work/library.arch"
    grep -Eq '^[[:space:]]*Type:[[:space:]]+DYN([[:space:]]|$)' "$work/header" ||
        fail "not a shared ELF library: $path"
    cmp -s "$work/binary.arch" "$work/library.arch" || fail "ELF architecture mismatch: $path"
    dynamic "$path" SONAME "$work/soname"
    [ "$(cat "$work/soname")" = "$name" ] || fail "ELF SONAME mismatch: $path"
done < "$work/map"
cat "$work/map"
printf '%s\n' BK_PKGSRC_ELF_IDENTITIES_COMPLETE >&2
