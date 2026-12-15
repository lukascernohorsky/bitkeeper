#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
set -eu
cd "$(dirname "$0")/.."
unset BK_TARGET_OS BK_HOST_OS BK_NATIVE_WINDOWS AR RANLIB EXE
m=${MAKE:-make}
f=scripts/test-libc-target.mk
"$m" -f "$f" BK_HOST_OS=Linux BK_TARGET_OS=Windows_NT EXPECT_WINDOWS=Windows_NT EXPECT_EXE=.exe
"$m" -f "$f" BK_HOST_OS=Windows_NT BK_NATIVE_WINDOWS=Windows_NT BK_TARGET_OS=Linux
"$m" -f "$f" BK_HOST_OS=Windows_NT BK_NATIVE_WINDOWS=Windows_NT EXPECT_WINDOWS=Windows_NT EXPECT_EXE=.exe EXPECT_AR=llvm-ar EXPECT_RANLIB=llvm-ranlib
"$m" -f "$f" BK_HOST_OS=Windows_NT BK_NATIVE_WINDOWS=Windows_NT EXPECT_WINDOWS=Windows_NT EXPECT_EXE=.exe AR=custom-ar RANLIB=custom-ranlib EXPECT_AR=custom-ar EXPECT_RANLIB=custom-ranlib
"$m" -f "$f" BK_HOST_OS=MINGW64_NT-10.0 EXPECT_WINDOWS=MINGW64_NT-10.0 EXPECT_EXE=.exe
