#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# "bk pending" is a boolean command: 0 means pending, 1 means none.
# Confirm the independently checked underlying gfiles query as well.
set -eu
[ "$#" -eq 1 ] || exit 2
case "$1" in 0|15|18) expected=$1;; *) exit 2;; esac
work=$(mktemp -d)
trap 'rm -rf "$work"' 0
trap 'exit 1' HUP INT TERM
bk gfiles -pA > "$work/gfiles" 2> "$work/gfiles.err" || {
    cat "$work/gfiles.err" >&2; exit 1;
}
test ! -s "$work/gfiles.err" || { cat "$work/gfiles.err" >&2; exit 1; }
rc=0
bk pending > "$work/pending" 2> "$work/pending.err" || rc=$?
test ! -s "$work/pending.err" || { cat "$work/pending.err" >&2; exit 1; }
if [ "$expected" -eq 0 ]; then
    test "$rc" -eq 1 && test ! -s "$work/gfiles" && test ! -s "$work/pending" || exit 1
else
    test "$rc" -eq 0 && test -s "$work/gfiles" || exit 1
fi
count=$(wc -l < "$work/pending")
test "$count" -eq "$expected"
