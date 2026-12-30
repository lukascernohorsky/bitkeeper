#!/bin/sh
set -eu
test "$#" -eq 3
name=$1 rc=$2 log=$3
case "$name" in g.*) ;; *) exit 2;; esac
case "$name" in *[!A-Za-z0-9._+-]*) exit 2;; esac
case "$rc" in ''|*[!0-9]*) exit 2;; esac
test -f "$log" && test ! -L "$log" && test -s "$log" || { printf '%s\tMISSING\t0\t0\t0\n' "$name"; exit 1; }
awk -v name="$name" -v rc="$rc" '
  /^.*\.OK$/ {ok++}
  /\.skipped$/ {skip++}
  /\.\.failed \(bug/ {bugs++}
  $1 ~ /^=+$/ && $2==name && $3=="test" && $4=="(1/1)" {header++}
  /^All GUI tests passed, tell ob@linkedin.com$/ {complete++}
  /^(ERROR:|The following GUI tests failed:|failure of )/ {errors++}
  END {
    status=(rc!=0 || complete!=1 || header!=1 || errors)?"FAIL":(ok&&(skip||bugs)?"PARTIAL":(ok?"PASS":((skip||bugs)?"SKIP":"NO_ASSERTIONS")));
    printf "%s\t%s\t%d\t%d\t%d\n",name,status,ok,skip,bugs;
    exit(status=="FAIL");
  }' "$log"
