#!/bin/sh
# Verify evidence parsing on inert transcripts, not GUI execution.
set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
checker=scripts/check-gui-regression-log.sh
header='================= g.wish test (1/1) ==========='
done='All GUI tests passed, tell ob@linkedin.com'
case_run()
{
    want=$1; rc=$2; shift 2
    printf '%s\n' "$@" > "$work/log"
    got=0
    sh "$checker" g.wish "$rc" "$work/log" > "$work/out" || got=$?
    test "$(cut -f2 "$work/out")" = "$want"
    case "$want" in FAIL|MISSING) test "$got" -ne 0;; *) test "$got" -eq 0;; esac
}
case_run PASS 0 "$header" 'ordinary operation ...OK' "$done"
case_run PARTIAL 0 "$header" 'ordinary operation ...OK' 'optional ...skipped' "$done"
case_run SKIP 0 "$header" 'optional ...skipped' "$done"
case_run NO_ASSERTIONS 0 "$header" "$done"
case_run FAIL 1 "$header" 'ordinary operation ...OK' "$done"
case_run FAIL 0 "$header" 'ordinary operation ...OK'
case_run FAIL 0 '================= g.other test (1/1) ======' 'ordinary operation ...OK' "$done"
case_run FAIL 0 "$header" "$header" 'ordinary operation ...OK' "$done"
case_run FAIL 0 "$header" 'ERROR: test failed' 'ordinary operation ...OK' "$done"
case_run FAIL 0 "$header" 'ordinary operation ...OK' "$done" "$done"
if sh "$checker" g.wish 0 "$work/absent" > "$work/out"; then exit 1; fi
test "$(cut -f2 "$work/out")" = MISSING
echo 'PASS: 11 GUI evidence transcript cases (inert fixtures only)'
