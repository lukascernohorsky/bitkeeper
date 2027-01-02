# GNU make's own host triplet identifies native Windows without uname.
# Retain the POSIX-shell path on Unix and in legacy MSYS/Cygwin environments.
ifndef BK_HOST_OS
ifeq ($(OS),Windows_NT)
ifeq ($(strip $(MSYSTEM)),)
ifneq ($(filter %mingw32 %mingw64 Windows32 Windows64 windows32 windows64,$(MAKE_HOST)),)
BK_HOST_OS := Windows_NT
endif
endif
endif
endif
BK_HOST_OS ?= $(shell uname -s)
BK_NATIVE_WINDOWS := $(filter Windows_NT,$(BK_HOST_OS))
BK_WINDOWS := $(filter Windows_NT MSYS% MINGW% CYGWIN%,$(BK_HOST_OS))

# Source layout, not an ancestor repository discovered from cwd. A Git
# checkout/worktree has materialized sources even if a separate .bk marker
# is present. Only a BK-only root can need historical checkout operations.
bk_legacy_source = $(if $(wildcard $(1)/.git),,$(wildcard $(1)/.bk/. $(1)/BitKeeper/etc/.))

BK_SRC_ROOT := $(abspath $(dir $(lastword $(MAKEFILE_LIST))))
BK_CONFIG_FILE ?= $(BK_SRC_ROOT)/../build/config.mk
-include $(BK_CONFIG_FILE)

ifndef TCLSH
ifneq ($(BK_NATIVE_WINDOWS),)
# A versioned or non-PATH installation can be selected explicitly.
TCLSH := tclsh.exe
else
TCLSH := $(shell command -v tclsh || command -v tclsh8.6 || command -v tclsh9.0 || command -v tclsh9.1)
endif
endif

# Native tools may be overridden independently of the installed interpreter.
BUILD_TCLSH ?= $(TCLSH)
ifneq ($(BK_NATIVE_WINDOWS),)
# BUILD_CC runs generators on the build host, not the cross target.
# A 32-bit make can run on a 64-bit Windows host. Prefer the native
# OS architecture (WOW64 reports it separately), not make's own ABI.
BK_WINDOWS_ARCH := $(or $(PROCESSOR_ARCHITEW6432),$(PROCESSOR_ARCHITECTURE))
BK_BUILD_ARCH ?= $(or $(if $(filter AMD64,$(BK_WINDOWS_ARCH)),x86_64),$(if $(filter ARM64,$(BK_WINDOWS_ARCH)),aarch64),$(if $(filter x86,$(BK_WINDOWS_ARCH)),i686),$(if $(filter ARM,$(BK_WINDOWS_ARCH)),armv7),$(filter x86_64 i686 aarch64 armv7,$(firstword $(subst -, ,$(MAKE_HOST)))),x86_64)
BUILD_CC ?= $(BK_BUILD_ARCH)-w64-mingw32-clang
else
BUILD_CC ?= cc
endif
