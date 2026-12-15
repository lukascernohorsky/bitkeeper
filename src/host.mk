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
# PROCESSOR_ARCHITECTURE describes the running process; MAKE_HOST is
# preferred when it identifies a supported compiler architecture.
BK_BUILD_ARCH ?= $(firstword $(subst -, ,$(MAKE_HOST)))
ifeq ($(filter x86_64 i686 aarch64 armv7,$(BK_BUILD_ARCH)),)
ifneq ($(filter ARM64,$(PROCESSOR_ARCHITECTURE)),)
BK_BUILD_ARCH := aarch64
else ifneq ($(filter x86,$(PROCESSOR_ARCHITECTURE)),)
BK_BUILD_ARCH := i686
else ifneq ($(filter ARM,$(PROCESSOR_ARCHITECTURE)),)
BK_BUILD_ARCH := armv7
else
BK_BUILD_ARCH := x86_64
endif
endif
BUILD_CC ?= $(BK_BUILD_ARCH)-w64-mingw32-clang
else
BUILD_CC ?= cc
endif
