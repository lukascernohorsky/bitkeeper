#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
check() { sh scripts/check-freebsd-test-release.sh "$@" >/dev/null 2>&1; }
for good in 15.2-RELEASE 15.2-RELEASE-p7 15.3-RELEASE 16.0-RELEASE 16.1-RELEASE-p2; do
    check "$good" "$good"
done
for bad in 14.5-RELEASE 15.0-RELEASE 15.1-RELEASE-p99 15.2-STABLE 15.2-CURRENT 15.2-RC1 15.2-BETA1 15.2 15.02-RELEASE ''; do
    if check "$bad" 15.2-RELEASE || check 15.2-RELEASE "$bad"; then
        echo "Unexpected acceptance: $bad" >&2; exit 1
    fi
done
echo 'PASS: FreeBSD RELEASE baseline accepts patches/later releases and rejects old or prerelease kernel/userland'

# The version-string cases above model the policy only. The following
# fixtures exercise the actual host-discovery command path, without
# pretending to be native FreeBSD qualification or running BitKeeper.
root=$PWD
work=$(mktemp -d)
trap 'rm -rf "$work"' 0
trap 'exit 1' HUP INT TERM
mkdir "$work/tools" "$work/source" "$work/object"
cat > "$work/tools/uname" <<'STUB'
#!/bin/sh
[ "$#" -eq 1 ] && [ "$1" = -s ] || exit 99
printf '%s\n' "$MODEL_OS"
exit "$MODEL_UNAME_STATUS"
STUB
cat > "$work/tools/freebsd-version" <<'STUB'
#!/bin/sh
[ "$#" -eq 1 ] || exit 99
printf '%s\n' "$1" >> "$MODEL_LOG"
case "$1" in
    -r) printf '%s\n' "$MODEL_KERNEL"; exit "$MODEL_KERNEL_STATUS";;
    -u) printf '%s\n' "$MODEL_USERLAND"; exit "$MODEL_USERLAND_STATUS";;
    *) exit 99;;
esac
STUB
chmod +x "$work/tools/"*
PATH="$work/tools:$PATH"
MODEL_LOG="$work/version-calls"
MODEL_OS=FreeBSD MODEL_UNAME_STATUS=0
MODEL_KERNEL=15.2-RELEASE MODEL_KERNEL_STATUS=0
MODEL_USERLAND=15.2-RELEASE-p5 MODEL_USERLAND_STATUS=0
export PATH MODEL_LOG MODEL_OS MODEL_UNAME_STATUS MODEL_KERNEL MODEL_KERNEL_STATUS MODEL_USERLAND MODEL_USERLAND_STATUS
gate="$root/scripts/check-freebsd-test-release.sh"
check_model()
{
    expected=$1; shift
    : > "$MODEL_LOG"
    result=0
    sh "$gate" "$@" > "$work/out" 2> "$work/err" || result=$?
    [ "$result" -eq "$expected" ] || {
        printf 'Unexpected modeled host status %s (wanted %s)\n' "$result" "$expected" >&2
        cat "$work/out" "$work/err" >&2; exit 1
    }
}
check_model 0 --native-host
printf '%s\n' -r -u > "$work/both"
cmp "$work/both" "$MODEL_LOG"
check_model 0 --if-freebsd
cmp "$work/both" "$MODEL_LOG"
MODEL_OS=Linux
check_model 0 --if-freebsd
test ! -s "$MODEL_LOG"
check_model 2 --native-host
test ! -s "$MODEL_LOG"
MODEL_OS=FreeBSD MODEL_UNAME_STATUS=7
check_model 2 --if-freebsd
test ! -s "$MODEL_LOG"
MODEL_OS='' MODEL_UNAME_STATUS=0
check_model 2 --if-freebsd
test ! -s "$MODEL_LOG"
MODEL_OS=FreeBSD MODEL_KERNEL_STATUS=9
check_model 2 --native-host
printf '%s\n' -r > "$work/kernel-only"
cmp "$work/kernel-only" "$MODEL_LOG"
MODEL_KERNEL_STATUS=0 MODEL_USERLAND_STATUS=8
check_model 2 --if-freebsd
cmp "$work/both" "$MODEL_LOG"
MODEL_USERLAND_STATUS=0 MODEL_KERNEL=15.1-RELEASE-p99
check_model 2 --native-host
MODEL_KERNEL=15.2-RELEASE MODEL_USERLAND=15.2-STABLE
check_model 2 --native-host
MODEL_USERLAND='15.2-RELEASE
unexpected additional output'
check_model 2 --native-host
MODEL_USERLAND=15.2-RELEASE-p5
check_model 2 --invalid-mode
echo 'PASS: actual host gate requires successful OS, kernel and userland commands, rejects wrong host and malformed versions (model only)'

# Check the actual Make recipes in inert miniature source and object
# trees. No real BK build, installation or test binary is run.
mkdir -p "$work/source/build" "$work/source/src/t" "$work/source/scripts" "$work/object/build" "$work/object/src"
cp "$root/Makefile" "$work/source/Makefile"
cp "$root/Makefile.out" "$work/object/Makefile"
cp "$root/scripts/check-freebsd-test-release.sh" "$work/source/scripts/"
cp "$root/scripts/test-build.sh" "$root/scripts/package-pkg.sh" "$work/source/scripts/"
printf '%s\n' 'BK_CROSS := no' > "$work/source/build/config.mk"
cat > "$work/source/src/Makefile" <<'STUB'
.PHONY: all
all:
	@echo unexpected-build > ../built
STUB
cat > "$work/source/src/t/doit" <<'STUB'
#!/bin/sh
printf '%s\n' unexpected-test > ../../tested
STUB
chmod +x "$work/source/src/t/doit"
printf 'BK_CROSS := no\nBK_OBJECT_SOURCE := %s\n' "$work/source" > "$work/object/build/config.mk"
: > "$work/object/src/conf.mk"
makecmd=$(command -v gmake || command -v make)
MODEL_KERNEL=15.1-RELEASE
for dir in "$work/source" "$work/object"; do
    if "$makecmd" -C "$dir" -j2 test-regression > "$work/out" 2>&1 ||
        ! grep -F 'FreeBSD 15.2-RELEASE or later RELEASE (kernel and userland) required' "$work/out" >/dev/null; then
        cat "$work/out" >&2; exit 1
    fi
    test ! -e "$work/source/built"
    test ! -e "$work/source/tested"
    test ! -e "$work/object/image"
    test ! -e "$work/object/doc"
done
for script in test-build.sh package-pkg.sh; do
    if sh "$work/source/scripts/$script" > "$work/out" 2>&1 ||
        ! grep -F 'FreeBSD 15.2-RELEASE or later RELEASE (kernel and userland) required' "$work/out" >/dev/null; then
        cat "$work/out" >&2; exit 1
    fi
    test ! -e "$work/source/build/packages"
done
# Cross targets must not build first, even on a qualifying modeled host.
MODEL_KERNEL=15.2-RELEASE
for dir in "$work/source" "$work/object"; do
    if "$makecmd" -C "$dir" -j2 test-regression BK_CROSS=yes > "$work/out" 2>&1 ||
        ! grep -F 'Run regression tests on the target system.' "$work/out" >/dev/null; then
        cat "$work/out" >&2; exit 1
    fi
    test ! -e "$work/source/built"
    test ! -e "$work/source/tested"
done
# On an accepted modeled host, the exact in-tree recipe still builds
# then calls the inert regression fixture. That is not BK execution.
"$makecmd" -C "$work/source" -j2 test-regression > "$work/out" 2>&1
test -s "$work/source/built"
test -s "$work/source/tested"
echo 'PASS: in-tree/object-tree regression, test-build and native package entry reject before work; accepted inert recipe runs in order'
