#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Execute only inert compiler/link fixtures through the real Debian rules.
# Requires native dpkg-dev, GNU make, GCC-compatible cc and readelf.
set -eu
export LC_ALL=C
root=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
rules="$root/packaging/debian/rules"
for tool in dpkg-buildflags make cc readelf; do command -v "$tool" >/dev/null; done
work=$(mktemp -d)
trap 'rm -rf "$work"' 0
trap 'exit 1' HUP INT TERM
cd "$work"
mkdir scripts
cp "$root/scripts/check-elf-hardening.sh" scripts/
cat > fixture.c <<'C'
#include <stdio.h>
#include <string.h>
int main(int argc, char **argv)
{
    volatile char buffer[128];
    if (argc > 1) {
        size_t n = strlen(argv[1]);
        if (n >= sizeof buffer) return 2;
        memcpy((char *)buffer, argv[1], n + 1);
        puts((const char *)buffer);
    }
    return 0;
}
C
cat > configure <<'SH'
#!/bin/sh
set -eu
test "$#" -eq 3 || { test "$#" -eq 5 && test "$4" = --disable-gui && test "$5" = --with-tcl=system; }
printf '%s\n' "$@" > configure-args
printf '%s\n' "$CFLAGS" > cflags
printf '%s\n' "$CPPFLAGS" > cppflags
printf '%s\n' "$LDFLAGS" > ldflags
cc $CPPFLAGS $CFLAGS -c fixture.c -o fixture.o
cc $LDFLAGS fixture.o -o fixed
SH
chmod +x configure
# Check the actual Make-exported native dpkg flags, including caller-specified
# maintenance additions, rather than a hand-written compiler flag model.
export DEB_CFLAGS_MAINT_APPEND='-DBK_NATIVE_FLAG_SENTINEL=1'
make -f "$rules" override_dh_auto_configure
grep -F -- '-DBK_NATIVE_FLAG_SENTINEL=1' cflags
grep -F -- '-Wl,-z,now' ldflags
grep -F -- '-Wl,-z,relro' ldflags
sh scripts/check-elf-hardening.sh readelf fixed > fixed.log
grep -Fx 'OBSERVED: immediate binding' fixed.log
grep -Fx 'OBSERVED: stack protector runtime reference' fixed.log
cat > Makefile <<'MAKE'
install:
	mkdir -p "$(DESTDIR)/usr/lib/bitkeeper"
	cp "$(PROBE)" "$(DESTDIR)/usr/lib/bitkeeper/bk"
	if [ "$(FIXTURE_GUI)" != no ]; then mkdir -p "$(DESTDIR)/usr/share/bitkeeper/gui/lib" "$(DESTDIR)/usr/share/bitkeeper/gui/images"; touch "$(DESTDIR)/usr/share/bitkeeper/gui/lib/citool" "$(DESTDIR)/usr/share/bitkeeper/gui/images/bklogo.gif"; ln -sfn ../../share/bitkeeper/gui "$(DESTDIR)/usr/lib/bitkeeper/gui"; fi
MAKE
make -f "$rules" override_dh_auto_install PROBE=fixed
# Use actual linker lazy binding and a separately compiled canary-free
# fixture as independent negative controls (Ubuntu may enable NOW by default).
cc $(cat cflags) $(cat cppflags) -c fixture.c -o lazy.o
cc $(cat ldflags) -Wl,-z,lazy lazy.o -o lazy
sh scripts/check-elf-hardening.sh readelf lazy > lazy.log
grep -Fx 'NOT VERIFIED: immediate binding (full RELRO)' lazy.log
if make -f "$rules" override_dh_auto_install PROBE=lazy > lazy-install.log 2>&1; then
    echo 'Staged lazy-binding ELF accepted' >&2; exit 1
fi
grep -Fx 'NOT VERIFIED: immediate binding (full RELRO)' lazy-install.log
cc $(cat cppflags) $(cat cflags) -fno-stack-protector -c fixture.c -o nocanary.o
cc $(cat ldflags) nocanary.o -o nocanary
sh scripts/check-elf-hardening.sh readelf nocanary > nocanary.log
grep -Fx 'NOT VERIFIED: stack protector runtime reference' nocanary.log
if make -f "$rules" override_dh_auto_install PROBE=nocanary > nocanary-install.log 2>&1; then
    echo 'Staged canary-free ELF accepted' >&2; exit 1
fi
grep -Fx 'NOT VERIFIED: stack protector runtime reference' nocanary-install.log
echo 'PASS: actual dpkg flag propagation, staged full RELRO and canary; two real ELF negative controls rejected'
# The exact default profile stays GUI; the CLI adds only the approved options.
test "$(wc -l < configure-args | tr -d ' ')" = 3
DEB_BUILD_PROFILES='nocheck nogui' make -f "$rules" override_dh_auto_configure
grep -Fx -- '--disable-gui' configure-args
grep -Fx -- '--with-tcl=system' configure-args
make -n -f "$rules" override_dh_gencontrol | grep -Fx 'dh_gencontrol -- -Vbitkeeper:TkDepends=tk'
DEB_BUILD_PROFILES='nocheck nogui' make -n -f "$rules" override_dh_gencontrol | grep -Fx 'dh_gencontrol -- -Vbitkeeper:TkDepends='
# Reject staged GUI paths even in a stale stage; run all tests on inert files.
if DEB_BUILD_PROFILES=nogui make -f "$rules" override_dh_auto_install PROBE=fixed FIXTURE_GUI=no > stale-gui.log 2>&1; then
    echo 'CLI incorrectly accepted GUI payload' >&2; exit 1
fi
rm -rf debian/bitkeeper
DEB_BUILD_PROFILES=nogui make -f "$rules" override_dh_auto_install PROBE=fixed FIXTURE_GUI=no
if make -f "$rules" override_dh_auto_install PROBE=fixed FIXTURE_GUI=no > missing-gui.log 2>&1; then
    echo 'GUI incorrectly accepted CLI payload' >&2; exit 1
fi
ln -s absent debian/bitkeeper/usr/lib/bitkeeper/gui
if DEB_BUILD_PROFILES=nogui make -f "$rules" override_dh_auto_install PROBE=fixed FIXTURE_GUI=no > dangling.log 2>&1; then
    echo 'CLI incorrectly accepted dangling GUI link' >&2; exit 1
fi
rm debian/bitkeeper/usr/lib/bitkeeper/gui
ln -s absent debian/bitkeeper/usr/lib/bitkeeper/runtime
if DEB_BUILD_PROFILES=nogui make -f "$rules" override_dh_auto_install PROBE=fixed FIXTURE_GUI=no > runtime.log 2>&1; then
    echo 'CLI incorrectly accepted private runtime' >&2; exit 1
fi
rm debian/bitkeeper/usr/lib/bitkeeper/runtime
DEB_BUILD_PROFILES=nogui make -f "$rules" override_dh_auto_install PROBE=fixed FIXTURE_GUI=no
rm -rf debian/bitkeeper
make -f "$rules" override_dh_auto_install PROBE=fixed
ln -s absent debian/bitkeeper/usr/lib/bitkeeper/runtime
if make -f "$rules" override_dh_auto_install PROBE=fixed > gui-runtime.log 2>&1; then
    echo 'GUI incorrectly accepted private runtime' >&2; exit 1
fi
echo 'PASS: actual Debian profile configure and staged GUI/CLI paths (including dangling links)'
# Real dpkg dependency metadata for both profiles, without building any package.
mkdir -p control-meta/debian/bitkeeper
cp "$root/packaging/debian/control" control-meta/debian/control
cat > control-meta/debian/changelog <<'CHANGELOG'
bitkeeper (7.3.3-1) UNRELEASED; urgency=medium

  * Inert metadata fixture.

 -- Test <test@example.invalid>  Mon, 28 Dec 2026 12:00:00 +0000
CHANGELOG
(
    cd control-meta
    for profile in gui cli; do
        if [ "$profile" = cli ]; then export DEB_BUILD_PROFILES=nogui; tk=; else unset DEB_BUILD_PROFILES; tk=tk; fi
        dpkg-gencontrol -pbitkeeper -Vshlibs:Depends= -Vmisc:Depends= "-Vbitkeeper:TkDepends=$tk" -O > "$profile.control"
        grep -Fx 'Package: bitkeeper' "$profile.control"
        grep -E '^Depends: .*tcl' "$profile.control"
        if [ "$profile" = gui ]; then
            grep -E '^Depends: .*[, ]tk([, ]|$)' "$profile.control"
        else
            if grep -E '^Depends: .*[, ]tk([, ]|$)' "$profile.control"; then exit 1; fi
        fi
    done
)
perl -MDpkg::Deps=deps_parse -e '
    my $build = <>; chomp $build; $build =~ s/^Build-Depends: //;
    for my $p ([], ["nogui"], ["nocheck"], ["nocheck", "nogui"]) {
        my $deps=deps_parse($build, build_dep=>1, reduce_profiles=>1, build_profiles=>$p);
        my $result="$deps"; my $want=!grep {$_ eq "nogui"} @$p;
        die "incorrect Tk dependency: $result\n" if (($result =~ /(?:^|,\s*)tk(?:,|$)/) ? 1:0) != $want;
        die "missing Tcl\n" unless $result =~ /(?:^|,\s*)tcl(?:,|$)/;
    }
' <<META
$(grep '^Build-Depends:' "$root/packaging/debian/control")
META
echo 'PASS: actual dpkg-gencontrol runtime dependencies and Dpkg::Deps profile reduction'
