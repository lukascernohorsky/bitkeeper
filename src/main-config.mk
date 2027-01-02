# SPDX-License-Identifier: Apache-2.0
# Main in-tree configuration. Include host.mk first.
ifneq ($(BK_NATIVE_WINDOWS),)
# Native builds must not require or discover an already installed BitKeeper.
INSTALLED_BK ?=
else
INSTALLED_BK ?= $(shell cd / && command -v bk)
endif
INREPO ?= $(if $(call bk_legacy_source,..),true,false)
HERE := $(CURDIR)
ROOT := $(abspath ..)
REPO := $(notdir $(ROOT))
URL := bk://work/$(patsubst /home/bk/%,%,$(ROOT))
LOG = $(shell echo LOG-`bk getuser`)

# Export the selected interpreter to the documentation and libc builds.
export TCLSH BUILD_TCLSH BUILD_CC
ifneq ($(MAKECMDGOALS),clean)
ifneq ($(shell "$(BUILD_TCLSH)" "$(BK_SRC_ROOT)/../scripts/check-build-tcl.tcl"),1)
$(error Native Tcl 8.6 or higher is required. Set BUILD_TCLSH to its executable)
endif
include conf.mk
endif

## Which hosts are used for producing nightly builds
NIGHTLY_HOSTS := macos106 win7-vm debian40 debian40-64

ifneq ($(BK_WINDOWS),)
	SYS=win32
	EXE=.exe
	XTRA=win32
ifneq ($(BK_NATIVE_WINDOWS),)
	# No registry query, short-name assumption or installed bk invocation.
	# Native installation recipes still need migration before this is usable.
	BINDIR ?= $(if $(ProgramFiles),$(subst \,/,$(ProgramFiles)),C:/Program Files)/BitKeeper
else
	ifeq (,$(INSTALLED_BK))
		# Retain the legacy MSYS shell's short-path convention.
		BINDIR := "C:/PROGRA~1/BITKEE~1"
	else
		BINDIR := $(shell bk pwd -s "`bk _registry get 'HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion' ProgramFilesDir`/BitKeeper")
	endif
endif
	INSTALL=installdir
	RESOURCE=bkres.o
	UWT_C=$(patsubst %,win32/uwtlib/%.c, wapi_intf wcrt_intf)
	BKGUI=bkg$(EXE)
	BKG_O=bkg.o
else
	SYS=unix
	EXE=
	ifeq (,$(INSTALLED_BK))
		BINDIR := /usr/local/bitkeeper
	else
		BINDIR := $(shell "$(INSTALLED_BK)" bin)
	endif
	INSTALL=install
	RESOURCE=
endif
