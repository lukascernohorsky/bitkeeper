#!/bin/sh
# Ordinary local functional regression and defensive runtime checks.
# Called only by the hosted namespace wrapper as its unprivileged user.
set -eu
test "$#" -eq 7
lane=$1 root=$2 work=$3 checkout=$4 tree=$5 run=$6 attempt=$7
test "$(id -u)" -ne 0
test "${BK_NONET:-}" = YES
case "$lane" in in-tree|object|gui|defensive) ;; *) exit 2;; esac
cd "$root"
test "$(sh scripts/ci-checkout-evidence.sh "$root")" = "$checkout $tree"
results=$work/results
test -d "$results"
printf 'checkout\t%s\ntree\t%s\nrun\t%s\nattempt\t%s\nlane\t%s\n' \
    "$checkout" "$tree" "$run" "$attempt" "$lane" > "$results/identity.tsv"
cp /etc/os-release "$results/os-release"
capture()
{
    log=$1; shift
    rc=0
    "$@" > "$results/$log" 2>&1 || rc=$?
    tail -30 "$results/$log"
    return "$rc"
}
# Exact inventory/checker tests run once on the normal build.
if [ "$lane" = in-tree ]; then
    capture test-build.log env BK_REQUIRE_BASH_SYNTAX=yes make test-build
    capture documentation.log tclsh scripts/check-documentation.tcl
fi
build=$root
layout=in-tree
case "$lane" in
    object) build=$work/objects; layout=object;;
    defensive) build=$work/defensive; layout=object;;
esac
output=$build/src/t/output
if [ "$lane" != gui ]; then
    tclsh scripts/check-regression-evidence.tcl --begin src/t "$output" \
      "$results/receipt" "$run" "$attempt" "$checkout" "$tree" "$layout"
fi
case "$lane" in
    defensive)
        capture crc32c-ubsan.log env CRC32C_UBSAN=1 sh scripts/test-crc32c-native.sh
        capture data-ubsan.log env DATA_UBSAN=1 sh scripts/test-data-native.sh
        capture fread-ubsan.log env FREAD_UBSAN=1 sh scripts/test-fread-native.sh
        capture shell-ownership.log sh scripts/test-shell-ownership-native.sh
        capture shell-ownership-ubsan.log env SHELL_OWNERSHIP_UBSAN=1 sh scripts/test-shell-ownership-native.sh
        capture heap-lines.log sh scripts/test-heap-lines-native.sh
        capture heap-lines-ubsan.log env HEAP_LINES_UBSAN=1 sh scripts/test-heap-lines-native.sh
        # Actual compiler instrumentation, no disabled sanitizer categories.
        export CFLAGS='-O1 -g -fPIE -fstack-protector-strong -fsanitize=address,undefined -fno-sanitize-recover=all -fno-omit-frame-pointer'
        export LDFLAGS='-pie -Wl,-z,relro,-z,now -fsanitize=address,undefined'
        export ASAN_OPTIONS='halt_on_error=1:abort_on_error=1:detect_leaks=1'
        export UBSAN_OPTIONS='halt_on_error=1:print_stacktrace=1'
        ;;
esac
if [ "$layout" = object ]; then
    capture configure.log "$root/configure" --objectdir="$build" --with-deps=system
else
    capture configure.log ./configure --with-deps=system
fi
capture build.log make -C "$build" -j2
capture help-documentation.log tclsh "$root/scripts/check-documentation.tcl" --help-file "$build/src/bkhelp.txt"
if [ "$lane" = defensive ]; then
    readelf -W -d "$build/src/bk" > "$results/needed.log"
    grep -Eq 'NEEDED.*libasan\.so' "$results/needed.log"
    grep -Eq 'NEEDED.*libubsan\.so' "$results/needed.log"
    grep -Eq 'NEEDED.*libcrypto\.so' "$results/needed.log"
    if grep -Ei 'NEEDED.*(libssl\.so|libtomcrypt|libtommath)' "$results/needed.log"; then exit 1; fi
    capture hardening.log sh "$root/scripts/check-elf-hardening.sh" readelf "$build/src/bk"
    grep -Fxq 'OBSERVED: immediate binding' "$results/hardening.log"
    grep -Fxq 'OBSERVED: stack protector runtime reference' "$results/hardening.log"
    printf 'PASS: real ASan/UBSan imports, PIE/NX/full RELRO/canary and native libcrypto\n'
fi
if [ "$lane" = gui ]; then
    git -C "$root" ls-files "src/t/g.*" | sed "s|^src/t/||" | LC_ALL=C sort > "$results/gui-expected.txt"
    # Each selected real GUI script has an independent Xvfb and transcript.
    # A timeout, missing log or any failed script is not counted as passed.
    cd "$build/src/t"
    set -- g.*
    test "$#" -gt 0; test -f "$1"
    printf "%s\n" "$@" | grep -Ev "(~|[.]swp)$" | LC_ALL=C sort > "$results/gui-actual.txt"
    cmp "$results/gui-expected.txt" "$results/gui-actual.txt"
    printf 'test\tstatus\tassertions\tskips\tknown_failures\n' > "$results/gui-evidence.tsv"
    failed=0
    for testname do
        case "$testname" in *~|*.swp) continue;; esac
        log=$results/OUT.$testname
        rc=0
        timeout 300 xvfb-run -a ./doit -g -t "$work/gui-$testname" "$testname" > "$log" 2>&1 || rc=$?
        if ! sh "$root/scripts/check-gui-regression-log.sh" "$testname" "$rc" "$log" >> "$results/gui-evidence.tsv"; then failed=1; fi
    done
    cat "$results/gui-evidence.tsv"
    test "$(wc -l < "$results/gui-evidence.tsv")" -eq "$(( $(wc -l < "$results/gui-expected.txt") + 1 ))"
    git -C "$root" diff --exit-code "$checkout" -- src/t >/dev/null
    test "$failed" -eq 0
    exit
fi
rc=0
capture regression.log make -C "$build" test-regression REGRESSION_JOBS=2 || rc=$?
# Always retain the reviewed per-script logs and receipt, including failures.
for f in "$output"/OUT.t.* "$output"/BAD.t.*; do
    if [ -f "$f" ] && [ ! -L "$f" ]; then cp "$f" "$results/"; fi
done
check=0
tclsh "$root/scripts/check-regression-evidence.tcl" --check "$root/src/t" "$output" \
    "$results/receipt" "$run" "$attempt" "$checkout" "$tree" "$layout" \
    > "$results/regression-evidence.tsv" 2> "$results/regression-summary.log" || check=$?
cat "$results/regression-summary.log"
awk -F '\t' '$2=="FAIL" || $2=="MISSING" {print "CLI " $1 ": " $2}' "$results/regression-evidence.tsv"
test "$rc" -eq 0 && test "$check" -eq 0
