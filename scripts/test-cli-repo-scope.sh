#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Exercise implicit CLI scope in ordinary, entirely private repositories.
set -eu
[ "$#" -eq 1 ] || { echo "usage: $0 /path/to/src/bk" >&2; exit 2; }
bkdir=$(CDPATH= cd -- "$(dirname -- "$1")" && pwd -P)
bk=$bkdir/bk
test -x "$bk"
work=$(mktemp -d)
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
export GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null
cd "$work"
rc=0
"$bk" status > "$work/no-repo" 2>&1 || rc=$?
test "$rc" = 1
grep -F 'cannot find package root' "$work/no-repo"
"$bk" setup -Fcheckout=get home
cd "$HOME"
printf '%s\n' ordinary > ancestor.txt
"$bk" new -q ancestor.txt
"$bk" commit -q -y'ancestor fixture'
printf '%s\n' pending > pending.txt
"$bk" new -q pending.txt
"$bk" changes -1 > "$work/head-before"
"$bk" pending > "$work/pending-before"
grep -F pending.txt "$work/pending-before"
mkdir -p normal-subdir Projekty/source
checkout=$HOME/Projekty/source
git init -q --template= "$checkout"
printf '%s\n' checkout-only > "$checkout/local.txt"

reject()
{
    rc=0
    timeout -k 2 10 "$bk" "$@" > "$work/rejected" 2>&1 || rc=$?
    test "$rc" = 1
    grep -F "ancestor BitKeeper repository $HOME across Git checkout $checkout." "$work/rejected"
}
cd "$checkout"
# Plain diagnostic and locally scoped listing deliberately retain semantics.
test "$("$bk" root)" = "$HOME"
"$bk" gfiles -x > "$work/local"
grep -Fx local.txt "$work/local"
! grep -F pending.txt "$work/local"
# Repository-wide CLI defaults must not select the unrelated ancestor.
reject status
reject status -v
reject pending
reject pending -q
reject changes -1
reject check
reject commit -q -y'not this repository'
reject pull -q
reject push -q
reject abort
reject resolve
reject unpull
reject repostats
reject csets -T
reject fast-export -q
# A linked Git worktree has a .git file, not directory.
git -c user.name=Fixture -c user.email=fixture@example.invalid -c commit.gpgsign=false \
    commit -q --allow-empty -m ordinary
linked=$HOME/Projekty/linked
git worktree add -q --detach "$linked" HEAD
test -f "$linked/.git"
(cd "$linked"; checkout=$linked; reject status; reject pending)
# Deliberate directory and global root selection are still available.
"$bk" status "$HOME" > "$work/status-explicit"
grep -F ":$HOME" "$work/status-explicit"
"$bk" --cd="$HOME" pending > "$work/pending-explicit"
grep -F pending.txt "$work/pending-explicit"
"$bk" pending "$HOME" > "$work/pending-positional"
cmp "$work/pending-explicit" "$work/pending-positional"
"$bk" -R pending > "$work/pending-root"
grep -F pending.txt "$work/pending-root"
"$bk" -P changes -1 > "$work/head-root"
cmp "$work/head-before" "$work/head-root"
cd "$HOME/normal-subdir"
"$bk" pending > "$work/pending-subdir"
grep -F pending.txt "$work/pending-subdir"
cd "$HOME"
"$bk" changes -1 > "$work/head-after"
"$bk" pending > "$work/pending-after"
cmp "$work/head-before" "$work/head-after"
cmp "$work/pending-before" "$work/pending-after"
# A co-located Git marker does not split a true BK project.
cd "$work"
"$bk" setup -Fcheckout=get dual
git init -q --template= "$work/dual"
cd "$work/dual"
mkdir subdir
cd subdir
"$bk" changes -1 > "$work/dual-head"
test -s "$work/dual-head"
# Physical component scope remains valid even when defaulting to product.
cd "$work"
"$bk" setup -P -Fcheckout=get product
cd product
"$bk" setup -Cf component
git init -q --template= "$work/product/component"
cd component
mkdir subdir
cd subdir
test "$("$bk" root -S)" = "$work/product/component"
test "$("$bk" root)" = "$work/product"
"$bk" changes -1 > "$work/nested-head"
test -s "$work/nested-head"
echo BK_CLI_CHECKOUT_SCOPE_OK
