#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Exercise actual t.parent snippets with an inert command, no network or BK.
set -eu
root=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' 0
trap 'exit 1' HUP INT TERM
# Extract only the real capture function, never execute repository operations.
sed -n '/^parent_capture() {$/,/^}$/p' "$root/src/t/t.parent" > "$work/capture"
test -s "$work/capture"
. "$work/capture"
cd "$work"
bk() {
    test "$1" = parent || return 99
    case "$CASE" in
        good|failed) printf '%s\n' 'bk://example.invalid';;
        absent|wrongzero|wrongstatus) printf '%s\n' 'This repository has no pull parent.';;
        empty|emptyabsent) :;;
        *) return 99;;
    esac
    case "$CASE" in
        good|empty|wrongzero) return 0;;
        absent|emptyabsent) return 1;;
        failed|wrongstatus) return 77;;
    esac
}
for CASE in good failed absent wrongzero wrongstatus empty emptyabsent; do
    expected=0
    case "$CASE" in absent|wrongzero|wrongstatus|emptyabsent) expected=1;; esac
    rc=0; parent_capture "$expected" GOT -il || rc=$?
    case "$CASE" in good|absent) test "$rc" -eq 0;; *) test "$rc" -eq 1;; esac
    echo "PASS: parent capture fixture $CASE"
done
# A missing capture destination cannot be mistaken for an absent parent.
CASE=absent
if parent_capture 1 missing/GOT -il 2>/dev/null; then exit 1; fi
echo 'PASS: parent capture output failure'
# Execute the actual incoming-only compare block. Old code continued after
# a mismatch, even though its diagnostic printed the unexpected output.
sed -n '/^cmp -s WANT GOT || {$/,/^}$/p' "$root/src/t/t.parent" | sed -n '1,/^}$/p' > "$work/compare"
test -s "$work/compare"
printf '%s\n' 'Pull parent: bk://host.invalid' > WANT
printf '%s\n' 'Pull parent: bk://wrong.invalid' > GOT
rc=0; sh "$work/compare" > mismatch.log 2>&1 || rc=$?
test "$rc" -eq 1
grep -F 'failed to set incoming only parent' mismatch.log
echo 'PASS: wrong incoming-only listing fails'
cp WANT GOT
sh "$work/compare"
echo 'PASS: correct incoming-only listing succeeds'
# Real recorded filenames, not underscore aliases.
mkdir -p BitKeeper/log
for name in pull-parent push-parent; do
    : > "BitKeeper/log/$name"
    line=$(grep -F "test -f BitKeeper/log/$name && fail" "$root/src/t/t.parent" | head -1)
    test -n "$line"
    rc=0; (fail() { exit 1; }; eval "$line") || rc=$?
    test "$rc" -eq 1
    rm "BitKeeper/log/$name"
    echo "PASS: actual pointer check rejects $name"
done
