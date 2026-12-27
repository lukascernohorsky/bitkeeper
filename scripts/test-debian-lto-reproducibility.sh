#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Inert actual native dpkg-buildflags/GCC LTO reproducibility control.
set -eu
export LC_ALL=C
root=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
rules="$root/packaging/debian/rules"
for tool in dpkg-buildflags make cc readelf cmp; do command -v "$tool" >/dev/null; done
work=$(mktemp -d)
trap 'rm -rf "$work"' 0
trap 'exit 1' HUP INT TERM
mkdir "$work/first" "$work/second" "$work/nonlto"
for d in first second nonlto; do
    mkdir "$work/$d/src"
    cat > "$work/$d/src/main.c" <<'C'
#include <stdio.h>
extern int add(int);
int main(int argc, char **argv) {
    return printf("%s %d\n", argv[0], add(argc)) < 0;
}
C
    cat > "$work/$d/src/helper.c" <<'C'
int add(int i) { return i * 7; }
C
    cat > "$work/$d/configure" <<'SH'
#!/bin/sh
set -eu
test "$#" -eq 3
printf '%s\n' "$CFLAGS" > cflags
printf '%s\n' "$LDFLAGS" > ldflags
if test "$BK_LTO_FIXTURE" = disabled; then exit 0; fi
cd src
cc $CPPFLAGS $CFLAGS -c main.c -o main.o
cc $CPPFLAGS $CFLAGS -c helper.c -o helper.o
# Old link lto flags, omitting only the compile-time prefix maps.
set --
for arg in $LDFLAGS; do
    case "$arg" in -ffile-prefix-map=*|-fdebug-prefix-map=*|-fmacro-prefix-map=*) continue;; esac
    set -- "$@" "$arg"
done
cc "$@" main.o helper.o -o old
# Exact Make-exported native LDFLAGS.
cc $LDFLAGS main.o helper.o -o fixed
SH
    chmod +x "$work/$d/configure"
done
for d in first second; do
    (
        cd "$work/$d"
        BK_LTO_FIXTURE=enabled DEB_BUILD_MAINT_OPTIONS='optimize=+lto' \
            make --no-print-directory -f "$rules" override_dh_auto_configure
        grep -E -- '(^| )-flto(=| |$)' cflags
        grep -E -- '(^| )-flto(=| |$)' ldflags
        grep -F -- "-ffile-prefix-map=$PWD=." cflags
        grep -F -- "-ffile-prefix-map=$PWD=." ldflags
        readelf --debug-dump=info src/old > old.dwarf
        readelf --debug-dump=info src/fixed > fixed.dwarf
        grep -F "$PWD/src" old.dwarf
        if grep -F "$PWD/src" fixed.dwarf; then
            echo 'Private link path retained' >&2; exit 1
        fi
        grep -F 'DW_AT_comp_dir' fixed.dwarf > compdirs
        grep -F './src' compdirs
        readelf -n src/old > old.note
        readelf -n src/fixed > fixed.note
    )
done
# Different actual build IDs in baseline; mapped ELF and notes identical.
if cmp -s "$work/first/src/old" "$work/second/src/old"; then
    echo 'Old LTO fixture unexpectedly reproducible' >&2; exit 1
fi
if cmp -s "$work/first/old.note" "$work/second/old.note"; then
    echo 'Old LTO fixture unexpectedly identical ELF notes' >&2; exit 1
fi
cmp "$work/first/src/fixed" "$work/second/src/fixed"
cmp "$work/first/fixed.note" "$work/second/fixed.note"
echo 'PASS: actual independent LTO ELF/DWARF Build IDs reproduce with link-time maps; old private path variant differs'
# Native policy with LTO disabled is unchanged byte-for-byte, not merely
# asserted from a hard-coded distribution flags list.
(
    cd "$work/nonlto"
    BK_LTO_FIXTURE=disabled DEB_BUILD_MAINT_OPTIONS='optimize=-lto' \
        make --no-print-directory -f "$rules" override_dh_auto_configure
    DEB_BUILD_MAINT_OPTIONS='optimize=-lto reproducible=+fixfilepath hardening=+bindnow' \
        dpkg-buildflags --get LDFLAGS > expected
    cmp expected ldflags
)
echo 'PASS: actual native non-LTO linker policy unchanged'
