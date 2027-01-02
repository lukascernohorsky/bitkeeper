#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Inert command fixture for the POSIX GUI repository smoke harness.
# No real BitKeeper executable, display, or network access.
set -eu
root=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
candidate=${1:-"$root/scripts/test-gui-repository.sh"}
case "$candidate" in /*) ;; *) candidate="$PWD/$candidate";; esac
work=$(mktemp -d)
trap 'rm -rf "$work"' 0
trap 'exit 1' HUP INT TERM
mkdir "$work/outer-home" "$work/outer-dotbk" "$work/outer-tmp" "$work/outer-uniq"
for d in "$work"/outer-*; do printf '%s\n' preserved > "$d/keep"; done
export HOME="$work/outer-home" BK_DOTBK="$work/outer-dotbk" BK_TMP="$work/outer-tmp"
export TMPDIR="$work/outer-tmp" _BK_UNIQ_DIR="$work/outer-uniq"
export FAKE_OUTER="$work" FAKE_AUDIT="$work/audit"
cat > "$work/bk" <<'MOCK'
#!/bin/sh
set -eu
fixture=${HOME%/home}
test "$HOME" != "$FAKE_OUTER/outer-home"
test "$BK_TEST_HOME" = "$HOME"
test "$BK_DOTBK" = "$fixture/dotbk" || { echo 'inherited compatibility lock directory' >&2; exit 97; }
test "$_BK_UNIQ_DIR" = "$fixture/uniq"
test "$BK_TMP" = "$fixture/tmp" && test "$TMPDIR" = "$BK_TMP"
test -d "$BK_DOTBK" && test -d "$_BK_UNIQ_DIR" && test -d "$BK_TMP"
printf '%s\n' "$1" >> "$FAKE_AUDIT"
case "$1" in
    root) test -d BitKeeper ;;
    setup) mkdir -p repository/BitKeeper; echo first > "$BK_DOTBK/state";;
    new|commit|edit|check) :;;
    revtool|csettool|difftool)
        if [ -d BitKeeper ]; then
            test "$1" = difftool && test "$#" -eq 1 && test "${BK_REGRESSION:-}" = YES
            echo 'No files found with differences'
        else
            test "$#" -eq 1 || { test "$#" -eq 2 && test "$2" = -S; }
            echo 'Cannot find a BitKeeper repository'
            exit 1
        fi;;
    fmtool) echo 'does not exist or is not readable'; exit 1;;
    fm3tool) echo 'absent-merge'; exit 1;;
    citool)
        test -z "${BK_REGRESSION:-}"
        if [ -d BitKeeper ]; then
            test "$#" -eq 1 && test "${BK_GUI_LEVEL:-}" = 0
            echo 'No files found to checkin'
        elif [ "$#" -eq 2 ] && [ -d "$2/BitKeeper" ]; then
            echo 'No files found to checkin'
        else
            test "$#" -eq 1
            echo 'Cannot find a BitKeeper repository'
            exit 1
        fi;;
    prs)
        state=$(cat "$BK_DOTBK/state")
        case "$2" in
            -hd:KEY:) echo "key-$state";;
            -hd:REV:) echo "rev-$state";;
            -hd:C:) case "$4" in ChangeSet) echo 'native GUI changeset';; tracked.txt) echo 'native GUI file revision';; *) exit 98;; esac;;
            *) exit 98;;
        esac;;
    wish)
        case "$3" in
            startup-*) echo "BK_GUI_STARTUP_ERROR_VISIBLE_${3#startup-}"; exit 1;;
            smoke-*) echo "BK_GUI_STARTUP_VISIBLE_${3#smoke-}";;
            citool-error-*) echo "BK_GUI_CITOOL_STARTUP_${3#citool-error-}_OK"; exit 1;;
            renametool-wait) echo BK_GUI_RENAMETOOL_WAIT_CLOSE_OK;;
            difftool-local) echo BK_GUI_DIFFTOOL_LOCAL_OK;;
            difftool) echo BK_GUI_REPO_DIFF_OK;;
            difftool-close) echo BK_GUI_REPO_DIFF_CLOSE_OK;;
            citool)
                if [ "${FAKE_CITOOL_FAIL:-0}" = 1 ]; then exit 7; fi
                echo second > "$BK_DOTBK/state"
                echo BK_GUI_REPO_COMMIT_CONFIRMED;;
            *) exit 98;;
        esac;;
    get) cat tracked.txt;;
    uniq_server) test "$2" = --quit;;
    *) exit 98;;
esac
MOCK
chmod +x "$work/bk"
# BSD wc pads its count; the find producer must succeed independently
# before its output can establish an exact two-record inventory.
assert_clean_directory()
{
    if ! find "$1" -print > "$work/find.paths"; then
        echo "Cannot inventory $1" >&2
        return 1
    fi
    count=$(awk 'END {print NR}' "$work/find.paths") || return 1
    if [ "$count" -ne 2 ]; then
        echo "Unexpected inventory for $1: $count records" >&2
        return 1
    fi
}
for attempt in success failure; do
    : > "$FAKE_AUDIT"
    FAKE_CITOOL_FAIL=0
    if [ "$attempt" = failure ]; then FAKE_CITOOL_FAIL=1; fi
    export FAKE_CITOOL_FAIL
    rc=0
    sh "$candidate" "$work/bk" > "$work/$attempt.log" 2>&1 || rc=$?
    if [ "$attempt" = success ]; then
        test "$rc" = 0 || { cat "$work/$attempt.log"; exit 1; }
        grep -Fx BK_POSIX_GUI_REPO_OK "$work/$attempt.log" >/dev/null
    else
        test "$rc" != 0
        grep -Fx 'Installed citool test failed' "$work/$attempt.log" >/dev/null
        if grep -F BK_POSIX_GUI_REPO_OK "$work/$attempt.log"; then exit 1; fi
    fi
    quit_count=$(awk '$0=="uniq_server" {n++} END {print n+0}' "$FAKE_AUDIT") || exit 1
    test "$quit_count" -eq 1
    assert_clean_directory "$TMPDIR"
    for d in "$work"/outer-*; do
        marker=$(cat "$d/keep") || exit 1
        test "$marker" = preserved
        assert_clean_directory "$d"
    done
    echo "PASS: GUI smoke $attempt uses private database and compatibility lock and cleans up"
done
