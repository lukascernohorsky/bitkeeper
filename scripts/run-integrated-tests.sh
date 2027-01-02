#!/bin/sh
# Ordinary local functional regression and defensive runtime checks.
# Called only by the hosted namespace wrapper as its unprivileged user.
set -eu
test "$#" -eq 7
lane=$1 root=$2 work=$3 checkout=$4 tree=$5 run=$6 attempt=$7
test "$(id -u)" -ne 0
test "${BK_NONET:-}" = YES
case "$lane" in
    in-tree|object|gui|defensive-gui) shard=0; shards=1;;
    defensive-[0-3]) shard=${lane#defensive-}; shards=4;;
    memcheck-[0-3]) shard=${lane#memcheck-}; shards=4;;
    *) exit 2;;
esac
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
    capture memcheck-evidence-fixtures.log python3 scripts/test-memcheck-evidence.py
fi
build=$root
layout=in-tree
case "$lane" in
    object) build=$work/objects; layout=object;;
    defensive-*) build=$work/defensive; layout=object;;
    memcheck-*) build=$work/memcheck; layout=object;;
esac
output=$build/src/t/output
if [ "$lane" != gui ] && [ "$lane" != defensive-gui ]; then
    tclsh scripts/check-regression-evidence.tcl --begin src/t "$output" \
      "$results/receipt" "$run" "$attempt" "$checkout" "$tree" "$layout" \
      "$shard" "$shards" > "$results/selected-tests.txt"
fi
case "$lane" in
    defensive-*)
        capture crc32c-ubsan.log env CRC32C_UBSAN=1 sh scripts/test-crc32c-native.sh
        capture data-ubsan.log env DATA_UBSAN=1 sh scripts/test-data-native.sh
        capture fread-ubsan.log env FREAD_UBSAN=1 sh scripts/test-fread-native.sh
        capture shell-ownership.log sh scripts/test-shell-ownership-native.sh
        capture shell-ownership-ubsan.log env SHELL_OWNERSHIP_UBSAN=1 sh scripts/test-shell-ownership-native.sh
        capture cli-sort-wish-ownership.log sh scripts/test-cli-sort-wish-ownership-native.sh
        capture cli-sort-wish-ownership-ubsan.log env CLI_SORT_WISH_UBSAN=1 sh scripts/test-cli-sort-wish-ownership-native.sh
        capture heap-lines.log sh scripts/test-heap-lines-native.sh
        capture heap-lines-ubsan.log env HEAP_LINES_UBSAN=1 sh scripts/test-heap-lines-native.sh
        capture trigger-env-ownership.log sh scripts/test-trigger-env-ownership-native.sh
        capture trigger-env-ownership-sanitized.log env TRIGGER_ENV_SANITIZE=2 ASAN_OPTIONS=halt_on_error=1:abort_on_error=1:detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1 sh scripts/test-trigger-env-ownership-native.sh
        capture user-cache-ownership.log sh scripts/test-user-cache-ownership-native.sh
        capture user-cache-ownership-sanitized.log env USER_CACHE_SANITIZE=2 ASAN_OPTIONS=halt_on_error=1:abort_on_error=1:detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1 sh scripts/test-user-cache-ownership-native.sh
        capture git-progress-ownership.log sh scripts/test-git-progress-ownership-native.sh
        capture git-progress-ownership-sanitized.log env GIT_PROGRESS_SANITIZE=2 ASAN_OPTIONS=halt_on_error=1:abort_on_error=1:detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1 sh scripts/test-git-progress-ownership-native.sh
        capture diff-parent-ownership.log sh scripts/test-diff-parent-ownership-native.sh
        capture diff-parent-ownership-sanitized.log env DIFF_PARENT_SANITIZE=2 ASAN_OPTIONS=halt_on_error=1:abort_on_error=1:detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1 sh scripts/test-diff-parent-ownership-native.sh
        capture graph-compression-ownership.log sh scripts/test-graph-compression-ownership-native.sh
        capture graph-compression-ownership-sanitized.log env GRAPH_COMP_SANITIZE=2 ASAN_OPTIONS=halt_on_error=1:abort_on_error=1:detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1 sh scripts/test-graph-compression-ownership-native.sh
        capture consolidated-log-ownership.log sh scripts/test-consolidated-log-ownership-native.sh
        capture consolidated-log-ownership-sanitized.log env CONSOLIDATED_LOG_SANITIZE=2 ASAN_OPTIONS=halt_on_error=1:abort_on_error=1:detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1 sh scripts/test-consolidated-log-ownership-native.sh
        capture bam-pull-ownership.log sh scripts/test-bam-pull-ownership-native.sh
        capture bam-pull-ownership-sanitized.log env BAM_PULL_SANITIZE=2 ASAN_OPTIONS=halt_on_error=1:abort_on_error=1:detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1 sh scripts/test-bam-pull-ownership-native.sh
        capture clean-pfile-ownership.log sh scripts/test-clean-pfile-ownership-native.sh
        capture clean-pfile-ownership-sanitized.log env CLEAN_PFILE_SANITIZE=2 ASAN_OPTIONS=halt_on_error=1:abort_on_error=1:detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1 sh scripts/test-clean-pfile-ownership-native.sh
        capture merge-db-ownership.log sh scripts/test-merge-db-ownership-native.sh
        capture merge-db-ownership-sanitized.log env MERGE_DB_SANITIZE=2 ASAN_OPTIONS=halt_on_error=1:abort_on_error=1:detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1 sh scripts/test-merge-db-ownership-native.sh
        capture cli-owned-vectors.log sh scripts/test-cli-owned-vectors-native.sh
        capture cli-owned-vectors-sanitized.log env CLI_VECTORS_SANITIZE=2 ASAN_OPTIONS=halt_on_error=1:abort_on_error=1:detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1 sh scripts/test-cli-owned-vectors-native.sh
        capture query-owned-options.log sh scripts/test-query-owned-options-native.sh
        capture shellsplit-growth.log sh scripts/test-shellsplit-growth-native.sh
        capture get-output-ownership.log sh scripts/test-get-output-ownership-native.sh
        capture xfile-path.log sh scripts/test-xfile-path-native.sh
        capture resolve-ownership.log sh scripts/test-resolve-ownership-native.sh
        capture number-path.log sh scripts/test-number-path-native.sh
        capture cli-owned-values.log sh scripts/test-cli-owned-values-native.sh
        capture exit-maps-ownership.log sh scripts/test-exit-maps-ownership-native.sh
        capture commit-args-ownership.log sh scripts/test-commit-args-ownership-native.sh
        capture cli-local-cleanup.log sh scripts/test-cli-local-cleanup-native.sh
        capture cli-sccs-exit.log sh scripts/test-cli-sccs-exit-native.sh
        capture cli-exit-ownership.log sh scripts/test-cli-exit-ownership-native.sh
        capture cli-read-ownership.log sh scripts/test-cli-read-ownership-native.sh
        capture cli-preflight-ownership.log sh scripts/test-cli-preflight-ownership-native.sh
        capture cli-compat-ownership.log sh scripts/test-cli-compat-ownership-native.sh
        capture query-owned-options-sanitized.log env QUERY_OPTIONS_SANITIZE=2 ASAN_OPTIONS=halt_on_error=1:abort_on_error=1:detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1 sh scripts/test-query-owned-options-native.sh
        capture shellsplit-growth-sanitized.log env SHELLSPLIT_SANITIZE=2 ASAN_OPTIONS=halt_on_error=1:abort_on_error=1:detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1 sh scripts/test-shellsplit-growth-native.sh
        capture get-output-ownership-sanitized.log env GET_OUTPUT_SANITIZE=2 ASAN_OPTIONS=halt_on_error=1:abort_on_error=1:detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1 sh scripts/test-get-output-ownership-native.sh
        capture xfile-path-sanitized.log env XFILE_PATH_SANITIZE=2 ASAN_OPTIONS=halt_on_error=1:abort_on_error=1:detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1 sh scripts/test-xfile-path-native.sh
        capture resolve-ownership-sanitized.log env RESOLVE_OWNERSHIP_SANITIZE=2 ASAN_OPTIONS=halt_on_error=1:abort_on_error=1:detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1 sh scripts/test-resolve-ownership-native.sh
        capture resolve-exit-ownership.log sh scripts/test-resolve-exit-ownership-native.sh
        capture remote-exit-ownership.log sh scripts/test-remote-exit-ownership-native.sh
        capture master-exit-ownership.log sh scripts/test-master-exit-ownership-native.sh
        capture resolve-exit-ownership-sanitized.log env RESOLVE_EXIT_SANITIZE=2 ASAN_OPTIONS=halt_on_error=1:abort_on_error=1:detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1 sh scripts/test-resolve-exit-ownership-native.sh
        capture remote-exit-ownership-sanitized.log env REMOTE_EXIT_SANITIZE=2 ASAN_OPTIONS=halt_on_error=1:abort_on_error=1:detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1 sh scripts/test-remote-exit-ownership-native.sh
        capture master-exit-ownership-sanitized.log env MASTER_EXIT_SANITIZE=2 ASAN_OPTIONS=halt_on_error=1:abort_on_error=1:detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1 sh scripts/test-master-exit-ownership-native.sh
        capture number-path-sanitized.log env NUMBER_PATH_SANITIZE=2 ASAN_OPTIONS=halt_on_error=1:abort_on_error=1:detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1 sh scripts/test-number-path-native.sh
        capture cli-owned-values-sanitized.log env CLI_OWNED_SANITIZE=2 ASAN_OPTIONS=halt_on_error=1:abort_on_error=1:detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1 sh scripts/test-cli-owned-values-native.sh
        capture exit-maps-ownership-sanitized.log env EXIT_MAPS_SANITIZE=2 ASAN_OPTIONS=halt_on_error=1:abort_on_error=1:detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1 sh scripts/test-exit-maps-ownership-native.sh
        capture commit-args-ownership-sanitized.log env COMMIT_ARGS_SANITIZE=2 ASAN_OPTIONS=halt_on_error=1:abort_on_error=1:detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1 sh scripts/test-commit-args-ownership-native.sh
        capture cli-local-cleanup-sanitized.log env CLI_LOCAL_CLEANUP_SANITIZE=2 ASAN_OPTIONS=halt_on_error=1:abort_on_error=1:detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1 sh scripts/test-cli-local-cleanup-native.sh
        capture cli-sccs-exit-sanitized.log env CLI_SCCS_EXIT_SANITIZE=2 ASAN_OPTIONS=halt_on_error=1:abort_on_error=1:detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1 sh scripts/test-cli-sccs-exit-native.sh
        capture cli-exit-ownership-sanitized.log env CLI_EXIT_SANITIZE=2 ASAN_OPTIONS=halt_on_error=1:abort_on_error=1:detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1 sh scripts/test-cli-exit-ownership-native.sh
        capture cli-read-ownership-sanitized.log env CLI_READ_SANITIZE=2 ASAN_OPTIONS=halt_on_error=1:abort_on_error=1:detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1 sh scripts/test-cli-read-ownership-native.sh
        capture cli-preflight-ownership-sanitized.log env CLI_PREFLIGHT_SANITIZE=2 ASAN_OPTIONS=halt_on_error=1:abort_on_error=1:detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1 sh scripts/test-cli-preflight-ownership-native.sh
        capture cli-compat-ownership-sanitized.log env CLI_COMPAT_SANITIZE=2 ASAN_OPTIONS=halt_on_error=1:abort_on_error=1:detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1 sh scripts/test-cli-compat-ownership-native.sh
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
if [ "$lane" = gui ]; then
    capture build.log make -C "$build" -j2 NATIVE_CURSOR=yes
else
    capture build.log make -C "$build" -j2
fi
capture help-documentation.log tclsh "$root/scripts/check-documentation.tcl" --help-file "$build/src/bkhelp.txt"
# Source-tree runtime data is already available here. The object binary
# needs the image and data-path prepared by test-regression below.
if [ "$lane" = in-tree ]; then
    capture source-bootstrap.log timeout -k 5 90 sh "$root/scripts/test-source-bootstrap.sh" "$build/src/bk"
    capture cli-repo-scope.log timeout -k 5 90 sh "$root/scripts/test-cli-repo-scope.sh" "$build/src/bk"
fi
case "$lane" in
  defensive-*)
    readelf -W -d "$build/src/bk" > "$results/needed.log"
    grep -Eq 'NEEDED.*libasan\.so' "$results/needed.log"
    grep -Eq 'NEEDED.*libubsan\.so' "$results/needed.log"
    grep -Eq 'NEEDED.*libcrypto\.so' "$results/needed.log"
    if grep -Ei 'NEEDED.*(libssl\.so|libtomcrypt|libtommath)' "$results/needed.log"; then exit 1; fi
    capture hardening.log sh "$root/scripts/check-elf-hardening.sh" readelf "$build/src/bk"
    grep -Fxq 'OBSERVED: immediate binding' "$results/hardening.log"
    grep -Fxq 'OBSERVED: stack protector runtime reference' "$results/hardening.log"
    printf 'PASS: real ASan/UBSan imports, PIE/NX/full RELRO/canary and native libcrypto\n'
    ;;
esac
if [ "$lane" = gui ] || [ "$lane" = defensive-gui ]; then
    capture difftool-idle-model.log tclsh "$root/scripts/test-difftool-idle.tcl"
    capture gui-event-lifecycle-model.log tclsh "$root/scripts/test-gui-event-lifecycle.tcl"
    capture difftool-idle-tk.log timeout 30 xvfb-run -a tclsh "$root/scripts/test-difftool-idle.tcl" gui
    capture gui-event-lifecycle-tk.log timeout 30 xvfb-run -a tclsh "$root/scripts/test-gui-event-lifecycle.tcl" gui
    if [ "$lane" = gui ]; then
        capture manpage-rendering.log sh "$root/scripts/test-manpage-rendering.sh"
        capture appearance-gui.log timeout 30 xvfb-run -a tclsh "$root/scripts/test-bk-appearance-gui.tcl"
        readelf -Wd "$build/src/bk" > "$results/needed.log"
        module="$build/src/gui/lib/nativeui/nativecursor.so"
        test -s "$module"
        readelf -Wd "$module" > "$results/nativecursor-needed.log"
        if grep -Ei 'NEEDED.*lib(tcl|tk)' "$results/nativecursor-needed.log"; then exit 1; fi
        grep -Eq 'NEEDED.*libcrypto\.so' "$results/needed.log"
        if grep -Ei 'NEEDED.*(libssl\.so|libtomcrypt|libtommath)' "$results/needed.log"; then exit 1; fi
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
        capture source-citool-startup.log timeout -k 5 60 xvfb-run -a sh \
          "$root/scripts/test-source-citool-startup.sh" "$build/src/bk" --gui
        capture gui-repo-scope.log timeout -k 5 90 xvfb-run -a sh "$root/scripts/test-citool-scope.sh" "$build/src/bk" --gui
    fi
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
    if [ "$lane" = defensive-gui ]; then
        mkdir "$results/gui-sanitizer"
        ASAN_OPTIONS=halt_on_error=1:abort_on_error=1:detect_leaks=1:log_path=$results/gui-sanitizer/asan
        UBSAN_OPTIONS=halt_on_error=1:print_stacktrace=1:log_path=$results/gui-sanitizer/ubsan
        export ASAN_OPTIONS UBSAN_OPTIONS
    fi
    for testname do
        case "$testname" in *~|*.swp) continue;; esac
        log=$results/OUT.$testname
        rc=0
        timeout 300 xvfb-run -a ./doit -g -t "$work/gui-$testname" "$testname" > "$log" 2>&1 || rc=$?
        if ! sh "$root/scripts/check-gui-regression-log.sh" "$testname" "$rc" "$log" >> "$results/gui-evidence.tsv"; then failed=1; fi
    done
    cat "$results/gui-evidence.tsv"
    test "$(wc -l < "$results/gui-evidence.tsv")" -eq "$(( $(wc -l < "$results/gui-expected.txt") + 1 ))"
    if [ "$lane" = defensive-gui ]; then
        if test -n "$(find "$results/gui-sanitizer" -maxdepth 1 -type f -size +0c -print -quit)"; then
            echo 'Unresolved instrumented GUI process diagnostics' >&2
            failed=1
        fi
        scan=0
        grep -En 'runtime error:|ERROR: (AddressSanitizer|LeakSanitizer|UndefinedBehaviorSanitizer)|AddressSanitizer:DEADLYSIGNAL' \
            "$results"/OUT.g.* || scan=$?
        if [ "$scan" -ne 1 ]; then failed=1; fi
    fi
    git -C "$root" diff --exit-code "$checkout" -- src/t >/dev/null
    test "$failed" -eq 0
    exit
fi
# Leave time for the checker, evidence export and artifact upload even if
# a test stalls. Each independent lane retains its exact selection.
selected=$(tr '\n' ' ' < "$results/selected-tests.txt")
test -n "$selected"
printf 'CLI shard %s/%s: %s tests selected\n' "$shard" "$shards" "$(wc -l < "$results/selected-tests.txt")"
rc=0
limit=90m
case "$lane" in
    defensive-[0-3])
        mkdir "$results/sanitizer"
        BK_SANITIZER_LOG_DIR=$results/sanitizer; export BK_SANITIZER_LOG_DIR
        ;;
    memcheck-*)
        valgrind --version > "$results/memcheck-version.txt"
        readelf -W -d "$build/src/bk" > "$results/needed.log"
        if grep -Eq 'NEEDED.*lib(asan|ubsan)\.so' "$results/needed.log"; then
            echo 'Memcheck requires an independent uninstrumented build' >&2
            exit 1
        fi
        mkdir "$results/memcheck"
        BK_MEMCHECK_DIR=$results/memcheck; export BK_MEMCHECK_DIR
        limit=210m
        ;;
esac
# Report only counts, not arbitrary test output, while tests are running.
(
    while sleep 60; do
        count=0
        for f in "$output"/OUT.t.* "$output"/BAD.t.*; do
            if [ -f "$f" ] && [ ! -L "$f" ]; then count=$((count+1)); fi
        done
        printf 'CLI shard %s/%s: %s output files observed (may be unfinished)\n' "$shard" "$shards" "$count"
    done
) &
progress=$!
timeout --signal=TERM --kill-after=30s "$limit" make -C "$build" test-regression \
    REGRESSION_JOBS=2 "TESTS=$selected" > "$results/regression.log" 2>&1 || rc=$?
kill "$progress" 2>/dev/null || :
wait "$progress" 2>/dev/null || :
printf 'regression_exit\t%s\n' "$rc" > "$results/regression-status.tsv"
tail -30 "$results/regression.log"
# Always retain the reviewed per-script logs and receipt, including failures.
for f in "$output"/OUT.t.* "$output"/BAD.t.*; do
    if [ -f "$f" ] && [ ! -L "$f" ]; then cp "$f" "$results/"; fi
done
check=0
tclsh "$root/scripts/check-regression-evidence.tcl" --check "$root/src/t" "$output" \
    "$results/receipt" "$run" "$attempt" "$checkout" "$tree" "$layout" \
    "$shard" "$shards" \
    > "$results/regression-evidence.tsv" 2> "$results/regression-summary.log" || check=$?
printf 'checker_exit\t%s\n' "$check" >> "$results/regression-status.tsv"
cat "$results/regression-summary.log"
awk -F '\t' '$2=="FAIL" || $2=="MISSING" {print "CLI " $1 ": " $2}' "$results/regression-evidence.tsv"
memcheck=0
case "$lane" in
    memcheck-*)
        python3 "$root/scripts/check-memcheck-evidence.py" \
            "$results/selected-tests.txt" "$results/memcheck" \
            > "$results/memcheck-evidence.tsv" || memcheck=$?
        printf 'memcheck_exit\t%s\n' "$memcheck" >> "$results/regression-status.tsv"
        cat "$results/memcheck-evidence.tsv"
        ;;
esac
sanitizer=0
case "$lane" in
    defensive-[0-3])
        if test -n "$(find "$results/sanitizer" -maxdepth 1 -type f -size +0c -print -quit)"; then
            echo 'Retained process sanitizer findings (including late reports)' >&2
            sanitizer=1
        fi
        printf 'sanitizer_exit\t%s\n' "$sanitizer" >> "$results/regression-status.tsv"
        ;;
esac
# test-regression has now generated the complete object install image and
# set src/.bk-data-path. Exercise the original object executable, not an
# installed copy or a new source binary. Retain the regression evidence
# even if the scope test fails, and make its exit status part of the gate.
scope=0
if [ "$lane" = object ]; then
    capture cli-repo-scope.log timeout -k 5 90 sh "$root/scripts/test-cli-repo-scope.sh" "$build/src/bk" || scope=$?
    printf 'scope_exit\t%s\n' "$scope" >> "$results/regression-status.tsv"
fi
test "$rc" -eq 0 && test "$check" -eq 0 && test "$memcheck" -eq 0 && test "$sanitizer" -eq 0 && test "$scope" -eq 0
