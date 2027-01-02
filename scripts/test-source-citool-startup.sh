#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Exercise the original source-tree executable, not an installed copy.
set -eu
case $# in
    1) gui=no ;;
    2) [ "$2" = --gui ] || exit 2; gui=yes ;;
    *) echo "usage: $0 /path/to/src/bk [--gui]" >&2; exit 2 ;;
esac
src=$(CDPATH= cd -- "$(dirname -- "$1")" && pwd -P)
bk=$src/bk
[ -x "$bk" ] && [ -f "$src/gui/lib/citool" ] || exit 2
[ ! -e "$src/.bk-data-path" ] || exit 2
work=$(mktemp -d)
cleanup()
{
    if [ -d "$work/repository/BitKeeper" ]; then
        (cd "$work/repository" && "$bk" uniq_server --quit) >/dev/null 2>&1 || :
    fi
    cd /
    rm -rf "$work"
}
trap cleanup 0
trap 'exit 1' HUP INT TERM
mkdir "$work/home" "$work/tmp" "$work/uniq" "$work/outside" "$work/dotbk"
HOME=$work/home
BK_TEST_HOME=$HOME
TMPDIR=$work/tmp
BK_DOTBK=$work/dotbk
BK_TMP=$work/tmp
_BK_UNIQ_DIR=$work/uniq
BK_NONET=YES
BK_NEVER_NAG=1
BK_HOST=bkci.example.test
export HOME BK_TEST_HOME TMPDIR BK_DOTBK BK_TMP _BK_UNIQ_DIR BK_NONET BK_NEVER_NAG BK_HOST
unset BK_REGRESSION BK_GUI_LEVEL BK_GUI
cd "$work/outside"
if "$bk" root >/dev/null 2>&1; then
    echo "Unexpected repository in outside fixture" >&2
    exit 1
fi

# Check the actual data root despite inherited stale installation variables.
printf '%s\n' 'puts $::env(BK_DATA)' > "$work/data.tcl"
actual=$(BK_DATA="$work/stale" BK_BIN="$work/stale" "$bk" tclsh "$work/data.tcl")
test "$actual" = "$src"

# A failed launch must not reach Wish, even if a configured executable exists.
cat > "$work/wish" <<'WISH'
#!/bin/sh
printf '%s\n' invoked > "$BK_TEST_WISH_MARK"
exit 42
WISH
chmod +x "$work/wish"
BK_TEST_WISH_MARK=$work/wish-launched
export BK_TEST_WISH_MARK
reject()
{
    rc=0
    timeout -k 2 10 "$bk" citool > "$work/citool.log" 2>&1 || rc=$?
    cat "$work/citool.log"
    test "$rc" = 1
    grep -Fx "Cannot find a BitKeeper repository for $(pwd -P)." "$work/citool.log"
    grep -Fx 'root: cannot find package root.' "$work/citool.log"
    test ! -e "$BK_TEST_WISH_MARK"
    test ! -e BitKeeper
}
# No X display and no configured Wish required; no child process.
(unset DISPLAY; BK_WISH="$work/wish"; export BK_WISH; reject)
(unset DISPLAY; BK_WISH="$work/no-wish"; export BK_WISH; reject)
# Same failure with the actual X display and configured interpreter.
reject
# Explicit arguments are not swallowed by the native preflight.
rc=0
BK_WISH="$work/wish" timeout -k 2 10 "$bk" citool --help > "$work/help.log" 2>&1 || rc=$?
test "$rc" = 42
test -e "$BK_TEST_WISH_MARK"
rm "$BK_TEST_WISH_MARK"
# Nested invocation still goes through the GUI parser, not the native guard.
rc=0
BK_GUI_LEVEL=1 BK_WISH="$work/wish" timeout -k 2 10 "$bk" citool > "$work/nested.log" 2>&1 || rc=$?
test "$rc" = 42
test -e "$BK_TEST_WISH_MARK"
echo BK_SOURCE_CITOOL_OUTSIDE_OK
# When CI supplies a real display, exercise the same source binary on an
# actual clean repository and the explicit-directory path from outside it.
# Neither is allowed to be intercepted by the new preflight.
if [ "$gui" = yes ]; then
    cd "$work"
    "$bk" setup -Fcheckout=get repository
    cd repository
    printf '%s\n' ordinary > tracked.txt
    "$bk" new -q tracked.txt
    "$bk" commit -q -y'ordinary source Citool fixture'
    timeout -k 2 15 "$bk" citool > "$work/clean.log" 2>&1
    grep -F 'No files found to checkin' "$work/clean.log"
    cd "$work/outside"
    timeout -k 2 15 "$bk" citool "$work/repository" > "$work/explicit.log" 2>&1
    grep -F 'No files found to checkin' "$work/explicit.log"
    echo BK_SOURCE_CITOOL_CLEAN_AND_EXPLICIT_OK
fi
