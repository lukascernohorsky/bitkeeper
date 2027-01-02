#!/bin/sh
# Full ordinary CLI/GUI qualification of the narrowly repaired master
# candidate. Run only inside the independent loopback-only CI namespace.
set -eu
test "$#" -eq 7
lane=$1 root=$2 work=$3 checkout=$4 tree=$5 run=$6 attempt=$7
test "$(id -u)" -ne 0
test "${BK_NONET:-}" = YES
case "$lane" in in-tree|object|gui) ;; *) exit 2;; esac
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
if [ "$lane" = in-tree ]; then
    capture test-build.log env BK_REQUIRE_BASH_SYNTAX=yes make test-build
    capture documentation.log tclsh scripts/check-documentation.tcl
    capture evidence-checkout.log sh scripts/test-ci-checkout-evidence.sh
    capture evidence-cli.log tclsh scripts/test-regression-evidence.tcl
    capture evidence-gui.log sh scripts/test-gui-regression-log.sh
fi
build=$root
layout=in-tree
if [ "$lane" = object ]; then build=$work/objects; layout=object; fi
output=$build/src/t/output
if [ "$lane" != gui ]; then
    tclsh scripts/check-regression-evidence.tcl --begin src/t "$output" \
      "$results/receipt" "$run" "$attempt" "$checkout" "$tree" "$layout" 0 1 \
      > "$results/selected-tests.txt"
    git ls-files 'src/t/t.*' | sed 's|^src/t/||' | LC_ALL=C sort > "$results/expected-tests.txt"
    LC_ALL=C sort "$results/selected-tests.txt" > "$results/actual-tests.txt"
    cmp "$results/expected-tests.txt" "$results/actual-tests.txt"
fi
if [ "$layout" = object ]; then
    capture configure.log "$root/configure" --objectdir="$build" --with-deps=system
else
    capture configure.log ./configure --with-deps=system
fi
if [ "$lane" = gui ]; then
    capture build.log make -C "$build" -j2 NATIVE_CURSOR=yes
else
    capture build.log make -C "$build" -j2
fi
capture help-documentation.log tclsh "$root/scripts/check-documentation.tcl" --help-file "$build/src/bkhelp.txt"
# Verify the selected integrated system libcrypto provider as well as
# ordinary functional regression results.
readelf -W -d "$build/src/bk" > "$results/needed.log"
grep -Eq 'NEEDED.*libcrypto\.so' "$results/needed.log"
if grep -Ei 'NEEDED.*(libssl\.so|libtomcrypt|libtommath)' "$results/needed.log"; then exit 1; fi
if [ "$lane" = gui ]; then
    capture appearance-gui.log timeout 30 xvfb-run -a tclsh "$root/scripts/test-bk-appearance-gui.tcl"
    module="$build/src/gui/lib/nativeui/nativecursor.so"
    test -s "$module"
    readelf -Wd "$module" > "$results/nativecursor-needed.log"
    if grep -Ei 'NEEDED.*lib(tcl|tk)' "$results/nativecursor-needed.log"; then exit 1; fi
    if grep -Ei 'NEEDED.*lib(tcl|tk|X11|Xcursor)' "$results/needed.log"; then exit 1; fi
    capture nativecursor-install.log make -C "$build" install DESTDIR="$work/nativecursor-installed" NATIVE_CURSOR=yes
    installed_gui="$work/nativecursor-installed/usr/local/share/bitkeeper/gui/lib"
    installed_module="$work/nativecursor-installed/usr/local/libexec/bitkeeper/nativeui/nativecursor.so"
    test -L "$installed_gui/nativeui/nativecursor.so"
    cmp "$installed_module" "$installed_gui/nativeui/nativecursor.so"
    capture nativecursor-reference.log python3 "$root/scripts/test-nativecursor-image.py" --reference Adwaita 48
    capture nativecursor-gui.log timeout 60 xvfb-run -a -s '-screen 0 1920x1080x24' env \
        XCURSOR_THEME=Adwaita XCURSOR_SIZE=48 XCURSOR_PATH=/usr/share/icons BK_NATIVE_CURSOR_TEST_IMAGE=1 \
        BK_NATIVE_CURSOR_SECOND_THEME=breeze_cursors tclsh "$root/scripts/test-bk-nativecursor-gui.tcl" "$installed_gui"
    git -C "$root" ls-files 'src/t/g.*' | sed 's|^src/t/||' | LC_ALL=C sort > "$results/gui-expected.txt"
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
selected=$(tr '\n' ' ' < "$results/selected-tests.txt")
test -n "$selected"
printf 'CLI full %s: %s tests selected\n' "$lane" "$(wc -l < "$results/selected-tests.txt")"
rc=0
(
    while sleep 60; do
        count=0
        for f in "$output"/OUT.t.* "$output"/BAD.t.*; do
            if [ -f "$f" ] && [ ! -L "$f" ]; then count=$((count+1)); fi
        done
        printf 'CLI full %s: %s output files observed (may be unfinished)\n' "$lane" "$count"
    done
) &
progress=$!
timeout --signal=TERM --kill-after=30s 90m make -C "$build" test-regression \
    REGRESSION_JOBS=2 "TESTS=$selected" > "$results/regression.log" 2>&1 || rc=$?
kill "$progress" 2>/dev/null || :
wait "$progress" 2>/dev/null || :
printf 'regression_exit\t%s\n' "$rc" > "$results/regression-status.tsv"
tail -30 "$results/regression.log"
for f in "$output"/OUT.t.* "$output"/BAD.t.*; do
    if [ -f "$f" ] && [ ! -L "$f" ]; then cp "$f" "$results/"; fi
done
check=0
tclsh "$root/scripts/check-regression-evidence.tcl" --check "$root/src/t" "$output" \
    "$results/receipt" "$run" "$attempt" "$checkout" "$tree" "$layout" 0 1 \
    > "$results/regression-evidence.tsv" 2> "$results/regression-summary.log" || check=$?
printf 'checker_exit\t%s\n' "$check" >> "$results/regression-status.tsv"
cat "$results/regression-summary.log"
awk -F '\t' '$2=="FAIL" || $2=="MISSING" {print "CLI " $1 ": " $2}' "$results/regression-evidence.tsv"
test "$rc" -eq 0 && test "$check" -eq 0
