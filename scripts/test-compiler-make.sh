#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
set -eu
cd "$(dirname "$0")/.."
unset BK_HOST_OS BK_TARGET_OS BK_CC_DUMPVERSION BK_CC_BANNER G XLIBS
m=${MAKE:-make}
f=scripts/test-compiler-make.mk
fixture() {
    "$m" -f "$f" SHELL=/nonexistent BK_CONFIG_FILE=nonexistent.mk BK_HOST_OS=Windows_NT EXPECT_TARGET=Windows_NT "$@"
}
# Supply deterministic probe results; no shell is available to parse them.
fixture BK_CC_DUMPVERSION=3.4.6 BK_CC_BANNER=gcc EXPECT_MAJOR=3 EXPECT_MINOR=4 EXPECT_FLAGS=-Wredundant-decls REJECT_FLAGS=-Wextra
fixture BK_CC_DUMPVERSION=4.5.4 BK_CC_BANNER=gcc EXPECT_MAJOR=4 EXPECT_MINOR=5 EXPECT_FLAGS=-Wextra REJECT_FLAGS=-Wno-unused-result
fixture BK_CC_DUMPVERSION=4.8.5 BK_CC_BANNER=gcc EXPECT_MAJOR=4 EXPECT_MINOR=8 'EXPECT_FLAGS=-Wextra -Wno-unused-result'
fixture BK_CC_DUMPVERSION=4.9 BK_CC_BANNER=gcc EXPECT_MAJOR=4 EXPECT_MINOR=9 EXPECT_FLAGS=-Wno-unused-result
fixture BK_CC_DUMPVERSION=14 BK_CC_BANNER=gcc EXPECT_MAJOR=14 EXPECT_FLAGS=-Wno-dangling-pointer REJECT_FLAGS=-Wno-self-assign
fixture BK_CC_DUMPVERSION=20.1.0 'BK_CC_BANNER=clang version 20.1.0' EXPECT_MAJOR=20 EXPECT_MINOR=1 'EXPECT_FLAGS=-Wno-empty-body -Wno-self-assign'
fixture BK_CC_DUMPVERSION=20.1.0 BK_CC_BANNER=clang BK_TARGET_OS=Darwin EXPECT_TARGET=Darwin EXPECT_LIBS=-lresolv EXPECT_G=-DNOPROC
# Real compiler probe on the current Unix host.
"$m" -f "$f" BK_HOST_OS="$(uname -s)" BK_CONFIG_FILE=nonexistent.mk EXPECT_TARGET="$(uname -s)" CC="${CC:-cc}"
printf '%s\n' 'Compiler make configuration fixtures passed'
