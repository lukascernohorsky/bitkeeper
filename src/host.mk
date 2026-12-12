# The shell need only provide POSIX sh syntax. Classify the host using uname.
BK_HOST_OS ?= $(shell uname -s)
BK_WINDOWS := $(filter MSYS% MINGW% CYGWIN%,$(BK_HOST_OS))

BK_SRC_ROOT := $(abspath $(dir $(lastword $(MAKEFILE_LIST))))
BK_CONFIG_FILE ?= $(BK_SRC_ROOT)/../build/config.mk
-include $(BK_CONFIG_FILE)

ifndef TCLSH
TCLSH := $(shell command -v tclsh || command -v tclsh8.6 || command -v tclsh9.0 || command -v tclsh9.1)
endif

# Native tools may be overridden independently of the installed interpreter.
BUILD_TCLSH ?= $(TCLSH)
BUILD_CC ?= cc
