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

test "X$CC" = X && CC=cc
test "X$LD" = X && LD=$CC
test "X$RANLIB" = X && RANLIB=ranlib

case "X`uname -s`" in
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

# if we don't have bk installed or we are not in a bk repository
# then we can't populate our backup copies of libraries
if [ "`bk repotype 2>/dev/null`" != "product" ]
then	BK_NO_AUTOCLONE=1
fi

# load any local settings needed to override
test -f ./conf.mk.local && . ./conf.mk.local

PKG_CONFIG=${PKG_CONFIG:-pkg-config}

set_libcfg() (
	NAME=$1
	PC=$2
	COMPONENT=$3
	ldflags=${NAME}_LDFLAGS
	cppflags=${NAME}_CPPFLAGS
	SYSTEM=1

	eval "flags=\${$ldflags-}"
	if [ -n "$flags" ]; then
		# The user already supplied linker flags for this library.
		:
	elif { [ -z "$BK_CRANK" ] || [ "$NAME" = PCRE ] || [ -n "$BK_SYSTEM_LIBS" ]; } &&
	    "$PKG_CONFIG" --exists "$PC" 2>/dev/null; then
		flags=$("$PKG_CONFIG" --cflags "$PC") || exit 1
		eval "$cppflags=\$flags"
		flags=$("$PKG_CONFIG" --libs "$PC") || exit 1
		eval "$ldflags=\$flags"
		if [ "$NAME" = TOMMATH ]; then
			printf '%s\n' '#include <tommath.h>' \\
			    'int main(void) { mp_int a; char buf[64]; if (mp_init(&a) != MP_OKAY) return 1; mp_err rc = mp_to_radix(&a, buf, sizeof(buf), 0, 36); mp_clear(&a); return rc != MP_OKAY; }' > "$probe/test.c"
			$CC $CCXTRA $TOMMATH_CPPFLAGS -o "$probe/test" "$probe/test.c" $TOMMATH_LDFLAGS >/dev/null 2>&1 || {
				echo "System LibTomMath lacks required mp_to_radix API" >&2
				exit 1
			}
		fi
	elif { [ -z "$BK_CRANK" ] || [ "$NAME" = PCRE ] || [ -n "$BK_SYSTEM_LIBS" ]; } &&
	    "${NAME}_test"; then
		:
	elif [ "$NAME" = PCRE ] || [ -n "$BK_SYSTEM_LIBS" ]; then
		echo "System $NAME development library required ($PC)" >&2
		exit 1
	else
		if [ -n "$COMPONENT" ] &&
		    [ ! -f "$COMPONENT/Makefile" ] && [ ! -f "$COMPONENT/makefile" ] &&
		    { [ -n "$BK_NO_AUTOCLONE" ] || ! bk here add "$COMPONENT"; }; then
			echo "Install the $PC development library or provide $COMPONENT" >&2
			exit 1
		fi
		echo "Using bundled $NAME" >&2
		"${NAME}_builtin" || exit 1
		SYSTEM=0
	fi
	printf '%s\n' "${NAME}_SYSTEM=$SYSTEM" "export ${NAME}_SYSTEM"
	eval "flags=\${$cppflags-}"
	printf '%s\n' "$cppflags=$flags" "export $cppflags"
	eval "flags=\${$ldflags-}"
	printf '%s\n' "$ldflags=$flags" "export $ldflags" ""
)

PCRE_test() {
	if pcre2-config --libs8 >/dev/null 2>&1; then
		PCRE_CPPFLAGS=$(pcre2-config --cflags) || return 1
		PCRE_LDFLAGS=$(pcre2-config --libs8)
		return
	fi
	printf '%s\n' '#define PCRE2_CODE_UNIT_WIDTH 8' '#include <pcre2.h>' \
	    'int main(void) { uint32_t v; return pcre2_config(PCRE2_CONFIG_UNICODE, &v) < 0; }' \
	    > "$probe/test.c"
	if $CC $CCXTRA -o "$probe/test" "$probe/test.c" -lpcre2-8 >/dev/null 2>&1; then
		PCRE_CPPFLAGS=
		PCRE_LDFLAGS=-lpcre2-8
	elif $CC $CCXTRA -I/usr/local/include -o "$probe/test" "$probe/test.c" \
	    -L/usr/local/lib -lpcre2-8 >/dev/null 2>&1; then
		PCRE_CPPFLAGS="-I/usr/local/include"
		PCRE_LDFLAGS="-L/usr/local/lib -lpcre2-8"
	else
		return 1
	fi
}

set_libcfg PCRE libpcre2-8 || exit 1

TOMCRYPT_test() {
	# test for system tomcrypt library
	echo "#include <tomcrypt.h>" > "$probe/test.c"
	echo 'int main(void) { return find_hash("sha1") < 0; }' >> "$probe/test.c"
	if $CC $CCXTRA -o "$probe/test" "$probe/test.c" -ltomcrypt >/dev/null 2>&1; then
		TOMCRYPT_CPPFLAGS=
		TOMCRYPT_LDFLAGS="-ltomcrypt"
		true
	else
		false
	fi
}

TOMCRYPT_builtin() {
	TOMCRYPT_CPPFLAGS="-I`pwd`/tomcrypt/src/headers"
	TOMCRYPT_LDFLAGS="`pwd`/tomcrypt/libtomcrypt.a"
}

set_libcfg TOMCRYPT libtomcrypt tomcrypt || exit 1

TOMMATH_test() {
	# test for system tomcrypt library
	echo "#include <tommath.h>" > "$probe/test.c"
	echo 'int main(void) { mp_int a; char buf[64]; if (mp_init(&a) != MP_OKAY) return 1; mp_err rc = mp_to_radix(&a, buf, sizeof(buf), 0, 36); mp_clear(&a); return rc != MP_OKAY; }' >> "$probe/test.c"
	if $CC $CCXTRA -o "$probe/test" "$probe/test.c" -ltommath >/dev/null 2>&1; then
		TOMMATH_CPPFLAGS=
		TOMMATH_LDFLAGS="-ltommath"
		true
	else
		false
	fi
}

TOMMATH_builtin() {
	TOMMATH_CPPFLAGS="-I`pwd`/tommath"
	TOMMATH_LDFLAGS="`pwd`/tommath/libtommath.a"
}

set_libcfg TOMMATH libtommath tommath || exit 1

LZ4_test() {
	# test for system lz4 library
	echo "#include <lz4.h>" > "$probe/test.c"
	echo 'int main(void) { char buf[1000]; return LZ4_compress_default("hello", buf, 5, sizeof(buf)) == 0; }' >> "$probe/test.c"
	if $CC $CCXTRA -o "$probe/test" "$probe/test.c" -llz4 >/dev/null 2>&1; then
		LZ4_CPPFLAGS=
		LZ4_LDFLAGS="-llz4"
		true
	else
		false
	fi
}

LZ4_builtin() {
	LZ4_CPPFLAGS="-I`pwd`/libc/lz4"
	LZ4_LDFLAGS=""
}

set_libcfg LZ4 liblz4 || exit 1

ZLIB_test() {
	# test for system zlib library
	echo "#include <zlib.h>" > "$probe/test.c"
	echo 'int main(void) { return zlibVersion() == 0; }' >> "$probe/test.c"
	if $CC $CCXTRA -o "$probe/test" "$probe/test.c" -lz >/dev/null 2>&1; then
		ZLIB_CPPFLAGS=
		ZLIB_LDFLAGS="-lz"
		true
	else
		false
	fi
	
}

ZLIB_builtin() {
	# anything special to do here?
	ZLIB_CPPFLAGS="-I`pwd`/libc/zlib"
	ZLIB_LDFLAGS=""
}

set_libcfg ZLIB zlib || exit 1

test "x$BK_VERBOSE_BUILD" != "x" && { echo V=1; }
echo CC="$CC $CCXTRA"
echo export CC
echo LD=$LD
echo export LD
echo XLIBS=$XLIBS
echo RANLIB=$RANLIB
