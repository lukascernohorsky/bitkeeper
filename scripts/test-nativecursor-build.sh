#!/bin/sh
# Offline selector/packaging fixture. A mock compiler tests build policy;
# actual native compilers and Tk are separately required in GUI CI.
set -eu
cd "$(dirname "$0")/.."
root=$PWD
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
trap 'exit 1' HUP INT TERM
out="$work/gui lib/nativeui"
mkdir -p "$out"
script="$root/scripts/build-nativecursor.sh"
source="$root/src/gui/nativeui/nativecursor.c"
# Off, unsupported/cross/private mode and missing SDK never invoke compiler.
for mode in off unavailable cross private; do
    printf 'stale module\n' > "$out/nativecursor.so"
    case $mode in
        off) sh "$script" no nonexistent "$source" "$out";;
        unavailable) BK_CURSOR_PLATFORM=Darwin sh "$script" auto nonexistent "$source" "$out";;
        cross) BK_CURSOR_PLATFORM=Linux BK_CURSOR_CROSS=yes sh "$script" auto nonexistent "$source" "$out";;
        private) BK_CURSOR_PLATFORM=Linux BK_CURSOR_TCL_ORIGIN=bundled sh "$script" auto nonexistent "$source" "$out";;
    esac
    test ! -e "$out/nativecursor.so"
done
if BK_CURSOR_PLATFORM=Linux PKG_CONFIG="$work/no-pc" sh "$script" yes "$work/no-tcl" "$source" "$out"; then exit 1; fi
cat > "$work/tclsh" <<'MOCK'
#!/bin/sh
cat >/dev/null
printf '%s\n' '8.6'
MOCK
cat > "$work/pkgconfig" <<'MOCK'
#!/bin/sh
case "$1" in
 --modversion) case "$2" in tcl8.6|tk8.6) echo "${PC_SERIES:-8.6}.16";; tcl|tk) echo 9.1.0;; *) exit 1;; esac;;
 --exists) test "$*" = '--exists tcl8.6 tk8.6 x11';;
 --cflags) test "$*" = '--cflags tcl8.6 tk8.6 x11'; echo '-I/fixture/include';;
 --libs-only-L) echo '-L/fixture/lib';;
 --libs) test "$2" = x11; echo '-lX11';;
 --libs-only-l) case "$2" in tcl8.6) echo '-ltcl8.6 -ltclstub8.6';; tk8.6) echo '-ltk8.6 -ltkstub8.6 -ltcl8.6';; *) exit 1;; esac;;
 *) exit 1;;
esac
MOCK
cat > "$work/compiler" <<'MOCK'
#!/bin/sh
printf '%s\n' "$*" >> "$COMPILE_LOG"
[ "${FAIL_COMPILER:-0}" = 0 ] || exit 1
out=
while [ "$#" -gt 0 ]; do
 case "$1" in -o) shift;out=$1;; esac
 shift
done
if [ -n "$out" ]; then
    printf 'inert fixture module\n' > "$out"
    [ "${FAIL_LINK:-0}" = 0 ] || exit 1
fi
MOCK
chmod +x "$work/tclsh" "$work/pkgconfig" "$work/compiler"
export CC="$work/compiler" PKG_CONFIG="$work/pkgconfig" COMPILE_LOG="$work/compile.log" BK_CURSOR_PLATFORM=Linux BK_CURSOR_TCL_ORIGIN=system BK_CURSOR_CROSS=no
sh "$script" yes "$work/tclsh" "$source" "$out"
test -s "$out/nativecursor.so"
grep -Fq -- '-DEXPECT_MAJOR=8 -DEXPECT_MINOR=6' "$COMPILE_LOG"
grep -Fq -- '-ltkstub8.6 -ltclstub8.6 -lX11 -ldl' "$COMPILE_LOG"
if grep -E -- '(^| )-l(tcl|tk)8\.6( |$)' "$COMPILE_LOG"; then exit 1; fi
# No accidental use of the unversioned Tcl/Tk 9.1 SDK on a Tcl 8.6 build.
: > "$COMPILE_LOG"
PC_SERIES=9.1 sh "$script" auto "$work/tclsh" "$source" "$out"
test ! -e "$out/nativecursor.so" && test ! -s "$COMPILE_LOG"
if PC_SERIES=9.1 sh "$script" yes "$work/tclsh" "$source" "$out"; then exit 1; fi
# Compile errors are optional in auto, strict in qualification. Never leave
# a stale/partial output that might be loaded by Wish.
FAIL_COMPILER=1 sh "$script" auto "$work/tclsh" "$source" "$out"
test ! -e "$out/nativecursor.so"
if FAIL_COMPILER=1 sh "$script" yes "$work/tclsh" "$source" "$out"; then exit 1; fi
test ! -e "$out/nativecursor.so"
FAIL_LINK=1 sh "$script" auto "$work/tclsh" "$source" "$out"
test ! -e "$out/nativecursor.so"
if FAIL_LINK=1 sh "$script" yes "$work/tclsh" "$source" "$out"; then exit 1; fi
test ! -e "$out/nativecursor.so"
test -z "$(find "$out" -mindepth 1 -maxdepth 1 -print)"
echo 'PASS: optional native cursor SDK selection, stub-only linking and stale/failed output fallback'
