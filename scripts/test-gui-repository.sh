#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Run the same Tk driver as the Windows GUI test against an installed bk.
# The caller supplies the X display (normally Xvfb in CI).
set -eu
[ "$#" -eq 1 ] || { echo "usage: $0 /path/to/installed/bk" >&2; exit 2; }
case $1 in
    /*) bk=$1 ;;
    *)  bk=$PWD/$1 ;;
esac
driver=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)/test-gui-repository.tcl
[ -x "$bk" ] && [ -f "$driver" ] || exit 2

work=$(mktemp -d)
cleanup()
{
    cd "$work"
    if [ -d repository/BitKeeper ]; then
        "$bk" uniq_server --quit >/dev/null 2>&1 || :
    fi
    cd /
    rm -rf "$work"
}
trap cleanup 0
trap 'exit 1' HUP INT TERM
mkdir "$work/home" "$work/tmp" "$work/uniq" "$work/dotbk"
HOME=$work/home
BK_TEST_HOME=$HOME
TMPDIR=$work/tmp
# _BK_UNIQ_DIR separates the current daemon database, but the legacy
# compatibility lock is stored under BK_DOTBK/bk-keys. Isolate both.
BK_DOTBK=$work/dotbk
BK_TMP=$work/tmp
_BK_UNIQ_DIR=$work/uniq
BK_NONET=YES
BK_NEVER_NAG=1
BK_HOST=bkci.example.test
export HOME BK_TEST_HOME TMPDIR BK_DOTBK BK_TMP _BK_UNIQ_DIR BK_NONET BK_NEVER_NAG BK_HOST
unset BK_REGRESSION

# The reported failure occurs before a repository is initialized. Do not
# inherit a GUI nesting level or BK_REGRESSION from the test driver.
mkdir "$work/outside"
cd "$work/outside"
unset BK_GUI_LEVEL
if "$bk" root >/dev/null 2>&1; then
    echo "Outside fixture unexpectedly belongs to a repository" >&2
    exit 1
fi
rc=0
"$bk" citool >"$work/citool-outside.log" 2>&1 || rc=$?
cat "$work/citool-outside.log"
test "$rc" = 1
grep -F 'Cannot find a BitKeeper repository' "$work/citool-outside.log"
test ! -e BitKeeper
echo 'BK_GUI_CITOOL_OUTSIDE_OK'
# All repository-only entry points must reject both default and standalone
# startup without reaching a hidden modal dialog or reporting false success.
for tool in revtool csettool difftool; do
    for flag in default -S; do
        rc=0
        if [ "$flag" = default ]; then
            "$bk" "$tool" >"$work/$tool-$flag.log" 2>&1 || rc=$?
        else
            "$bk" "$tool" "$flag" >"$work/$tool-$flag.log" 2>&1 || rc=$?
        fi
        cat "$work/$tool-$flag.log"
        test "$rc" = 1
        grep -F 'Cannot find a BitKeeper repository' "$work/$tool-$flag.log"
    done
done
rc=0
"$bk" fmtool absent-left absent-right absent-output >"$work/fmtool-missing.log" 2>&1 || rc=$?
cat "$work/fmtool-missing.log"
test "$rc" = 1
grep -F 'does not exist or is not readable' "$work/fmtool-missing.log"
test ! -e absent-output
rc=0
"$bk" fm3tool absent-merge >"$work/fm3tool-missing.log" 2>&1 || rc=$?
cat "$work/fm3tool-missing.log"
test "$rc" = 1
grep -F 'absent-merge' "$work/fm3tool-missing.log"
echo 'BK_GUI_OTHER_STARTUP_ERRORS_OK'
# Run the error paths as genuine nested GUI launches as well. The modal
# parent observer in the Tcl driver rejects every hidden/nonexistent parent.
for tool in revtool csettool fmtool fm3tool; do
    rc=0
    BK_GUI_LEVEL=1 "$bk" wish "$driver" "startup-$tool" unused unused unused \
        >"$work/gui-startup-$tool.log" 2>&1 || rc=$?
    cat "$work/gui-startup-$tool.log"
    test "$rc" = 1
    grep -Fx "BK_GUI_STARTUP_ERROR_VISIBLE_$tool" "$work/gui-startup-$tool.log"
done
# All remaining tools' startup windows, without submitting forms or
# choosing installation/setup actions. The install destination is inert.
for tool in helptool setuptool installtool msgtool outputtool bugform supportform; do
    "$bk" wish "$driver" "smoke-$tool" unused unused unused \
        >"$work/gui-smoke-$tool.log" 2>&1
    cat "$work/gui-smoke-$tool.log"
    grep -Fx "BK_GUI_STARTUP_VISIBLE_$tool" "$work/gui-smoke-$tool.log"
done
test ! -e unused-install-destination
test ! -e BitKeeper
echo 'BK_GUI_STARTUP_DIALOG_PARENTS_OK'
# Rename Tool must show and close while its ordinary input producer is
# still open, without performing repository operations on partial input.
mkfifo "$work/rename-input"
sleep 4 >"$work/rename-input" &
feeder=$!
rc=0
"$bk" wish "$driver" renametool-wait unused unused unused <"$work/rename-input" \
    >"$work/renametool-wait.log" 2>&1 || rc=$?
wait "$feeder"
cat "$work/renametool-wait.log"
test "$rc" = 0
grep -Fx 'BK_GUI_RENAMETOOL_WAIT_CLOSE_OK' "$work/renametool-wait.log"
# Plain local-file comparison must remain usable outside repositories.
printf '%s\n' ordinary-left > local-left.txt
printf '%s\n' ordinary-right > local-right.txt
"$bk" wish "$driver" difftool-local local-left.txt ordinary-left ordinary-right \
    >"$work/difftool-local.log" 2>&1
cat "$work/difftool-local.log"
grep -Fx 'BK_GUI_DIFFTOOL_LOCAL_OK' "$work/difftool-local.log"
# Simulate a genuine GUI child. Its error window must be visible and close
# through either the button or the window-manager protocol, even though
# the packaged script withdraws the Tk root before repository discovery.
for mode in citool-error-button citool-error-close; do
    rc=0
    BK_GUI_LEVEL=1 "$bk" wish "$driver" "$mode" unused unused unused \
        >"$work/$mode.log" 2>&1 || rc=$?
    cat "$work/$mode.log"
    test "$rc" = 1
    grep -Fx "BK_GUI_CITOOL_STARTUP_${mode#citool-error-}_OK" "$work/$mode.log"
done
test ! -e BitKeeper
cd "$work"
"$bk" setup -Fcheckout=get repository
cd repository
file=tracked.txt
before=native-original-line
after=native-replacement-line
printf '%s\n' "$before" > "$file"
"$bk" new -q "$file"
"$bk" commit -q -y'native GUI baseline'
old_key=$("$bk" prs -hd:KEY: -r+ ChangeSet)
old_rev=$("$bk" prs -hd:REV: -r+ "$file")
test -n "$old_key"
test -n "$old_rev"
# An argument-free clean repository must complete, not spin on the
# initially empty panes. Regression mode captures the ordinary message.
if ! BK_REGRESSION=YES "$bk" difftool >"$work/difftool-empty.log" 2>&1; then
    cat "$work/difftool-empty.log" >&2
    exit 1
fi
grep -F 'No files found with differences' "$work/difftool-empty.log"
echo "BK_GUI_REPO_DIFF_EMPTY_OK"
# Test the public Citool command in the same truly clean repository,
# without regression mode masking a modal startup dialog.
if ! BK_GUI_LEVEL=0 "$bk" citool >"$work/citool-empty.log" 2>&1; then
    cat "$work/citool-empty.log" >&2
    exit 1
fi
grep -F 'No files found to checkin' "$work/citool-empty.log"
echo "BK_GUI_REPO_CITOOL_EMPTY_OK"
# An explicit directory is usable even from the non-repository fixture.
(cd "$work/outside" && "$bk" citool "$work/repository") \
    >"$work/citool-explicit.log" 2>&1
grep -F 'No files found to checkin' "$work/citool-explicit.log"
echo 'BK_GUI_CITOOL_EXPLICIT_DIRECTORY_OK'
"$bk" edit "$file"
printf '%s\n' "$after" > "$file"

run_driver()
{
    log=$work/$1.log
    if "$bk" wish "$driver" "$1" "$file" "$before" "$after" >"$log" 2>&1; then
        cat "$log"
        grep -Fx "$2" "$log" >/dev/null
    else
        cat "$log" >&2
        echo "Installed $1 test failed" >&2
        return 1
    fi
}

run_driver difftool BK_GUI_REPO_DIFF_OK
run_driver difftool-close BK_GUI_REPO_DIFF_CLOSE_OK
test "$("$bk" prs -hd:KEY: -r+ ChangeSet)" = "$old_key"
run_driver citool BK_GUI_REPO_COMMIT_CONFIRMED

new_key=$("$bk" prs -hd:KEY: -r+ ChangeSet)
new_rev=$("$bk" prs -hd:REV: -r+ "$file")
comment=$("$bk" prs -hd:C: -r+ ChangeSet)
file_comment=$("$bk" prs -hd:C: -r+ "$file")
contents=$("$bk" get -p -r+ "$file")
if [ -z "$new_key" ] || [ "$new_key" = "$old_key" ] ||
   [ -z "$new_rev" ] || [ "$new_rev" = "$old_rev" ] ||
   [ "$comment" != 'native GUI changeset' ] ||
   [ "$file_comment" != 'native GUI file revision' ] ||
   [ "$contents" != "$after" ]; then
    echo "Check In Tool did not create the expected changeset and file revision" >&2
    exit 1
fi
"$bk" check
echo "BK_POSIX_GUI_REPO_OK"
