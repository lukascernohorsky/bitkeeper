#!/bin/sh
#
# Copyright 1999-2006,2008-2016 BitMover, Inc
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#     http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.

# generate config settings for make

ms_env()
{
	gcc --version | grep -q cyg && {
		echo No Mingw GCC found, I quit. 1>&2
		exit 1
	}

	XLIBS="/mingw/lib/CRT_noglob.o -lws2_32 -lole32 -luuid -lpsapi"
	CC="gcc -pipe -DWINVER=0x0500 -D_WIN32_WINNT=0x0500"
	LD="gcc -Wl,--stack,33554432"
}

# Local settings are explicit; never clone or download components here.
test ! -f ./conf.mk.local || . ./conf.mk.local
if [ "$BK_CONFIGURE" != 1 ] && [ -f ../build/config.env ]; then
    set -a
    . ../build/config.env
    set +a
fi

test "X$CC" = X && CC=cc
test "X$LD" = X && LD=$CC
test "X$RANLIB" = X && RANLIB=ranlib

case "X${BK_TARGET_OS:-$(uname -s)}" in
	XAIX)	CCXTRA="-DHAVE_LOCALZONE -DNOPROC -mminimal-toc"
		;;
	XCYGWIN*|XMINGW*|XMSYS*)
		ms_env;
		;;
	XDarwin)
		CCXTRA="-Qunused-arguments -DHAVE_GMTOFF -DNOPROC -no-cpp-precomp"
		XLIBS="-lresolv"
		;;
	XFreeBSD|XDragonFly)
		CCXTRA="-DNOPROC -DHAVE_GMTOFF"
		;;
	XHP-UX)
		CCXTRA="-Dhpux -DNOPROC"
		;;
	XIRIX*)
		CCXTRA="-DHAVE_LOCALZONE -DNOPROC"
		RANLIB="touch"
		;;
	XLinux) 
		CCXTRA=-DHAVE_GMTOFF
		;;
	XNetBSD)
		CCXTRA="-DHAVE_GMTOFF -DNOPROC -DRLIMIT_DEFAULT_SUCKS"
		;;
	XOpenBSD)
		CCXTRA="-DHAVE_GMTOFF -DNOPROC"
		;;
	XSCO_SV)
		XLIBS="-lsocket"
		CCXTRA="-DHAVE_LOCALZONE -DNOPROC"
		RANLIB="touch"
		;;
	XSunOS)	XLIBS="-lnsl -lsocket -lresolv"
		CC="gcc"
		LD=$CC
		if [ `isainfo -b` = "64" ]
		then
			CC="${CC} -m64"
			LD="${LD} -m64"
		fi
		CCXTRA="-DHAVE_LOCALZONE -DNOPROC"
		test X`uname -p` = Xi386 && {
			CCXTRA="$CCXTRA -DLTC_NO_ASM"
		}
		;;
	*)
		CHECK=1
		;;
esac

probe=$(mktemp -d "${TMPDIR:-/tmp}/bk-conf.XXXXXX") || exit 1
trap 'rm -rf "$probe"' 0

if [ "$CHECK" ]; then
	# check to see if the system we're building on has tm_gmtoff,
	# or altzone/localzone
	#

	# then look for tm_gmtoff, and if that doesn't exist, altzone/localzone
	#
	echo "#include <time.h>" 	            > "$probe/test.c"
	echo "int main(void) { struct tm now = {0}; return now.tm_gmtoff != 0; }" >> "$probe/test.c"

	if $CC -o "$probe/test" "$probe/test.c" 1>/dev/null 2>/dev/null; then
		CCXTRA="$CCXTRA -DHAVE_GMTOFF"
	else
		echo "int main(void) { extern int localzone, altzone;" > "$probe/test.c"
		echo "         return localzone != altzone; }"          >> "$probe/test.c"
		if $CC -o "$probe/test" "$probe/test.c" 1>/dev/null 2>/dev/null; then
			CCXTRA="$CCXTRA -DHAVE_LOCALZONE"
		fi
	fi

	test -d /proc || CCXTRA="$CCXTRA -DNOPROC"
fi

test -z "$BK_STATIC" || {
	# XXX - GCC static syntax, will need to be updated for others.
	LD="$LD -static"
	CC="$CC -static -DPCRE2_STATIC"
	export BK_STATIC
}

PKG_CONFIG=${PKG_CONFIG:-pkg-config}
DEPS_MODE=${DEPS_MODE:-auto}
[ -z "$BK_SYSTEM_LIBS" ] || DEPS_MODE=system
source_root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd -P) || exit 1
BK_BUILD_ROOT=$(cd .. && pwd -P) || exit 1
BK_VENDOR_ARCHIVES=${BK_VENDOR_ARCHIVES:-$source_root/vendor/archives}
export BK_BUILD_ROOT BK_VENDOR_ARCHIVES
vendor_root="$BK_BUILD_ROOT/build/deps"
case "$DEPS_MODE" in auto|system|bundled) ;; *) echo "Invalid DEPS_MODE: $DEPS_MODE" >&2; exit 1;; esac

# Probe the API actually required by BitKeeper. Compile and link only:
# target executables must not be executed during configuration.
probe_api() {
    case "$1" in
        PCRE) cat > "$probe/test.c" <<'EOF'
#define PCRE2_CODE_UNIT_WIDTH 8
#include <pcre2.h>
int main(void) { uint32_t v; return pcre2_config(PCRE2_CONFIG_UNICODE, &v) < 0; }
EOF
        ;;
        TOMCRYPT) cat > "$probe/test.c" <<'EOF'
#include <tomcrypt.h>
int main(void) { return find_hash("sha1") < 0; }
EOF
        ;;
        TOMMATH) cat > "$probe/test.c" <<'EOF'
#include <tommath.h>
int main(void) {
    mp_int a;
    char buf[64];
    mp_err rc;
    if (mp_init(&a) != MP_OKAY) return 1;
    rc = mp_to_radix(&a, buf, sizeof(buf), 0, 36);
    mp_clear(&a);
    return rc != MP_OKAY;
}
EOF
        ;;
        LZ4) cat > "$probe/test.c" <<'EOF'
#include <lz4.h>
int main(void) { char buf[64]; return LZ4_compress_default("hello", buf, 5, sizeof(buf)) == 0; }
EOF
        ;;
        ZLIB) cat > "$probe/test.c" <<'EOF'
#include <zlib.h>
int main(void) { return zlibVersion() == 0; }
EOF
        ;;
        *) return 1;;
    esac
    # Compiler and flag variables intentionally undergo shell word splitting.
    $CC $CCXTRA $CPPFLAGS $CFLAGS $2 "$probe/test.c" $LDFLAGS $3 -o "$probe/test" > "$probe/log" 2>&1
}

set_libcfg() (
    name=$1
    pc=$2
    lib=$3
    component=$4
    # Indirection via a fixed, internal variable name.
    var=${name}_MODE
    eval "mode=\${$var-}"
    mode=${mode:-$DEPS_MODE}
    case "$mode" in auto|system|bundled) ;; *) echo "Invalid $var: $mode" >&2; exit 1;; esac
    var=${name}_CPPFLAGS
    eval "cf=\${$var-}"
    var=${name}_LDFLAGS
    eval "lf=\${$var-}"
    origin=
    if [ "$mode" != bundled ]; then
        if [ -n "$cf$lf" ]; then
            if probe_api "$name" "$cf" "$lf"; then origin=system
            else echo "Invalid explicit flags for $name" >&2; cat "$probe/log" >&2; exit 1
            fi
        elif "$PKG_CONFIG" --exists "$pc" 2>/dev/null; then
            cf=$("$PKG_CONFIG" --cflags "$pc") || exit 1
            lf=$("$PKG_CONFIG" --libs "$pc") || exit 1
            if probe_api "$name" "$cf" "$lf"; then origin=system; fi
        fi
        if [ -z "$origin" ]; then
            cf=; lf="-l$lib"
            if probe_api "$name" "$cf" "$lf"; then origin=system; fi
        fi
    fi
    if [ -z "$origin" ] && [ "$mode" != system ]; then
        version=$(awk -F '|' -v n="$component" '$1==n {print $2}' "$source_root/vendor/sources.lock")
        [ -n "$version" ] || exit 1
        vendor_prefix="$vendor_root/$component-$version"
        # Do not reuse native archives for a target architecture, or vice versa.
        CC="$CC" AR="${AR:-ar}" RANLIB="$RANLIB" sh "$source_root/scripts/dependency-key.sh" > "$probe/toolchain" || exit 1
        if { [ ! -f "$vendor_prefix/.complete" ] ||
             [ "$(cat "$vendor_prefix/.complete")" != "$version" ] ||
             ! cmp -s "$probe/toolchain" "$vendor_prefix/.toolchain"; } &&
             [ "$BK_BUILD_MISSING" = 1 ]; then
            # Explicit configure may build from verified local archives, never fetch.
            archive=$(awk -F '|' -v n="$component" '$1==n {print $3}' "$source_root/vendor/sources.lock")
            if [ -f "$BK_VENDOR_ARCHIVES/$archive" ]; then
                CC="$CC" AR="${AR:-ar}" RANLIB="$RANLIB" BK_CONFIGURE=1 \
                    sh "$source_root/scripts/build-deps.sh" "$component" >&2 || exit 1
            fi
        fi
        cf="-I$vendor_prefix/include"
        lf="$vendor_prefix/lib/lib$lib.a"
        if [ -f "$vendor_prefix/.complete" ] &&
            [ "$(cat "$vendor_prefix/.complete")" = "$version" ] &&
            cmp -s "$probe/toolchain" "$vendor_prefix/.toolchain" &&
            [ -f "$lf" ] && probe_api "$name" "$cf" "$lf"; then
            origin=bundled
        fi
    fi
    if [ -z "$origin" ]; then
        echo "No compatible $name library (mode=$mode, pkg-config=$pc)." >&2
        if [ "$mode" != system ]; then
            echo "Install the system development package or explicitly run make fetch-deps COMPONENTS=$component and make build-deps COMPONENTS=$component." >&2
        fi
        [ ! -f "$probe/log" ] || cat "$probe/log" >&2
        exit 1
    fi
    echo "$name: $origin" >&2
    # SYSTEM historically means 'do not compile the embedded source copy'.
    # Both system libraries and separately built private archives satisfy it.
    printf '%s\n' "${name}_SYSTEM=1" "export ${name}_SYSTEM" \
        "${name}_ORIGIN=$origin" "${name}_CPPFLAGS=$cf" "export ${name}_CPPFLAGS" \
        "${name}_LDFLAGS=$lf" "export ${name}_LDFLAGS" ""
)

# Qualify only the optional historical CLI content digest.
# Existing repository/protocol consumers and all other providers stay unchanged.
case "${LEGACY_DIGEST_MODE:-tomcrypt}" in
    tomcrypt)
        echo LEGACY_DIGEST_PROVIDER=tomcrypt
        ;;
    libcrypto)
        case "${BK_TARGET_OS:-$(uname -s)}" in
            Linux|FreeBSD) ;;
            *) echo "libcrypto CLI digest is currently a native Linux/FreeBSD experiment" >&2; exit 1;;
        esac
        if [ -n "${BK_DEP_HOST:-}" ]; then
            echo "libcrypto CLI digest cross-build is not qualified" >&2
            exit 1
        fi
        if ! "$PKG_CONFIG" --exists 'libcrypto >= 3.0' 'libcrypto < 4'; then
            echo "system OpenSSL 3.x libcrypto development package required" >&2
            exit 1
        fi
        cf=$("$PKG_CONFIG" --cflags libcrypto) || exit 1
        lf=$("$PKG_CONFIG" --libs libcrypto) || exit 1
        cat > "$probe/test.c" <<'EOF'
#include <openssl/opensslv.h>
#include "legacy_digest.h"
#if OPENSSL_VERSION_MAJOR != 3
#error OpenSSL 3.x headers required
#endif
int main(void) {
    char text[41];
    return bk_legacy_content_digest_bytes(BK_LEGACY_CONTENT_MD5, "a", 1, 1, text, sizeof(text));
}
EOF
        if ! $CC $CCXTRA $CPPFLAGS $CFLAGS $cf -I"$source_root/src" "$probe/test.c" \
            "$source_root/src/legacy_digest.c" "$source_root/src/digestfmt.c" $LDFLAGS $lf -o "$probe/test" > "$probe/log" 2>&1; then
            echo "system libcrypto CLI digest compile/link probe failed" >&2
            cat "$probe/log" >&2
            exit 1
        fi
        echo "LEGACY_DIGEST_PROVIDER=libcrypto"
        echo "LEGACY_DIGEST_CPPFLAGS=-DBK_LEGACY_DIGEST_LIBCRYPTO $cf"
        echo "LEGACY_DIGEST_LDFLAGS=$lf"
        echo "Legacy CLI digest: system libcrypto (experimental)" >&2
        ;;
    *) echo "Invalid LEGACY_DIGEST_MODE" >&2; exit 1;;
esac

set_libcfg PCRE libpcre2-8 pcre2-8 pcre2 || exit 1
set_libcfg TOMCRYPT libtomcrypt tomcrypt libtomcrypt || exit 1
set_libcfg TOMMATH libtommath tommath libtommath || exit 1
set_libcfg LZ4 liblz4 lz4 lz4 || exit 1
set_libcfg ZLIB zlib z zlib || exit 1

test "x$BK_VERBOSE_BUILD" != "x" && { echo V=1; }
echo CC="$CC $CCXTRA"
echo export CC
echo LD=$LD
echo export LD
echo XLIBS=$XLIBS
echo RANLIB=$RANLIB
