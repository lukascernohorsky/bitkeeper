#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Real local BK/Git fixtures; never inspect the caller's home directory.
set -eu
case $# in
    1) gui=no ;;
    2) [ "$2" = --gui ] || exit 2; gui=yes ;;
    *) echo "usage: $0 /path/to/src/bk [--gui]" >&2; exit 2 ;;
esac
src=$(CDPATH= cd -- "$(dirname -- "$1")" && pwd -P)
bk=$src/bk
driver=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)/test-gui-repository.tcl
test -x "$bk"
work=$(mktemp -d)
work=$(CDPATH= cd -- "$work" && pwd -P)
cleanup()
{
    if [ -d "$work/home/BitKeeper" ]; then
        (cd "$work/home" && "$bk" uniq_server --quit) >/dev/null 2>&1 || :
    fi
    cd /
    rm -rf "$work"
}
trap cleanup 0
trap 'exit 1' HUP INT TERM
mkdir "$work/home" "$work/dotbk" "$work/tmp" "$work/uniq"
HOME=$work/home
BK_TEST_HOME=$HOME
BK_DOTBK=$work/dotbk
BK_TMP=$work/tmp
TMPDIR=$BK_TMP
_BK_UNIQ_DIR=$work/uniq
BK_NONET=YES
BK_NEVER_NAG=1
BK_HOST=bkci.example.test
export HOME BK_TEST_HOME BK_DOTBK BK_TMP TMPDIR _BK_UNIQ_DIR BK_NONET BK_NEVER_NAG BK_HOST
unset BK_REGRESSION BK_GUI BK_GUI_LEVEL GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE
unset GIT_COMMON_DIR GIT_OBJECT_DIRECTORY GIT_ALTERNATE_OBJECT_DIRECTORIES GIT_CONFIG_COUNT
export GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null

checkout=$HOME/Projekty/bitkeeper
mkdir -p "$checkout"
git init -q --template= "$checkout"
ln -s "$src" "$checkout/src"

# A Git-only source checkout with no BK ancestor already fails cleanly.
cd "$checkout"
rc=0
./src/bk citool > "$work/non-repo.log" 2>&1 || rc=$?
test "$rc" = 1
grep -F 'Cannot find a BitKeeper repository' "$work/non-repo.log"

# Reproduce the reported home root in a small, isolated real BK repository.
cd "$work"
"$bk" setup -Fcheckout=get home
cd "$HOME"
printf '%s\n' ordinary > tracked.txt
"$bk" new -q tracked.txt
"$bk" commit -q -y'ordinary ancestor scope fixture'
mkdir sibling
printf '%s\n' 'unrelated local fixture' > sibling/notice.txt
mkdir normal-subdir
cat > "$work/wish" <<'WISH'
#!/bin/sh
printf '%s\n' launched > "$BK_TEST_WISH_MARK"
exit 42
WISH
chmod +x "$work/wish"
BK_TEST_WISH_MARK=$work/launched
export BK_TEST_WISH_MARK

reject()
{
    rc=0
    DISPLAY=:9876 BK_WISH="$work/wish" timeout -k 2 10 ./src/bk citool > "$work/rejected.log" 2>&1 || rc=$?
    test "$rc" = 1
    test ! -e "$BK_TEST_WISH_MARK"
    grep -F "Citool refuses to scan ancestor BitKeeper repository $HOME across Git checkout $1." "$work/rejected.log"
    # The guarded lookup used by the Tcl parser rejects the same boundary.
    rc=0
    ./src/bk root --citool-implicit > "$work/guarded.log" 2>&1 || rc=$?
    test "$rc" = 1
    cmp "$work/rejected.log" "$work/guarded.log"
    # Unqualified root discovery deliberately retains existing semantics.
    test "$(./src/bk root)" = "$HOME"
}
cd "$checkout"
reject "$checkout"
# All bare repository GUI commands must refuse before launching any child.
for tool in difftool revtool csettool; do
    rc=0
    DISPLAY=:9876 BK_WISH="$work/wish" timeout -k 2 10 ./src/bk "$tool" > "$work/$tool.log" 2>&1 || rc=$?
    test "$rc" = 1
    test ! -e "$BK_TEST_WISH_MARK"
    grep -F "across Git checkout $checkout." "$work/$tool.log"
done
for standalone in default -S; do
    rc=0
    if [ "$standalone" = default ]; then
        ./src/bk root --gui-implicit > "$work/gui-root.log" 2>&1 || rc=$?
    else
        ./src/bk root --gui-implicit -S > "$work/gui-root.log" 2>&1 || rc=$?
    fi
    test "$rc" = 1
    grep -F "across Git checkout $checkout." "$work/gui-root.log"
done
alias="$HOME/Projekty/checkout alias"
ln -s "$checkout" "$alias"
cd "$alias"
reject "$checkout"
cd "$checkout"
mkdir below
ln -s "$src" below/src
cd below
reject "$checkout"
cd "$checkout"
rc=0
(unset DISPLAY; BK_WISH="$work/no-wish" ./src/bk citool) > "$work/headless.log" 2>&1 || rc=$?
test "$rc" = 1
grep -F "across Git checkout $checkout." "$work/headless.log"
test ! -e "$BK_TEST_WISH_MARK"

# A Git linked worktree has a .git file rather than a directory.
git -c user.name=Fixture -c user.email=fixture@example.invalid -c commit.gpgsign=false \
    -C "$checkout" commit -q --allow-empty -m ordinary
linked=$HOME/Projekty/linked
git -C "$checkout" worktree add -q --detach "$linked" HEAD
test -f "$linked/.git"
ln -s "$src" "$linked/src"
cd "$linked"
reject "$linked"

dispatch()
{
    rm -f "$BK_TEST_WISH_MARK"
    rc=0
    DISPLAY=:9876 BK_WISH="$work/wish" timeout -k 2 10 "$bk" citool "$@" > "$work/allowed.log" 2>&1 || rc=$?
    test "$rc" = 42
    test -f "$BK_TEST_WISH_MARK"
    rm "$BK_TEST_WISH_MARK"
}
# Explicit directory selection, genuine BK subdirectories, and a root
# shared by both VCSs must continue to work.
cd "$checkout"
dispatch "$HOME"
# Explicit paths must still dispatch; the actual Tk checks below and the
# historical GUI suites verify these parsers with genuine file content.
for tool in difftool revtool csettool; do
    rc=0
    DISPLAY=:9876 BK_WISH="$work/wish" timeout -k 2 10 "$bk" "$tool" "$HOME" > "$work/$tool-explicit.log" 2>&1 || rc=$?
    test "$rc" = 42
    test -e "$BK_TEST_WISH_MARK"
    rm "$BK_TEST_WISH_MARK"
done
cd "$HOME/normal-subdir"
test "$("$bk" root --citool-implicit)" = "$HOME"
test "$("$bk" root --gui-implicit)" = "$HOME"
dispatch
for tool in difftool revtool csettool; do
    rc=0
    DISPLAY=:9876 BK_WISH="$work/wish" timeout -k 2 10 "$bk" "$tool" > "$work/$tool-subdir.log" 2>&1 || rc=$?
    test "$rc" = 42
    test -e "$BK_TEST_WISH_MARK"
    rm "$BK_TEST_WISH_MARK"
done
cd "$work"
"$bk" setup -Fcheckout=get dual
git init -q --template= "$work/dual"
cd "$work/dual"
mkdir nested
cd nested
test "$("$bk" root --citool-implicit)" = "$work/dual"
dispatch

# A genuine nested component can have a Git marker at its own root:
# the guard stops at the local component but still selects its product.
cd "$work"
"$bk" setup -P -Fcheckout=get product
cd product
"$bk" setup -Cf component
git init -q --template= "$work/product/component"
cd component
mkdir nested
cd nested
test "$("$bk" root -S)" = "$work/product/component"
test "$("$bk" root --citool-implicit)" = "$work/product"
dispatch

if [ "$gui" = yes ]; then
    cd "$checkout"
    for mode in citool-error-button citool-error-close; do
        rc=0
        BK_GUI_LEVEL=1 timeout -k 2 15 "$bk" wish "$driver" "$mode" unused unused unused \
            > "$work/$mode.log" 2>&1 || rc=$?
        cat "$work/$mode.log"
        test "$rc" = 1
        grep -Fx "BK_GUI_CITOOL_STARTUP_${mode#citool-error-}_OK" "$work/$mode.log"
    done
    for tool in difftool revtool csettool; do
        for mode in startup-$tool startup-bare-$tool; do
            rc=0
            BK_GUI_LEVEL=1 timeout -k 2 15 "$bk" wish "$driver" "$mode" unused expect-scope-boundary unused \
                > "$work/$mode.log" 2>&1 || rc=$?
            cat "$work/$mode.log"
            test "$rc" = 1
            grep -Fx "BK_GUI_STARTUP_ERROR_VISIBLE_$tool" "$work/$mode.log"
        done
    done
    printf '%s\n' ordinary-left > local-left.txt
    printf '%s\n' ordinary-right > local-right.txt
    timeout -k 2 15 "$bk" wish "$driver" difftool-local local-left.txt ordinary-left ordinary-right \
        > "$work/difftool-explicit.log" 2>&1
    grep -Fx BK_GUI_DIFFTOOL_LOCAL_OK "$work/difftool-explicit.log"
    # Explicit file/dir selection must open the real ancestor history
    # only when the caller supplied its concrete path.
    timeout -k 2 15 "$bk" wish "$driver" smoke-revtool "$HOME/tracked.txt" unused unused \
        > "$work/revtool-explicit.log" 2>&1
    grep -Fx BK_GUI_STARTUP_VISIBLE_revtool "$work/revtool-explicit.log"
    timeout -k 2 15 "$bk" wish "$driver" smoke-csettool "$HOME" unused unused \
        > "$work/csettool-explicit.log" 2>&1
    grep -Fx BK_GUI_STARTUP_VISIBLE_csettool "$work/csettool-explicit.log"
fi
echo BK_CITOOL_CHECKOUT_SCOPE_OK
echo BK_GUI_CHECKOUT_SCOPE_OK
