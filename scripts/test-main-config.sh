#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
fixture="$root/scripts/test-main-config.mk"
m=${MAKE:-make}
tcl=$(command -v tclsh)
unset BK_HOST_OS BK_CONFIG_FILE TCLSH BUILD_TCLSH INSTALLED_BK BINDIR INREPO ProgramFiles
work=$(mktemp -d)
trap 'rm -rf "$work"' 0
trap 'exit 1' HUP INT TERM
mkdir "$work/src"
: > "$work/src/conf.mk"
common() {
    "$m" -C "$work/src" -f "$fixture" BK_TEST_ROOT="$root" BK_CONFIG_FILE=nonexistent.mk BUILD_TCLSH="$tcl" EXPECT_ROOT="$work" "$@"
}
native() {
    common BK_HOST_OS=Windows_NT EXPECT_SYS=win32 EXPECT_EXE=.exe EXPECT_INSTALL=installdir "$@"
}
# Native configuration cannot depend on POSIX commands in PATH. An absolute
# Tcl executable is supplied; the Unix make executable is resolved first.
m=$(command -v "$m")
PATH= native 'ProgramFiles=D:\Program Files' 'EXPECT_BINDIR=D:/Program Files/BitKeeper' EXPECT_INREPO=false
PATH= native ProgramFiles= 'EXPECT_BINDIR=C:/Program Files/BitKeeper' EXPECT_INREPO=false
# An explicit installed BK must not be executed during native configuration.
PATH= native INSTALLED_BK=/nonexistent/bk BINDIR=D:/bk EXPECT_BINDIR=D:/bk EXPECT_INREPO=false
# A file named .bk is not a repository; a directory is.
: > "$work/.bk"
PATH= native BINDIR=D:/bk EXPECT_BINDIR=D:/bk EXPECT_INREPO=false
rm "$work/.bk"
mkdir "$work/.bk"
PATH= native BINDIR=D:/bk EXPECT_BINDIR=D:/bk EXPECT_INREPO=true
common BK_HOST_OS="$(uname -s)" INSTALLED_BK= EXPECT_SYS=unix EXPECT_INSTALL=install EXPECT_BINDIR=/usr/local/bitkeeper EXPECT_INREPO=true
common BK_HOST_OS=MINGW64_NT-10.0 TCLSH="$tcl" INSTALLED_BK= EXPECT_SYS=win32 EXPECT_EXE=.exe EXPECT_INSTALL=installdir 'EXPECT_BINDIR="C:/PROGRA~1/BITKEE~1"' EXPECT_INREPO=true
# Both Git repository directory and linked worktree file take precedence.
mkdir "$work/.git"
PATH= native BINDIR=D:/bk EXPECT_BINDIR=D:/bk EXPECT_INREPO=false
rmdir "$work/.git"
printf '%s\n' 'gitdir: fixture' > "$work/.git"
PATH= native BINDIR=D:/bk EXPECT_BINDIR=D:/bk EXPECT_INREPO=false
rm "$work/.git"
# Tcl remains a hard prerequisite for ordinary builds, but not clean.
if native BUILD_TCLSH=/nonexistent/tclsh BINDIR=D:/bk EXPECT_BINDIR=D:/bk EXPECT_INREPO=true > "$work/reject.log" 2>&1; then
    echo 'Missing Tcl was accepted' >&2; exit 1
fi
grep -q 'Native Tcl 8.6 or higher is required' "$work/reject.log"
native clean BUILD_TCLSH=/nonexistent/tclsh BINDIR=D:/bk EXPECT_BINDIR=D:/bk EXPECT_INREPO=true
printf '%s\n' 'Main make configuration fixtures passed'
