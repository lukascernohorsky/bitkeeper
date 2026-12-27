#!/bin/sh
# Local test of a disposable copy of a staged installation and repository.
set -eu
[ "$#" -eq 4 ] || { echo "usage: $0 STAGE usr|usr/local gui|cli|cli-only system|bundled" >&2; exit 2; }
stage=$(CDPATH= cd -- "$1" && pwd -P)
prefix=$2
mode=$3
provider=$4
case "$prefix" in
    usr) internal=lib/bitkeeper;;
    usr/local) internal=libexec/bitkeeper;;
    *) exit 2;;
esac
case "$mode" in gui|cli|cli-only) ;; *) exit 2;; esac
case "$provider" in system|bundled) ;; *) exit 2;; esac
test -x "$stage/$prefix/bin/bk"
test -d "$stage/$prefix/$internal"
test -f "$stage/$prefix/share/bitkeeper/bkhelp.txt"
root=$(CDPATH= cd -- "$(dirname "$0")" && pwd -P)
work=$(mktemp -d)
cleanup()
{
    cd /
    if [ -n "${bk:-}" ] && [ -x "$bk" ]; then
        for db in "$BK_DOTBK"/bk-keys-db/*; do
            test -d "$db" || continue
            "$bk" uniq_server -q --dir="$db" --quit >/dev/null 2>&1 || :
        done
    fi
    rm -rf "$work"
}
trap cleanup EXIT
trap 'exit 1' HUP INT TERM
mkdir "$work/first" "$work/home" "$work/tmp" "$work/dotbk" "$work/nested" "$work/third"
cp -R -P "$stage/." "$work/first/"
export HOME="$work/home" BK_DOTBK="$work/dotbk" BK_TMP="$work/tmp" TMPDIR="$work/tmp"
export BK_NONET=YES BK_USER=relocation-test BK_HOST=relocation.example.test
unset BK_BIN BK_DATA BK_CONFIG BK_REGRESSION
select_stage()
{
    current=$1
    bk="$current/$prefix/bin/bk"
    bin="$current/$prefix/$internal"
    data="$current/$prefix/share/bitkeeper"
    unset BK_SMOKE_EXPECT_TCL_LIBRARY BK_SMOKE_EXPECT_TK_LIBRARY BK_SMOKE_EXPECT_TCL_MIN
    if [ "$provider" = bundled ]; then
        BK_SMOKE_EXPECT_TCL_LIBRARY="$bin/runtime/lib/tcl9.1"
        BK_SMOKE_EXPECT_TCL_MIN=9.1
        export BK_SMOKE_EXPECT_TCL_LIBRARY BK_SMOKE_EXPECT_TCL_MIN
        if [ "$mode" = gui ]; then
            BK_SMOKE_EXPECT_TK_LIBRARY="$bin/runtime/lib/tk9.1"
            export BK_SMOKE_EXPECT_TK_LIBRARY
        fi
    fi
}
smoke()
{
    sh "$root/smoke-installed.sh" "$1" "$2" "$bin" "$data"
}
select_stage "$work/first"
cd "$work"
cli=cli
if [ "$mode" = cli-only ]; then cli=cli-only; fi
smoke "$bk" "$cli"
"$bk" setup -Fcheckout=get repository
cd repository
printf '%s\n' 'first ordinary revision' > tracked.txt
"$bk" new -q tracked.txt
"$bk" commit -q -y'first relocated fixture'
first_key=$("$bk" prs -hd:KEY: -r+ ChangeSet)
first_rev=$("$bk" prs -hd:REV: -r+ tracked.txt)
root_key=$("$bk" prs -r1.0 -hnd:ROOTKEY: ChangeSet)
test -n "$first_key" && test -n "$first_rev" && test -n "$root_key"
old_bin=$bin; old_data=$data
mv "$work/first" "$work/nested/second"
test ! -e "$work/first"
select_stage "$work/nested/second"
# Inherited paths from the previous location may not select old data.
BK_BIN="$old_bin" BK_DATA="$old_data" smoke "$bk" "$cli"
test "$("$bk" prs -hd:KEY: -r+ ChangeSet)" = "$first_key"
test "$("$bk" get -p -r"$first_rev" tracked.txt)" = 'first ordinary revision'
"$bk" edit tracked.txt
printf '%s\n' 'second ordinary revision' > tracked.txt
"$bk" delta -q -y'second relocated fixture' tracked.txt
"$bk" commit -q -y'second relocated fixture'
second_key=$("$bk" prs -hd:KEY: -r+ ChangeSet)
second_rev=$("$bk" prs -hd:REV: -r+ tracked.txt)
test -n "$second_key" && test "$second_key" != "$first_key"
test -n "$second_rev" && test "$second_rev" != "$first_rev"
mv "$work/nested/second" "$work/third/final"
test ! -e "$work/nested/second"
select_stage "$work/third/final"
(cd "$work"; smoke "$bin/bk" "$cli"; smoke "$bk" "$mode")
for exe in "$bin/bk" "$bk"; do
    test "$("$exe" prs -r1.0 -hnd:ROOTKEY: ChangeSet)" = "$root_key"
    test "$("$exe" prs -hd:KEY: -r+ ChangeSet)" = "$second_key"
    test "$("$exe" get -p -r"$first_rev" tracked.txt)" = 'first ordinary revision'
    test "$("$exe" get -p -r"$second_rev" tracked.txt)" = 'second ordinary revision'
    "$exe" check
done
echo 'PASS: two relocations, public and direct executables, both repository revisions and unchanged root key'
