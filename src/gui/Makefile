# Copyright 2004-2006,2008-2016 BitMover, Inc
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
# Makefile for BitKeeper GUIs

# Read-only source directory; generated Tcl and images stay in CURDIR.
ifndef GUI_SRCDIR
GUI_SRCDIR := $(abspath $(dir $(lastword $(MAKEFILE_LIST))))
endif
include $(GUI_SRCDIR)/../host.mk
gui_sources = $(addprefix $(GUI_SRCDIR)/,$(1))

ifneq ($(BK_WINDOWS),)
	SYS=win32
else
	SYS=unix
endif

GUI_STAGE = $(GUI_SRCDIR)/../../scripts/stage-gui.tcl
NATIVE_CURSOR ?= auto
NATIVE_CURSOR_BUILD = $(GUI_SRCDIR)/../../scripts/build-nativecursor.sh

REPO   := $(notdir $(abspath $(GUI_SRCDIR)/../..))
GUIS	= revtool citool helptool difftool csettool fmtool fm3tool \
	  msgtool renametool setuptool installtool outputtool bugform \
	  supportform
DOIT	= ../t/doit
GUITEST = ../t/guitest.tcl
BK	= ../../src/bk
T	= $(REPO)/src/t
SRC	= appState.tcl ciedit.tcl citool.tcl \
	  common.tcl config.tcl csettool.tcl difflib.tcl difftool.tcl \
	  fm3tool.tcl fmtool.tcl helptool.tcl msgtool.tcl \
	  renametool.tcl revtool.tcl search.tcl search-l.tcl setuptool.tcl \
	  ../port/$(SYS)_platform.tcl fmlib.tcl

default: $(GUI_SRCDIR)/notes/BUILD
	@cat $<

.PHONY: ordered gui guis images optional-nativecursor $(GUIS)
ordered: images $(GUIS) optional-nativecursor

gui guis: ordered
	@echo GUIs are up-to-date

$(GUIS) images:
	$(Q)"$(BUILD_TCLSH)" "$(GUI_STAGE)" "$(SYS)" "$(GUI_SRCDIR)" "$(CURDIR)" "$@"

# Only native Unix system-Tk GUI builds can select this optional bridge.
# Its failure is a normal fallback unless explicitly required for qualification.
optional-nativecursor:
ifeq ($(SYS),unix)
	$(Q)BK_CURSOR_PLATFORM="$(BK_HOST_OS)" BK_CURSOR_CROSS="$(BK_CROSS)" BK_CURSOR_TCL_ORIGIN="$(TCL_ORIGIN)" \
	  CC="$(BUILD_CC)" PKG_CONFIG="$(PKG_CONFIG)" sh "$(NATIVE_CURSOR_BUILD)" "$(NATIVE_CURSOR)" "$(TCLSH)" \
	  "$(GUI_SRCDIR)/nativeui/nativecursor.c" "$(CURDIR)/lib/nativeui"
endif

test: ordered $(DOIT) $(GUITEST) ../t/setup
	@$(BK) get -S ../t/SCCS/s.g.* 
	@(cd ../t && ./doit -g g.*)

$(DOIT):
	@cd .. && $(MAKE) t/doit

clean-here: FORCE
	-rm -f $(GUIS) TAGS
	-rm -rf lib images

clobber-here: clean-here FORCE
	-$(BK) -r. clean

clean: clean-here
clobber: clobber-here

install: ordered
	echo "no installation required."

tags TAGS: $(SRC)
	@for i in *.tcl;\
	do	if [ ! -f $$i ]; then $(BK) get -s $$i; fi; \
	done
	@etags -l none \
	   -r '/proc[ \t]+\([^ \t]+\)/\1/' \
	   -r '/action define[ \t]+\([^ \t]+\)/\1/' \
	 *.tcl

wc: $(SRC)
	@wc -l $(SRC)

FORCE:
