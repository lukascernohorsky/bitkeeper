#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Inert command-status tests; no actual BitKeeper, socket or DNS use.
set -eu
root=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
helper="$root/src/t/clone-pending-check.sh"
work=$(mktemp -d)
trap 'rm -rf "$work"' 0
trap 'exit 1' HUP INT TERM
mkdir "$work/bin"
cat > "$work/bin/bk" <<'MOCK'
#!/bin/sh
set -eu
case "$1" in
    gfiles)
        test "$2" = -pA || exit 99
        case "$CASE" in
            gfilesfail) exit 7;;
            unexpected|normal18|failed18|short18) echo tracked.txt;;
        esac
        exit 0;;
    pending)
        case "$CASE" in
            normal0|gfilesfail|unexpected) exit 1;;
            wrongzero) exit 0;;
            errzero) echo error >&2; exit 1;;
            normal18|failed18|short18)
                count=18
                [ "$CASE" != short18 ] || count=17
                i=0
                while [ "$i" -lt "$count" ]; do echo fixture; i=$((i+1)); done
                [ "$CASE" != failed18 ] || exit 7
                exit 0;;
        esac;;
esac
exit 99
MOCK
chmod +x "$work/bin/bk"
PATH="$work/bin:$PATH"; export PATH
for CASE in normal0 normal18 gfilesfail wrongzero unexpected errzero failed18 short18; do
    export CASE
    expected=0
    case "$CASE" in normal18|failed18|short18) expected=18;; esac
    rc=0; sh "$helper" "$expected" > "$work/$CASE.log" 2>&1 || rc=$?
    case "$CASE" in
        normal0|normal18) test "$rc" -eq 0;;
        *) test "$rc" -eq 1;;
    esac
    echo "PASS: clone pending fixture $CASE"
done
# Actual original pipelines treated producer errors as successful counts.
for CASE in gfilesfail wrongzero failed18; do
    export CASE
    expected=0; [ "$CASE" != failed18 ] || expected=18
    count=$(bk pending | wc -l)
    test "$count" -eq "$expected"
    echo "PASS: old count pipeline falsely accepted $CASE"
done
# doit.sh and the parallel Makefile export BK_ROOT, not BKSRC.
# Execute the actual test call sites from an unrelated test repository.
for expected in 0 18; do
    CASE=normal$expected; export CASE
    line=$(grep -F "clone-pending-check.sh\" $expected || fail" "$root/src/t/t.clone")
    test -n "$line"
    (
        cd "$work"
        unset BKSRC
        BK_ROOT=$root; export BK_ROOT
        fail() { exit 1; }
        eval "$line"
    )
    echo "PASS: actual clone test call resolves BK_ROOT for $expected"
done
