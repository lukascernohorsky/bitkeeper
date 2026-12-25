#!/bin/sh
# Compare ordinary repository identifiers across two already built providers.
# Both executables must be supplied explicitly; no downloads or remote repos.
set -eu
[ "$#" -eq 2 ] || {
    echo "usage: $0 PATH_TO_REFERENCE_BK PATH_TO_CANDIDATE_BK" >&2
    exit 2
}
resolve_bk()
{
    dir=$(CDPATH= cd -- "$(dirname -- "$1")" && pwd -P) || return 1
    test "$(basename -- "$1")" = bk && test -x "$dir/bk" || return 1
    printf '%s/bk\n' "$dir"
}
reference=$(resolve_bk "$1") || { echo "Invalid reference bk" >&2; exit 2; }
candidate=$(resolve_bk "$2") || { echo "Invalid candidate bk" >&2; exit 2; }
test "$reference" != "$candidate" || { echo "Select two different builds" >&2; exit 2; }
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
trap 'exit 1' HUP INT TERM
mkdir "$work/home" "$work/dotbk" "$work/tmp"
export BK_DOTBK="$work/dotbk" BK_TMP="$work/tmp" TMPDIR="$work/tmp"
export HOME="$work/home" BK_NONET=YES BK_USER=rootid-test BK_HOST=rootid.example.test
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
cd "$work"
cat >config <<'CONFIG'
description: Local root identifier compatibility fixture
email: nobody@example.test
eoln: unix
keyword: sccs
lockwait: 0
partial_check: off
CONFIG
run "$reference" setup -P -f -cconfig product
(cd product; run "$reference" newroot -q -k0123456789abcdef)
cp -R product old-product
cp -R product new-product
run "$reference" setup -P -f -cconfig second-product
(cd second-product; run "$reference" newroot -q -k1111111111111111)
cp -R second-product old-second-product
cp -R second-product new-second-product
i=0
while read -r source expected second_expected; do
    i=$((i + 1))
    run "$reference" setup -f -cconfig "source$i"
    (
        cd "source$i"
        run "$reference" newroot -q -k"$source"
        printf 'ordinary fixture %s\n' "$i" >fixture
        run "$reference" new -q fixture
        run "$reference" commit -q -y'ordinary compatibility fixture'
    )
    printf 'ordinary fixture %s\n' "$i" >"$work/expected-file"
    cp -R "source$i" "old-source$i"
    cp -R "source$i" "new-source$i"
    for which in old new; do
        case "$which" in
            old) writer=$reference; reader=$candidate ;;
            new) writer=$candidate; reader=$reference ;;
        esac
        (
            cd "$which-product"
            run "$writer" attach -q "$work/$which-source$i" "component$i"
            actual=$(run "$reader" --cd="component$i" prs -r1.0 -hnd:RANDOM: ChangeSet)
            test "X${actual##*:}" = "X$expected"
            key=$(run "$reader" --cd="component$i" prs -r1.0 -hnd:ROOTKEY: ChangeSet)
            test -n "$key"
            rand=${key##*|}
            test "X${rand##*:}" = "X$expected"
            printf '%s\n' "$key" >"$work/$which-key"
            run "$reader" --cd="component$i" cat fixture >"$work/$which-file"
            cmp "$work/expected-file" "$work/$which-file"
            run "$reader" -e -r check -ac
            # Detach with the opposite implementation and confirm the
            # original synchronization key survived. Reattach to a different
            # ordinary product: the XOR must use that original source key.
            run "$reader" detach -q "component$i" "$work/$which-detached$i"
        )
        (
            cd "$which-detached$i"
            syncroot=$(run "$writer" prs -r1.0 -hnd:SYNCROOT: ChangeSet)
            rand=${syncroot##*|}
            test "X${rand##*:}" = "X$source"
            run "$writer" cat fixture >"$work/$which-detached-file"
            cmp "$work/expected-file" "$work/$which-detached-file"
        )
        (
            cd "$which-second-product"
            run "$reader" attach -q "$work/$which-detached$i" "component$i"
            actual=$(run "$writer" --cd="component$i" prs -r1.0 -hnd:RANDOM: ChangeSet)
            test "X${actual##*:}" = "X$second_expected"
            key=$(run "$writer" --cd="component$i" prs -r1.0 -hnd:ROOTKEY: ChangeSet)
            rand=${key##*|}
            test "X${rand##*:}" = "X$second_expected"
            printf '%s\n' "$key" >"$work/$which-second-key"
            run "$writer" --cd="component$i" cat fixture >"$work/$which-second-file"
            cmp "$work/expected-file" "$work/$which-second-file"
            run "$writer" -e -r check -ac
        )
    done
    cmp old-key new-key
    cmp old-file new-file
    cmp old-second-key new-second-key
    cmp old-second-file new-second-file
done <<'VECTORS'
fedcba9876543210 3w5e11264sgsf 3na6etgp2rjsx
0123456789abcdca 11 8v7m7lh20wyj
0123456789abcdeb 4 8v7m7lh20wze
0000000000000001 mf9g063v08e 9ccxo2jlx3io
VECTORS
test "$i" -eq 4
printf 'PASS: %s pairs of attach/detach/reattach cycles, exact cross-provider root keys and reciprocal reads\n' "$i"

# Real setup-generated identifiers (not fixed arithmetic vectors) and the
# documented historical BAM suffix format. No repository data is rewritten
# by hand; newroot's established -kB: form is exercised by t.newroot too.
for profile in generated marked bam; do
    run "$reference" setup -P -f -cconfig "$profile-product"
    run "$reference" setup -f -cconfig "$profile-source"
    (
        cd "$profile-source"
        printf 'ordinary %s root identifier\n' "$profile" >generated
        run "$reference" new -q generated
        run "$reference" commit -q -y'ordinary generated identifier'
    )
    if [ "$profile" = bam ]; then
        # A real binary history, not merely a BAM marker. Preserve both
        # revisions and hashes while the component changes repository root.
        for revision in 1 2; do
            REVISION="$revision" "${TCLSH:-tclsh}" <<'TCL'
set f [open "bam-expected-$::env(REVISION)" wb]
puts -nonewline $f [string repeat "ordinary artifact $::env(REVISION)\x00\n" 1024]
close $f
TCL
        done
        (
            cd "$profile-source"
            cp "$work/bam-expected-1" history.bin
            BK_CONFIG='BAM:1k!' run "$reference" new -q history.bin
            run "$reference" commit -q -y'first ordinary binary revision'
            run "$reference" edit -q history.bin
            cp "$work/bam-expected-2" history.bin
            run "$reference" delta -q -y'second ordinary binary revision' history.bin
            run "$reference" commit -q -y'second ordinary binary revision'
            for revision in 1 2; do
                run "$reference" prs -hr1."$revision" -nd:ENC: history.bin | grep -Fx BAM
                run "$reference" prs -hr1."$revision" -nd:BAMHASH: history.bin >"$work/bam-hash-$revision"
                test -s "$work/bam-hash-$revision"
            done
        )
    fi
    product_key=$(run "$reference" --cd="$profile-product" prs -r1.0 -hnd:ROOTKEY: ChangeSet)
    source_key=$(run "$reference" --cd="$profile-source" prs -r1.0 -hnd:SYNCROOT: ChangeSet)
    product_id=${product_key##*|}
    source_id=${source_key##*|}
    source_id=${source_id##*:}
    if [ "$profile" = marked ]; then
        run "$reference" --cd="$profile-product" newroot -q -kB:4000:
        run "$reference" --cd="$profile-source" newroot -q -kB:2323:
        actual=$(run "$reference" --cd="$profile-product" prs -r1.0 -hnd:ROOTKEY: ChangeSet)
        test "X${actual##*|}" = "XB:4000:$product_id"
        actual=$(run "$reference" --cd="$profile-source" prs -r1.0 -hnd:SYNCROOT: ChangeSet)
        test "X${actual##*|}" = "XB:2323:$source_id"
        source_key=$actual
    fi
    # Compute independently from only the ordinary identifiers read above.
    expected=$(PRODUCT_ID="$product_id" SOURCE_ID="$source_id" "${TCLSH:-tclsh}" <<'TCL'
foreach name {PRODUCT_ID SOURCE_ID} {
    if {![regexp {^[0-9a-f]{1,16}$} $::env($name)]} {
        error "unexpected setup root identifier format"
    }
}
set left 0x$::env(PRODUCT_ID)
set right 0x$::env(SOURCE_ID)
set v [expr {$left ^ $right}]
set result {}
while {$v > 0} {
    set result [string index 0123456789abcdefghijklmnopqrstuvwxyz [expr {$v % 36}]]$result
    set v [expr {$v / 36}]
}
puts [expr {$result eq {} ? "0" : $result}]
TCL
    )
    test -n "$expected"
    for which in old new; do
        cp -R "$profile-product" "$which-$profile-product"
        cp -R "$profile-source" "$which-$profile-source"
        case "$which" in
            old) writer=$reference; reader=$candidate ;;
            new) writer=$candidate; reader=$reference ;;
        esac
        (
            cd "$which-$profile-product"
            run "$writer" attach -q "$work/$which-$profile-source" component
            key=$(run "$reader" --cd=component prs -r1.0 -hnd:ROOTKEY: ChangeSet)
            rand=${key##*|}
            test "X${rand##*:}" = "X$expected"
            printf '%s\n' "$key" >"$work/$which-$profile-key"
            run "$reader" --cd=component cat generated >"$work/$which-$profile-content"
            if [ "$profile" = bam ]; then
                for revision in 1 2; do
                    run "$reader" --cd=component get -qkp -r1."$revision" history.bin >"$work/bam-read"
                    cmp "$work/bam-expected-$revision" "$work/bam-read"
                    run "$reader" --cd=component prs -hr1."$revision" -nd:BAMHASH: history.bin >"$work/bam-read"
                    cmp "$work/bam-hash-$revision" "$work/bam-read"
                done
            fi
            run "$reader" -e -r check -ac
            run "$reader" detach -q component "$work/$which-$profile-detached"
        )
        actual=$(run "$writer" --cd="$which-$profile-detached" prs -r1.0 -hnd:SYNCROOT: ChangeSet)
        # Detach must preserve the complete original synchronization key.
        test "X$actual" = "X$source_key"
        rand=${actual##*|}
        test "X${rand##*:}" = "X$source_id"
        if [ "$profile" = bam ]; then
            for revision in 1 2; do
                run "$writer" --cd="$which-$profile-detached" get -qkp -r1."$revision" history.bin >"$work/bam-read"
                cmp "$work/bam-expected-$revision" "$work/bam-read"
                run "$writer" --cd="$which-$profile-detached" prs -hr1."$revision" -nd:BAMHASH: history.bin >"$work/bam-read"
                cmp "$work/bam-hash-$revision" "$work/bam-read"
            done
        fi
        printf 'ordinary %s root identifier\n' "$profile" >"$work/generated-expected"
        cmp "$work/generated-expected" "$which-$profile-content"
    done
    cmp "old-$profile-key" "new-$profile-key"
done
printf '%s\n' 'PASS: ordinary setup-generated, BAM-marked and actual two-revision BAM root identifiers; independent arithmetic, attach/detach and reciprocal reads'
