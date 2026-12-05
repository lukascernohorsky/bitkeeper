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
	XCYGWIN*|XMINGW*)
		ms_env;
		;;
	XDarwin)
		CCXTRA="-Qunused-arguments -DHAVE_GMTOFF -DNOPROC -no-cpp-precomp"
		XLIBS="-lresolv"
		;;
	XFreeBSD)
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
		CC=gcc
		LD=gcc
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

if [ "$CHECK" ]; then
	# check to see if the system we're building on has tm_gmtoff,
	# or altzone/localzone
	#

	# then look for tm_gmtoff, and if that doesn't exist, altzone/localzone
	#
	echo "#include <time.h>" 	            > $$.c
	echo "main() { struct tm *now; now->tm_gmtoff; }" >> $$.c

	if $CC -o $$ $$.c 1>/dev/null 2>/dev/null; then
		CCXTRA="$CCXTRA -DHAVE_GMTOFF"
	else
		echo "main() { extern int localzone, altzone;" > $$.c
		echo "         localzone; altzone; }"          >> $$.c
		if $CC -o $$ $$.c 1>/dev/null 2>/dev/null; then
			CCXTRA="$CCXTRA -DHAVE_LOCALZONE"
		fi
	fi
	rm -f $$ $$.c
	test -d /proc || CCXTRA="$CCXTRA -DNOPROC"
fi

test -z "$BK_STATIC" || {
	# XXX - GCC static syntax, will need to be updated for others.
	LD="$LD -static"
	CC="$CC -static"
	export BK_STATIC
}

# Auto-populating fallback libraries is only possible in a BK product.
if [ "`bk repotype 2>/dev/null`" != "product" ]; then
	BK_NO_AUTOCLONE=1
fi

: "${PKG_CONFIG:=pkg-config}"

# load any local settings needed to override
test -f ./conf.mk.local && . ./conf.mk.local

set_libcfg() {
	NAME=$1
	PC=$2
	local LDFLAGS=${NAME}_LDFLAGS
	local CPPFLAGS=${NAME}_CPPFLAGS
	local testfcn=${NAME}_test
	local builtin=${NAME}_builtin
	local SYSTEM=1

	if [ -n "$(eval echo \$$LDFLAGS)" ]; then
		# Use the flags supplied by the builder.
		:
	elif { [ -z "$BK_CRANK" ] || [ "$NAME" = PCRE ]; } &&
	    "$PKG_CONFIG" --exists "$PC" 2>/dev/null; then
		eval "$CPPFLAGS=\"$("$PKG_CONFIG" --cflags "$PC")\""
		eval "$LDFLAGS=\"$("$PKG_CONFIG" --libs "$PC")\""
	elif { [ -z "$BK_CRANK" ] || [ "$NAME" = PCRE ]; } && "$testfcn"; then
		:
	elif [ "$NAME" = PCRE ] || [ -n "$BK_SYSTEM_LIBS" ]; then
		echo "System $NAME development library required ($PC)" >&2
		exit 1
	else
		if [ -n "$3" ] && [ ! -f "$3/Makefile" ]; then
			if [ -n "$BK_NO_AUTOCLONE" ] || ! bk here add "$3"; then
				echo "Install the $PC development library or provide $3" >&2
				exit 1
			fi
		fi
		echo "Using bundled $NAME" >&2
		"$builtin"
		SYSTEM=0
	fi
	echo ${NAME}_SYSTEM=$SYSTEM
	echo export ${NAME}_SYSTEM
	echo ${NAME}_CPPFLAGS=$(eval echo \$$CPPFLAGS)
	echo export ${NAME}_CPPFLAGS
	echo ${NAME}_LDFLAGS=$(eval echo \$$LDFLAGS)
	echo export ${NAME}_LDFLAGS
	echo
}

trap 'rm -f "$$" "$$.c"' EXIT

PCRE_test() {
	if pcre2-config --libs8 >/dev/null 2>&1; then
		PCRE_CPPFLAGS=$(pcre2-config --cflags)
		PCRE_LDFLAGS=$(pcre2-config --libs8)
		return
	fi
	cat > "$$.c" <<'EOF'
#define PCRE2_CODE_UNIT_WIDTH 8
#include <pcre2.h>
int main(void) { return pcre2_config(PCRE2_CONFIG_JIT, 0) < 0; }
EOF
	if $CC $CCXTRA -o "$$" "$$.c" -lpcre2-8 >/dev/null 2>&1; then
		PCRE_CPPFLAGS=
		PCRE_LDFLAGS=-lpcre2-8
	elif $CC $CCXTRA -I/usr/local/include -o "$$" "$$.c" \
	    -L/usr/local/lib -lpcre2-8 >/dev/null 2>&1; then
		PCRE_CPPFLAGS=-I/usr/local/include
		PCRE_LDFLAGS="-L/usr/local/lib -lpcre2-8"
	else
		return 1
	fi
}

set_libcfg PCRE libpcre2-8

TOMCRYPT_test() {
	# test for system tomcrypt library
	echo "#include <tomcrypt.h>" > $$.c
	echo 'int main(void) { return find_hash("md5"); }' >> $$.c
	if $CC $CCXTRA -o $$ $$.c -ltomcrypt >/dev/null 2>&1; then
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

set_libcfg TOMCRYPT libtomcrypt tomcrypt

TOMMATH_test() {
	# test for system tommath library
	echo "#include <tommath.h>" > $$.c
	echo "int main(void) { mp_int a; return mp_init(&a); }" >> $$.c
	if $CC $CCXTRA -o $$ $$.c -ltommath >/dev/null 2>&1; then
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

set_libcfg TOMMATH libtommath tommath

LZ4_test() {
	# test for system lz4 library
	echo "#include <lz4.h>" > $$.c
	echo 'int main(void) { char buf[32]; return LZ4_compress_default("hello", buf, 5, sizeof(buf)); }' >> $$.c
	if $CC $CCXTRA -o $$ $$.c -llz4 >/dev/null 2>&1; then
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

set_libcfg LZ4 liblz4

ZLIB_test() {
	# test for system zlib library
	echo "#include <zlib.h>" > $$.c
	echo "int main(void) { return adler32(0, 0, 0) != 1; }" >> $$.c
	if $CC $CCXTRA -o $$ $$.c -lz >/dev/null 2>&1; then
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

set_libcfg ZLIB zlib

test "x$BK_VERBOSE_BUILD" != "x" && { echo V=1; }
echo CC="$CC $CCXTRA"
echo export CC
echo LD=$LD
echo export LD
echo XLIBS=$XLIBS
echo RANLIB=$RANLIB
