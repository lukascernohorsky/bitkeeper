#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Execute the actual regression assertions using inert producers (no BK).
set -eu
root=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' 0
trap 'exit 1' HUP INT TERM
mkdir "$work/bin" "$work/repo"
cat > "$work/bin/bk" <<'MOCK'
#!/bin/sh
case "$1:$2" in
    diffs:-F*) 
        printf '%s\n' '===== Mydiffs 1.10 vs edited =====' '--- old' '+++ new' '@@ -9,3 +9,4 @@ 1.10' ' 1.8' ' 1.9' ' 1.10' '+foo'
        test "$CASE" != filterfail && { test "$CASE" != secondfail || test "$2" = '-F^1'; }; exit $?;;
    diffs:-N)
        case "$CASE" in pathmissing) :;; pathwrong) echo '+++ edited/file date';; pathboth) printf '%s\n' '+++ edited/sub/dir/file date' '+++ edited/file date';; *) echo '+++ edited/sub/dir/file date';; esac
        test "$CASE" != pathfail; exit $?;;
    sfiles:-cxg)
        test "$CASE" = listempty || printf '%s\n' dir/extra1 dir/extra2 dir/extra3
        test "$CASE" != listfail; exit $?;;
    diffs:-u)
        cat >/dev/null
        n=15; test "$CASE" != wrongcount || n=14
        while [ "$n" -gt 0 ]; do echo line; n=$((n-1)); done
        test "$CASE" != difffail; exit $?;;
    diffs:-R+) test "$CASE" != emptyfail; exit $?;;
    -Uc:diffs) printf '%s\n' 'gcc/afile | 1 +' 'gdb/afile | 1 +' 'afile     | 1 +' '3 files changed, 3 insertions(+)' ''; test "$CASE" != statfail; exit $?;;
esac
exit 99
MOCK
chmod +x "$work/bin/bk"
PATH="$work/bin:$PATH"; export PATH
cd "$work/repo"
extract() {
    awk -v start="$1" -v end="$2" 'index($0,start)==1{p=1}p{print;if(index($0,end)==1)exit}' "$3" > "$work/block"
    test -s "$work/block"
}
check() {
    for CASE in "$@"; do
        export CASE
        rc=0
        (N= NL= Q=; fail(){ exit 1; }; cmpfiles(){ cmp -s "$1" "$2" || fail; }; . "$work/block") > "$work/log" 2>&1 || rc=$?
        case "$CASE" in *ok) test "$rc" -eq 0;; *) test "$rc" -eq 1;; esac
        echo "PASS: actual diff fixture $CASE"
    done
}
extract 'bk diffs -F^1' 'echo OK' "$root/src/t/t.diffs"
check filterok filterfail secondfail
# Baseline accepted the exact expected filtered output even on producer failure.
CASE=filterfail; export CASE
bk diffs -F^1 Mydiffs | grep -v '^+++' | grep -v '^---' > OLD
cmp -s OLD WANT
echo 'PASS: historical filtered capture accepted failed producer'
extract 'bk diffs -N > RAW' 'echo OK' "$root/src/t/t.diffs"
check pathok pathmissing pathwrong pathboth pathfail
extract 'bk sfiles -cxg dir >' 'echo OK' "$root/src/t/t.diffs"
check inputok listempty listfail difffail wrongcount
# Prior pipeline could accept a complete 15-line diff after sfiles failed.
CASE=listfail; export CASE
bk sfiles -cxg dir | bk diffs -u -N - > OLD
test "$(wc -l < OLD)" -eq 15
echo 'PASS: historical list pipeline accepted failed producer'
extract 'bk diffs -R+ this-file-does-not-exist' 'echo OK' "$root/src/t/t.diffs"
check emptyok emptyfail
extract 'bk -Uc diffs --stats-only' 'cmpfiles WANT GOT' "$root/src/t/t.diffstat"
check statok statfail
