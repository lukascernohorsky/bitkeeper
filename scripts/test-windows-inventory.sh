#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
tcl=$(command -v tclsh)
sha=$(command -v sha256sum)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' 0
trap 'exit 1' HUP INT TERM
p="$tmp/source tree"
mkdir -p "$p/src/win32/fixture/bin" "$p/.git" "$p/src/.hidden"
touch "$p/src/win32/Makefile"
printf '\000\377abc' > "$p/src/win32/fixture/bin/a b.EXE"
printf 'MSYS\nexec bk get\n' > "$p/src/.hidden/ref.tcl"
printf 'license text\n' > "$p/src/Readme.txt"
printf 'MSYS\n' > "$p/.git/ignore"
ln -s "$p" "$p/src/loop"
PATH= "$tcl" "$root/scripts/audit-windows.tcl" "$p" > "$tmp/without.tsv"
"$tcl" "$root/scripts/audit-windows.tcl" "$p" "$sha" > "$tmp/with.tsv"
awk -F '\t' '$1=="binary" && $2=="src/win32/fixture/bin/a b.EXE" && $4==5 && $5=="d242693c" && $6=="" {ok++} END {exit !(ok==1)}' "$tmp/without.tsv"
awk -F '\t' '$1=="binary" && $6=="24397706eb32f8691116fe4728d18eda7eacc40925e0ae26a5780cd8b8b13f80" {ok++} END {exit !(ok==1)}' "$tmp/with.tsv"
grep -Fq 'src/.hidden/ref.tcl' "$tmp/without.tsv"
grep -Fq 'vcs-command,external-call' "$tmp/without.tsv"
grep -Fq 'notice-candidate' "$tmp/without.tsv"
grep -Fq 'src/loop' "$tmp/without.tsv"
if grep -Fq '.git/ignore' "$tmp/without.tsv"; then exit 1; fi
if "$tcl" "$root/scripts/audit-windows.tcl" "$tmp" > "$tmp/rejected" 2>&1; then exit 1; fi
test ! -e "$root/src/win32/msys"
test ! -e "$root/src/win32/stage-msys.tcl"
test ! -e "$root/src/update_buildenv"
echo 'Windows inventory and MSYS retirement fixtures passed'
