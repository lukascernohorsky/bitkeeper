#!/bin/sh
# Build the optional, GUI-only X11 cursor bridge. No system installation.
# Usage: build-nativecursor.sh auto|yes|no TCLSH SOURCE-C OUTPUT-DIRECTORY
set -eu
[ "$#" = 4 ] || exit 2
mode=$1 tclsh=$2 source=$3 out=$4
case "$mode" in auto|yes|no) ;; *) echo 'NATIVE_CURSOR must be auto, yes or no' >&2; exit 2;; esac
# The destination belongs to the generated GUI build tree, not an installed
# or caller-supplied runtime. Never retain a module from an earlier SDK.
module=$out/nativecursor.so
rm -f -- "$module"
unavailable()
{
    echo "Optional native cursor: $*" >&2
    [ "$mode" != yes ] || exit 1
    exit 0
}
[ "$mode" != no ] || exit 0
case ${BK_CURSOR_PLATFORM:-$(uname -s)} in Linux|FreeBSD|NetBSD|OpenBSD|DragonFly) ;; *) unavailable 'unsupported platform';; esac
[ "${BK_CURSOR_CROSS:-no}" != yes ] || unavailable 'cross compilation not qualified'
[ "${BK_CURSOR_TCL_ORIGIN:-system}" = system ] || unavailable 'private Tcl/Tk SDK not selected'
[ -n "$tclsh" ] && command -v "$tclsh" >/dev/null 2>&1 || unavailable 'Tcl unavailable'
series=$("$tclsh" 2>/dev/null <<'TCL'
puts [join [lrange [split [info patchlevel] .] 0 1] .]
exit
TCL
) || unavailable 'cannot identify Tcl series'
case "$series" in 8.6|9.[0-9]|9.[0-9][0-9]) ;; *) unavailable 'unsupported Tcl series';; esac
major=${series%.*} minor=${series#*.}
pc=${PKG_CONFIG:-pkg-config}
command -v "$pc" >/dev/null 2>&1 || unavailable 'pkg-config unavailable'
choose_pc()
{
    for name in "$1$series" "$1$major$minor" "$1$major" "$1"; do
        value=$("$pc" --modversion "$name" 2>/dev/null) || continue
        case "$value" in "$series"|"$series".*) printf '%s\n' "$name"; return 0;; esac
    done
    return 1
}
tcl_pc=$(choose_pc tcl) || unavailable "matching Tcl $series headers unavailable"
tk_pc=$(choose_pc tk) || unavailable "matching Tk $series headers unavailable"
"$pc" --exists "$tcl_pc" "$tk_pc" x11 || unavailable 'X11 or toolkit SDK unavailable'
cflags=$("$pc" --cflags "$tcl_pc" "$tk_pc" x11) || unavailable 'SDK flags unavailable'
libdirs=$("$pc" --libs-only-L "$tcl_pc" "$tk_pc" x11) || unavailable 'SDK library paths unavailable'
xlibs=$("$pc" --libs x11) || unavailable 'X11 libraries unavailable'
# Link toolkit stubs only, never a concrete Tcl/Tk shared library into a
# possibly differently versioned Wish interpreter. Prefer pkg-config flags;
# if a platform omits stub flags, use its exact installed stub archive.
stubs()
{
    package=$1 prefix=$2
    for flag in $("$pc" --libs-only-l "$package"); do
        case "$flag" in "-l${prefix}stub"*) printf '%s\n' "$flag"; return 0;; esac
    done
    libdir=$("$pc" --variable=libdir "$package") || return 1
    # pkg-config sysroot is honored for absolute archive paths when set.
    if [ -n "${PKG_CONFIG_SYSROOT_DIR:-}" ]; then
        case "$libdir" in "$PKG_CONFIG_SYSROOT_DIR"/*) ;; /*) libdir=$PKG_CONFIG_SYSROOT_DIR$libdir;; esac
    fi
    for suffix in "$series" "$major$minor" "$major" ''; do
        candidate="$libdir/lib${prefix}stub${suffix}.a"
        if [ -f "$candidate" ]; then printf '%s\n' "$candidate"; return 0; fi
    done
    return 1
}
tcl_stub=$(stubs "$tcl_pc" tcl) || unavailable 'Tcl stub archive unavailable'
tk_stub=$(stubs "$tk_pc" tk) || unavailable 'Tk stub archive unavailable'
mkdir -p "$out"
work=$(mktemp -d "$out/.nativecursor.XXXXXXXX")
trap 'rm -rf "$work"' EXIT
trap 'exit 1' HUP INT TERM
cat > "$work/abi.c" <<'C'
#include <tcl.h>
#include <tk.h>
#if TCL_MAJOR_VERSION != EXPECT_MAJOR || TK_MAJOR_VERSION != EXPECT_MAJOR || TCL_MINOR_VERSION != EXPECT_MINOR || TK_MINOR_VERSION != EXPECT_MINOR
#error mismatched selected Tcl/Tk SDK headers
#endif
C
# pkg-config output and explicitly supplied compiler/flags are compiler words,
# not shell code. Source/output paths remain individually quoted.
# shellcheck disable=SC2086
${CC:-cc} ${NATIVE_CURSOR_CPPFLAGS:-} $cflags -DEXPECT_MAJOR="$major" -DEXPECT_MINOR="$minor" \
    -fsyntax-only "$work/abi.c" >"$work/build.log" 2>&1 || { cat "$work/build.log" >&2; unavailable 'toolkit header ABI mismatch or incomplete headers'; }
dl=
[ "${BK_CURSOR_PLATFORM:-$(uname -s)}" != Linux ] || dl=-ldl
# shellcheck disable=SC2086
${CC:-cc} ${NATIVE_CURSOR_CPPFLAGS:-} ${NATIVE_CURSOR_CFLAGS:--O2} -std=c17 -fPIC -shared $cflags \
    -o "$work/nativecursor.so" "$source" ${NATIVE_CURSOR_LDFLAGS:-} $libdirs \
    "$tk_stub" "$tcl_stub" $xlibs $dl >"$work/build.log" 2>&1 || { cat "$work/build.log" >&2; unavailable 'optional module compilation failed'; }
test -s "$work/nativecursor.so" || unavailable 'module not produced'
mv -f -- "$work/nativecursor.so" "$module"
printf 'Optional native cursor: built for Tcl/Tk %s (%s, %s)\n' "$series" "$tcl_pc" "$tk_pc"
