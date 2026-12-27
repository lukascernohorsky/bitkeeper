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
test "$#" -eq 3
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
printf '%s\n' 'install:' '	mkdir -p "$(DESTDIR)/usr/lib/bitkeeper"' '	cp "$(PROBE)" "$(DESTDIR)/usr/lib/bitkeeper/bk"' > Makefile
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
