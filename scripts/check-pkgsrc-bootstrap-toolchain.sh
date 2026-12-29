#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Offline native MINIX/pkgsrc bootstrap prerequisite, not a BitKeeper build.
set -eu
export LC_ALL=C
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
sh "$root/scripts/check-freebsd-test-release.sh" --if-freebsd
test "$#" -eq 0 || { echo "usage: $0 (use the actual trusted runtime PATH)" >&2; exit 2; }
work=$(mktemp -d)
trap 'rm -rf "$work"' 0
trap 'exit 1' HUP INT TERM
fail() { printf '%s\n' "pkgsrc bootstrap toolchain: $*" >&2; exit 1; }
path_for() {
    name=$1
    command_path=$(command -v "$name") || fail "missing executable $name in trusted PATH"
    case "$command_path" in /*) ;; *) fail "non-absolute executable for $name";; esac
    test -f "$command_path" && test -x "$command_path" || fail "not an executable file: $command_path"
    case "$command_path" in *"$(printf '\t')"*|*'
'*) fail "unsupported tab or newline in executable path for $name";; esac
    printf '%s\n' "$command_path"
}
record() {
    name=$1; executable=$2; version=$3
    test -n "$version" || fail "empty version for $name"
    case "$version" in *"$(printf '\t')"*|*'
'*) fail "unsupported tab or newline in version for $name";; esac
    printf '%s\t%s\t%s\n' "$name" "$executable" "$version" >> "$work/inventory"
}
first_version() {
    "$1" --version > "$work/version" 2> "$work/error" || fail "$2 --version failed ($1)"
    IFS= read -r version < "$work/version" || fail "empty or incomplete version for $2"
    printf '%s\n' "$version"
}
# Selection deliberately matches the package build command names. The adjacent
# dependency checker inventories gmake, tclsh and pkg-config; the native cc
# can come from the base system. No implicit fallbacks.
cc_cmd=$(path_for cc)
make_cmd=$(path_for gmake)
tcl_cmd=$(path_for tclsh)
pkg_cmd=$(path_for pkg-config)
record cc "$cc_cmd" "$(first_version "$cc_cmd" cc)"
make_version=$(first_version "$make_cmd" gmake)
case "$make_version" in 'GNU Make '*) ;; *) fail "GNU make required at gmake";; esac
record gmake "$make_cmd" "$make_version"
record pkg-config "$pkg_cmd" "$(first_version "$pkg_cmd" pkg-config)"

# Real compiler, headers and linker. Do not execute the generated image.
# A compiler accepting the flag but selecting C11 must fail at compile time.
cat > "$work/c17.c" <<'C'
#include <stdint.h>
#include <stdio.h>
#if !defined(__STDC_VERSION__) || __STDC_VERSION__ != 201710L
#error C17 mode required
#endif
_Static_assert(sizeof(uint64_t) == 8, "uint64_t required");
int main(void) {
    uint64_t value = UINT64_C(42);
    char text[32];
    return snprintf(text, sizeof(text), "%u", (unsigned)value) < 0;
}
C
"$cc_cmd" -std=c17 -Wall -Wextra -Wpedantic -Werror "$work/c17.c" -o "$work/c17" > "$work/cc.log" 2>&1 ||
    { cat "$work/cc.log" >&2; fail "strict C17 native compile/link failed"; }
test -f "$work/c17" && test -s "$work/c17" || fail "compiler did not produce link output"

# Use actual GNU make semantics in an inert local fixture, without
# recursing into the project or invoking compiler-generated code.
cat > "$work/GNUmakefile" <<'MAKE'
items := one two three
define make_rule
.PHONY: all
all:
	@printf '%s\n' '$(words $(items))' > make-result
endef
$(eval $(make_rule))
MAKE
(unset MAKEFLAGS GNUMAKEFLAGS MFLAGS MAKEFILES; cd "$work"; "$make_cmd" -s -f GNUmakefile all) > "$work/make.log" 2>&1 ||
    { cat "$work/make.log" >&2; fail "GNU make fixture failed"; }
test -f "$work/make-result" && test "$(cat "$work/make-result")" = 3 ||
    fail "GNU make fixture output mismatch"

# The same interpreter must support Tcl 8.6+ features used by the build.
# Give an actual script file so a mistaken shell or no-op cannot pass.
cat > "$work/check.tcl" <<'TCL'
if {[package vcompare [info patchlevel] 8.6] < 0} {error "Tcl 8.6 or newer required"}
set value 0
try {set value [dict get [dict create checked 3] checked]} finally {incr value}
if {$value != 4} {error "Tcl build capability mismatch"}
puts [info patchlevel]
puts TCL_BOOTSTRAP_PROBE_OK
TCL
"$tcl_cmd" "$work/check.tcl" > "$work/tcl.log" 2>&1 ||
    { cat "$work/tcl.log" >&2; fail "Tcl 8.6+ fixture failed"; }
{
    IFS= read -r tcl_version || fail "missing Tcl version"
    IFS= read -r marker || fail "missing Tcl fixture marker"
    test "$marker" = TCL_BOOTSTRAP_PROBE_OK || fail "Tcl fixture output mismatch"
    if IFS= read -r extra; then fail "unexpected Tcl fixture output"; fi
} < "$work/tcl.log"
case "$tcl_version" in ''|*[!0-9.]*) fail "invalid Tcl version";; esac
major=${tcl_version%%.*}
rest=${tcl_version#*.}
minor=${rest%%.*}
case "$major:$minor" in :*|*:) fail "invalid Tcl version";; esac
if ! { test "$major" -gt 8 || { test "$major" -eq 8 && test "$minor" -ge 6; }; }; then
    fail "Tcl 8.6 or newer required"
fi
record tclsh "$tcl_cmd" "$tcl_version"

# No system package database is changed. Restrict resolution to an
# ordinary private .pc file so this checks pkg-config behavior only;
# actual system library metadata must be inventoried separately.
mkdir "$work/pc"
cat > "$work/pc/bk-bootstrap-test.pc" <<'PC'
Name: bk-bootstrap-test
Description: Offline bootstrap fixture
Version: 1.2.3
Cflags: -DBK_BOOTSTRAP_FIXTURE=1
Libs: -lbk_bootstrap_fixture
PC
(
    export PKG_CONFIG_LIBDIR="$work/pc" PKG_CONFIG_PATH=
    unset PKG_CONFIG_SYSROOT_DIR
    "$pkg_cmd" --exists 'bk-bootstrap-test >= 1.2' || exit 1
    version=$("$pkg_cmd" --modversion bk-bootstrap-test) || exit 1
    test "$version" = 1.2.3 || exit 1
    # Implementations may emit trailing blanks. Compare exact flag
    # words without evaluating shell syntax or expanding path globs.
    set -f
    flags=$("$pkg_cmd" --cflags bk-bootstrap-test) || exit 1
    set -- $flags
    test "$#" -eq 1 && test "$1" = -DBK_BOOTSTRAP_FIXTURE=1 || exit 1
    flags=$("$pkg_cmd" --libs bk-bootstrap-test) || exit 1
    set -- $flags
    test "$#" -eq 1 && test "$1" = -lbk_bootstrap_fixture
) || fail "pkg-config fixture output mismatch"
printf '%s\n' "BOOTSTRAP_HOST=$(uname -srm)" 'tool	path	version'
cat "$work/inventory"
printf '%s\n' 'BK_PKGSRC_BOOTSTRAP_TOOLCHAIN_OK'
