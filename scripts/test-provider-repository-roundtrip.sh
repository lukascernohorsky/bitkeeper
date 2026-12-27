#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Reciprocal ordinary local clone, commit, push and pull of text and BAM; no network targets.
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
export BK_NONET=YES BK_USER=roundtrip-test BK_HOST=roundtrip.example.test BK_NO_HARDLINK_CLONE=1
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
BAM: 1k
CONFIG
printf 'initial ordinary content\n' > initial.expected
printf 'ordinary content from clone\n' > pushed.expected
printf 'ordinary content from parent\n' > pulled.expected
# Three ordinary binary fixtures, each larger than the configured BAM cutoff.
for name in initial pushed pulled; do
    NAME="$name" "${TCLSH:-tclsh}" <<'TCL'
set f [open "$::env(NAME).bin.expected" wb]
puts -nonewline $f [string repeat "$::env(NAME)\x00artifact\n" 1024]
close $f
TCL
done
add_binary()
{
    exe=$1
    name=$2
    cp "$work/$name.bin.expected" "$name.bin"
    BK_CONFIG='BAM:1k!' run "$exe" new -q "$name.bin"
    run "$exe" prs -hr+ -nd:ENC: "$name.bin" | grep -Fx BAM
}
check_binary()
{
    exe=$1
    name=$2
    run "$exe" prs -hr+ -nd:ENC: "$name.bin" | grep -Fx BAM
    run "$exe" get -qkp -r+ "$name.bin" > "$work/actual.bin"
    cmp "$work/$name.bin.expected" "$work/actual.bin"
}
# Exercise multiple revisions of a single BAM file as well as additions.
# The same three fixtures become revisions 1.1, 1.2 and 1.3.
update_history()
{
    exe=$1
    fixture=$2
    run "$exe" edit -q history.bin
    cp "$work/$fixture.bin.expected" history.bin
    run "$exe" delta -q -y"ordinary $fixture edit" history.bin
}
check_history()
{
    exe=$1
    destination=$2
    for revision in 1.1 1.2 1.3; do
        case "$revision" in
            1.1) fixture=initial;;
            1.2) fixture=pushed;;
            1.3) fixture=pulled;;
        esac
        run "$exe" prs -hr"$revision" -nd:ENC: history.bin | grep -Fx BAM
        run "$exe" get -qkp -r"$revision" history.bin > "$work/actual.bin"
        cmp "$work/$fixture.bin.expected" "$work/actual.bin"
        run "$exe" prs -hr"$revision" -nd:BAMHASH: history.bin > "$work/$destination-history-$revision.hash"
        test -s "$work/$destination-history-$revision.hash"
    done
    run "$exe" get -qkp -r+ history.bin > "$work/actual.bin"
    cmp "$work/pulled.bin.expected" "$work/actual.bin"
}
# Compare immutable identifiers when reopening the very same on-disk
# repository with the other executable, not merely its clone.
identity_snapshot()
{
    exe=$1
    test -s BitKeeper/log/repo_id
    cat BitKeeper/log/repo_id
    run "$exe" prs -hnd':REV: :CHASH:' ChangeSet
    for file in ChangeSet initial pushed pulled initial.bin pushed.bin pulled.bin history.bin; do
        printf '%s: ' "$file"
        rootkey=$(run "$exe" prs -r+ -hnd:ROOTKEY: "$file")
        key=$(run "$exe" prs -r+ -hnd:KEY: "$file")
        md5key=$(run "$exe" prs -r+ -hnd:MD5KEY: "$file")
        compatkey=$(run "$exe" prs -r+ -hnd:MD5KEY_COMPAT: "$file")
        test -n "$rootkey"
        test -n "$key"
        test -n "$md5key"
        test -n "$compatkey"
        printf '%s\n%s\n%s\n%s\n' "$rootkey" "$key" "$md5key" "$compatkey"
    done
    for revision in 1.1 1.2 1.3; do
        printf 'history.bin %s: ' "$revision"
        key=$(run "$exe" prs -hr"$revision" -nd:KEY: history.bin)
        hash=$(run "$exe" prs -hr"$revision" -nd:BAMHASH: history.bin)
        md5key=$(run "$exe" prs -hr"$revision" -nd:MD5KEY: history.bin)
        compatkey=$(run "$exe" prs -hr"$revision" -nd:MD5KEY_COMPAT: history.bin)
        test -n "$key"
        test -n "$hash"
        test -n "$md5key"
        test -n "$compatkey"
        printf '%s\n%s\n%s\n%s\n' "$key" "$hash" "$md5key" "$compatkey"
    done
}
check_reopened_repo()
(
    writer=$1
    reader=$2
    reopen_name=$3
    identity_snapshot "$writer" > "$work/$reopen_name-writer.ids"
    # Exact same checkout, using the other digest provider.
    identity_snapshot "$reader" > "$work/$reopen_name-reader.ids"
    cmp "$work/$reopen_name-writer.ids" "$work/$reopen_name-reader.ids"
    check_history "$reader" "reopened-$reopen_name"
    run "$reader" -r check -ac
    identity_snapshot "$reader" > "$work/$reopen_name-checked.ids"
    cmp "$work/$reopen_name-writer.ids" "$work/$reopen_name-checked.ids"
)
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
            add_binary "$parent" initial
            cp "$work/initial.bin.expected" history.bin
            BK_CONFIG='BAM:1k!' run "$parent" new -q history.bin
            run "$parent" commit -q -y'initial ordinary content'
        )
        run "$child" clone -q parent child
        (
            cd child
            run "$child" cat initial > "$work/actual"
            cmp "$work/initial.expected" "$work/actual"
            check_binary "$child" initial
            cp "$work/pushed.expected" pushed
            run "$child" new -q pushed
            add_binary "$child" pushed
            update_history "$child" pushed
            run "$child" commit -q -y'ordinary child commit'
            run "$child" push -q ../parent
        )
        (
            cd parent
            run "$parent" cat pushed > "$work/actual"
            cmp "$work/pushed.expected" "$work/actual"
            check_binary "$parent" pushed
            cp "$work/pulled.expected" pulled
            run "$parent" new -q pulled
            add_binary "$parent" pulled
            update_history "$parent" pulled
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
                check_binary "$child" "$file"
                run "$child" prs -hr+ -nd:BAMHASH: "$file.bin" > "$work/child-$file.hash"
            done
            check_history "$child" child
            run "$child" -r check -ac
            run "$child" prs -r+ -hnd:KEY: ChangeSet > "$work/child-tip"
            check_reopened_repo "$child" "$parent" child
        )
        (
            cd parent
            for file in initial pushed pulled; do
                run "$parent" cat "$file" > "$work/actual"
                cmp "$work/$file.expected" "$work/actual"
                check_binary "$parent" "$file"
                run "$parent" prs -hr+ -nd:BAMHASH: "$file.bin" > "$work/parent-$file.hash"
                test -s "$work/parent-$file.hash"
                cmp "$work/parent-$file.hash" "$work/child-$file.hash"
            done
            check_history "$parent" parent
            for revision in 1.1 1.2 1.3; do
                cmp "$work/parent-history-$revision.hash" "$work/child-history-$revision.hash"
            done
            test "$(sort -u "$work"/parent-history-*.hash | wc -l | tr -d '[:space:]')" = 3
            run "$parent" -r check -ac
            run "$parent" prs -r+ -hnd:KEY: ChangeSet > "$work/parent-tip"
            check_reopened_repo "$parent" "$child" parent
        )
        test -n "$(cat "$work/child-tip")"
        cmp "$work/parent-tip" "$work/child-tip"
    )
    printf 'PASS: %s local clone, push, pull, text/BAM bytes, three BAM revisions, BAM IDs, and unchanged on-disk repository identities\n' "$direction"
done
