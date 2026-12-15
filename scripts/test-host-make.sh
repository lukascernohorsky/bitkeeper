#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
set -eu
cd "$(dirname "$0")/.."
unset TCLSH BUILD_TCLSH BUILD_CC BK_HOST_OS MSYSTEM OS BK_CONFIG_FILE BK_BUILD_ARCH PROCESSOR_ARCHITECTURE PROCESSOR_ARCHITEW6432
m=${MAKE:-make}
f=scripts/test-host-make.mk
# Native classification must not spawn a POSIX shell, even to find Tcl.
for host in x86_64-w64-mingw32 Windows32; do
    "$m" -f "$f" SHELL=/nonexistent OS=Windows_NT MAKE_HOST="$host" BK_CONFIG_FILE=nonexistent.mk EXPECT_HOST=Windows_NT EXPECT_WINDOWS=Windows_NT EXPECT_NATIVE=Windows_NT EXPECT_TCLSH=tclsh.exe EXPECT_BUILD_TCLSH=tclsh.exe EXPECT_CC=x86_64-w64-mingw32-clang
done
# Native host compiler selection is independent of the target compiler.
for arch in i686 aarch64 armv7; do
    "$m" -f "$f" SHELL=/nonexistent OS=Windows_NT MAKE_HOST="$arch-w64-mingw32" BK_CONFIG_FILE=nonexistent.mk EXPECT_HOST=Windows_NT EXPECT_WINDOWS=Windows_NT EXPECT_NATIVE=Windows_NT EXPECT_TCLSH=tclsh.exe EXPECT_BUILD_TCLSH=tclsh.exe EXPECT_CC="$arch-w64-mingw32-clang"
done
"$m" -f "$f" SHELL=/nonexistent OS=Windows_NT MAKE_HOST=Windows32 PROCESSOR_ARCHITECTURE=ARM64 BK_CONFIG_FILE=nonexistent.mk EXPECT_HOST=Windows_NT EXPECT_WINDOWS=Windows_NT EXPECT_NATIVE=Windows_NT EXPECT_TCLSH=tclsh.exe EXPECT_BUILD_TCLSH=tclsh.exe EXPECT_CC=aarch64-w64-mingw32-clang
"$m" -f "$f" SHELL=/nonexistent OS=Windows_NT MAKE_HOST=i686-w64-mingw32 PROCESSOR_ARCHITECTURE=x86 PROCESSOR_ARCHITEW6432=AMD64 BK_CONFIG_FILE=nonexistent.mk EXPECT_HOST=Windows_NT EXPECT_WINDOWS=Windows_NT EXPECT_NATIVE=Windows_NT EXPECT_TCLSH=tclsh.exe EXPECT_BUILD_TCLSH=tclsh.exe EXPECT_CC=x86_64-w64-mingw32-clang
"$m" -f "$f" SHELL=/nonexistent OS=Windows_NT MAKE_HOST=i686-w64-mingw32 PROCESSOR_ARCHITECTURE=x86 PROCESSOR_ARCHITEW6432=ARM64 BK_CONFIG_FILE=nonexistent.mk EXPECT_HOST=Windows_NT EXPECT_WINDOWS=Windows_NT EXPECT_NATIVE=Windows_NT EXPECT_TCLSH=tclsh.exe EXPECT_BUILD_TCLSH=tclsh.exe EXPECT_CC=aarch64-w64-mingw32-clang
"$m" -f "$f" SHELL=/nonexistent OS=Windows_NT MAKE_HOST=i686-w64-mingw32 PROCESSOR_ARCHITECTURE=AMD64 BK_BUILD_ARCH=i686 BK_CONFIG_FILE=nonexistent.mk EXPECT_HOST=Windows_NT EXPECT_WINDOWS=Windows_NT EXPECT_NATIVE=Windows_NT EXPECT_TCLSH=tclsh.exe EXPECT_BUILD_TCLSH=tclsh.exe EXPECT_CC=i686-w64-mingw32-clang
# Explicit selection and user tool overrides take precedence.
"$m" -f "$f" SHELL=/nonexistent BK_HOST_OS=Windows_NT BK_CONFIG_FILE=nonexistent.mk TCLSH=tclsh90.exe BUILD_TCLSH=hosttcl.exe BUILD_CC=gcc EXPECT_HOST=Windows_NT EXPECT_WINDOWS=Windows_NT EXPECT_NATIVE=Windows_NT EXPECT_TCLSH=tclsh90.exe EXPECT_BUILD_TCLSH=hosttcl.exe EXPECT_CC=gcc
# A Windows environment variable alone does not turn a Unix make native.
tcl=$(command -v tclsh)
"$m" -f "$f" OS=Windows_NT MAKE_HOST=x86_64-pc-linux-gnu BK_CONFIG_FILE=nonexistent.mk EXPECT_HOST="$(uname -s)" EXPECT_TCLSH="$tcl" EXPECT_BUILD_TCLSH="$tcl" EXPECT_CC=cc
# Preserve the legacy Windows classification, with separate tool defaults.
for host in MINGW64_NT-10.0 MSYS_NT-10.0 CYGWIN_NT-10.0; do
    "$m" -f "$f" BK_HOST_OS="$host" BK_CONFIG_FILE=nonexistent.mk TCLSH=tclsh EXPECT_HOST="$host" EXPECT_WINDOWS="$host" EXPECT_TCLSH=tclsh EXPECT_BUILD_TCLSH=tclsh EXPECT_CC=cc
done
printf '%s\n' 'Host make configuration fixtures passed'
