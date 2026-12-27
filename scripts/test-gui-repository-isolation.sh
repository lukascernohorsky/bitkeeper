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
    setup) mkdir -p repository/BitKeeper; echo first > "$BK_DOTBK/state";;
    new|commit|edit|check) :;;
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
            difftool) echo BK_GUI_REPO_DIFF_OK;;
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
    test "$(grep -c '^uniq_server$' "$FAKE_AUDIT")" = 1
    test "$(find "$TMPDIR" -print | wc -l)" = 2
    for d in "$work"/outer-*; do
        test "$(cat "$d/keep")" = preserved
        test "$(find "$d" -print | wc -l)" = 2
    done
    echo "PASS: GUI smoke $attempt uses private database and compatibility lock and cleans up"
done
