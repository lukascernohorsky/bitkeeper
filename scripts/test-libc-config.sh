#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
m=${MAKE:-make}
m=$(command -v "$m")
work=$(mktemp -d)
trap 'rm -rf "$work"' 0
trap 'exit 1' HUP INT TERM
unset BK_TARGET_OS BK_HOST_OS BK_NATIVE_WINDOWS LIBC_CONFIG CC AR RANLIB LZ4_CPPFLAGS ZLIB_CPPFLAGS
mkdir -p "$work/src/libc" "$work/obj"
cat > "$work/src/conf.mk" <<'MAKE'
CC = "C:/tool chain/aarch64-w64-mingw32-clang.exe" -D_WIN32_WINNT=0x0A00
AR = configured-ar
RANLIB = configured-ranlib
BK_TARGET_OS = Windows_NT
LZ4_CPPFLAGS = -I"C:/deps with spaces/include"
ZLIB_CPPFLAGS = -I"C:/deps with spaces/include"
MAKE
cat > "$work/check.mk" <<'MAKE'
include $(TEST_ROOT)/src/libc/config.mk
include $(TEST_ROOT)/src/libc/target.mk
ifneq ($(CC),$(EXPECT_CC))
$(error unexpected compiler: $(CC))
endif
ifneq ($(AR),$(EXPECT_AR))
$(error unexpected archiver: $(AR))
endif
ifneq ($(RANLIB),$(EXPECT_RANLIB))
$(error unexpected ranlib: $(RANLIB))
endif
ifneq ($(LIBC_WINDOWS),$(EXPECT_WINDOWS))
$(error unexpected target: $(LIBC_WINDOWS))
endif
ifneq ($(LZ4_CPPFLAGS),$(EXPECT_FLAGS))
$(error unexpected LZ4 flags: $(LZ4_CPPFLAGS))
endif
ifneq ($(ZLIB_CPPFLAGS),$(EXPECT_FLAGS))
$(error unexpected zlib flags: $(ZLIB_CPPFLAGS))
endif
.PHONY: check clean
check clean:
MAKE
run() {
    "$m" -f "$work/check.mk" TEST_ROOT="$root" LIBC_SRCDIR="$work/src/libc" "$@"
}
configured() {
    run BK_HOST_OS=Windows_NT BK_NATIVE_WINDOWS=Windows_NT EXPECT_WINDOWS=Windows_NT \
        'EXPECT_CC="C:/tool chain/aarch64-w64-mingw32-clang.exe" -D_WIN32_WINNT=0x0A00' \
        EXPECT_AR=configured-ar EXPECT_RANLIB=configured-ranlib \
        'EXPECT_FLAGS=-I"C:/deps with spaces/include"' "$@"
}
CC=wrong-cc AR=wrong-ar RANLIB=wrong-ranlib configured -C "$work/src/libc" check
configured -C "$work/src/libc" CC=override-cc EXPECT_CC=override-cc AR=override-ar EXPECT_AR=override-ar RANLIB=override-ranlib EXPECT_RANLIB=override-ranlib check
configured -C "$work/obj" LIBC_CONFIG="$work/src/conf.mk" check
# Unix in-tree configuration keeps the historical inherited toolchain.
run -C "$work/src/libc" BK_HOST_OS=Linux BK_NATIVE_WINDOWS= CC=unix-cc EXPECT_CC=unix-cc AR=unix-ar EXPECT_AR=unix-ar RANLIB=unix-ranlib EXPECT_RANLIB=unix-ranlib check
# Native in-tree compilation must fail closed if configuration is absent.
rm "$work/src/conf.mk"
cat > "$work/missing.mk" <<'MAKE'
include $(TEST_ROOT)/src/libc/config.mk
.PHONY: check
check:
MAKE
if "$m" -C "$work/src/libc" -f "$work/missing.mk" TEST_ROOT="$root" LIBC_SRCDIR="$work/src/libc" BK_NATIVE_WINDOWS=Windows_NT check > "$work/reject.log" 2>&1; then
    echo 'Missing native conf.mk accepted' >&2; exit 1
fi
grep -q 'conf.mk' "$work/reject.log"
run -C "$work/src/libc" BK_HOST_OS=Windows_NT BK_NATIVE_WINDOWS=Windows_NT EXPECT_WINDOWS=Windows_NT CC=clean-cc EXPECT_CC=clean-cc EXPECT_AR=llvm-ar EXPECT_RANLIB=llvm-ranlib clean
printf '%s\n' 'libc configuration fixtures passed'
