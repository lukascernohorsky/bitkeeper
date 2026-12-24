#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Reciprocal ordinary local clone, commit, push and pull; no network targets.
set -eu
[ "$#" -eq 2 ] || {
    echo "usage: $0 PATH_TO_DEFAULT_BK PATH_TO_LIBCRYPTO_BK" >&2
    exit 2
}
resolve()
{
    dir=$(CDPATH= cd -- "$(dirname "$1")" && pwd -P)
    test "$(basename "$1")" = bk && test -x "$dir/bk"
    printf '%s/bk\n' "$dir"
}
reference=$(resolve "$1")
candidate=$(resolve "$2")
test "$reference" != "$candidate"
work=$(mktemp -d)
mkdir "$work/home" "$work/dotbk" "$work/tmp"
export HOME="$work/home" BK_DOTBK="$work/dotbk" BK_TMP="$work/tmp" TMPDIR="$work/tmp"
export BK_NONET=YES BK_USER=roundtrip-test BK_HOST=roundtrip.example.test
unset BK_BIN BK_CONFIG BK_REGRESSION
run()
{
    exe=$1
    shift
    PATH="$(dirname "$exe"):$PATH" "$exe" "$@"
}
cleanup()
{
    for db in "$BK_DOTBK"/bk-keys-db/*; do
        [ -d "$db" ] || continue
        run "$reference" uniq_server -q --dir="$db" --quit >/dev/null 2>&1 || :
    done
    rm -rf "$work"
}
trap cleanup EXIT
trap 'exit 1' HUP INT TERM
cd "$work"
cat >config <<'CONFIG'
description: Local reciprocal provider fixture
email: nobody@example.test
eoln: unix
keyword: sccs
lockwait: 0
partial_check: off
CONFIG
printf 'initial ordinary content\n' > initial.expected
printf 'ordinary content from clone\n' > pushed.expected
printf 'ordinary content from parent\n' > pulled.expected
for direction in default-first libcrypto-first; do
    case "$direction" in
        default-first) parent=$reference; child=$candidate;;
        libcrypto-first) parent=$candidate; child=$reference;;
    esac
    mkdir "$direction"
    (
        cd "$direction"
        run "$parent" setup -f -c"$work/config" parent
        (
            cd parent
            cp "$work/initial.expected" initial
            run "$parent" new -q initial
            run "$parent" commit -q -y'initial ordinary content'
        )
        run "$child" clone -q parent child
        (
            cd child
            run "$child" cat initial > "$work/actual"
            cmp "$work/initial.expected" "$work/actual"
            cp "$work/pushed.expected" pushed
            run "$child" new -q pushed
            run "$child" commit -q -y'ordinary child commit'
            run "$child" push -q ../parent
        )
        (
            cd parent
            run "$parent" cat pushed > "$work/actual"
            cmp "$work/pushed.expected" "$work/actual"
            cp "$work/pulled.expected" pulled
            run "$parent" new -q pulled
            run "$parent" commit -q -y'ordinary parent commit'
        )
        (
            cd child
            run "$child" pull -q ../parent
            run "$child" cat pulled > "$work/actual"
            cmp "$work/pulled.expected" "$work/actual"
            for file in initial pushed pulled; do
                run "$child" cat "$file" > "$work/actual"
                cmp "$work/$file.expected" "$work/actual"
            done
            run "$child" -r check -ac
            run "$child" prs -r+ -hnd:KEY: ChangeSet > "$work/child-tip"
        )
        (
            cd parent
            for file in initial pushed pulled; do
                run "$parent" cat "$file" > "$work/actual"
                cmp "$work/$file.expected" "$work/actual"
            done
            run "$parent" -r check -ac
            run "$parent" prs -r+ -hnd:KEY: ChangeSet > "$work/parent-tip"
        )
        test -n "$(cat "$work/child-tip")"
        cmp "$work/parent-tip" "$work/child-tip"
    )
    printf 'PASS: %s local clone, push, pull, file contents and final changeset key\n' "$direction"
done
