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
BK_HOST=bkci.example.test
export HOME BK_TEST_HOME TMPDIR BK_DOTBK BK_TMP _BK_UNIQ_DIR BK_NONET BK_HOST
unset BK_REGRESSION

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
