# Copyright 1999-2016 BitMover, Inc

# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at

#     http://www.apache.org/licenses/LICENSE-2.0

# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.

# Makefile for BitKeeper.

# Bitmover makefiles try to provide the following targets:
#
# all		build everything under the current directory
#
# clean		remove all objects and programs
#
# clobber	run clean plus 'bk -r. clean'
#
# srcs		bk get all sources in current directory
#
# tags		build ctags for all srcs (only needed in this (top) makefile)
#
# tags.local	build ctags for srcs under current directory relative to top
#
#---
# Special make variables commonly used this makefile:
#   $@	target
#   $^  all sources
#   $<  first source

include host.mk

include main-config.mk

# By default, we don't print verbose output. If you want to see
# the full compiler command line, use 'make V=1'
# The trick is to do "$(Q)$(CC)" instead of just "$(CC)" so that if
# Q is not set, it's just "$(CC)" and if Q is set to @ it becomes
# a quiet "@$(CC)".
# For the verbose messages, gmake provides
# $(if $(Q),<then>,<else>)
# so we just conditionalize on Q. Empty is false.
ifndef V
	Q=@
	export Q
endif

BK=./bk$(EXE)
G	=-g
TRIAL	=0
IMGDIR	=$(HERE)/tmp/bitkeeper

include compiler.mk

BINS	= $(BK) $(BKGUI)

include objects.mk

SCRIPTS	= bk.script import git2bk \
	uuwrap unuuwrap gzip_uuwrap ungzip_uuwrap \
	b64wrap unb64wrap gzip_b64wrap ungzip_b64wrap
PSCR	= t/doit t/guitest
PROGS	= libc/mtst$(EXE)
LIBS	= libc/libc.a
DATA	= bkmsg.txt bkhelp.txt version \
	../doc/bk_refcard.ps ../doc/bk_refcard.pdf ../RELEASE-NOTES.md \
	dspec-changes dspec-changes-3.2 dspec-changes-4.0 dspec-changes-h \
	dspec-changes-hv dspec-changes-json dspec-changes-json-v \
	dspec-changes-vv dspec-log dspec-prs

CONTRIB = gui/ide/emacs/vc-bk.el contrib/git2bk.tcl
GUI_ENABLED ?= yes
DOCS	= GUI bkhelp.txt
ALL	= PCRE $(LIBS) $(BINS) $(SCRIPTS) $(PSCR) $(XTRA) \
	$(PROGS) $(DOCS) $(DATA)

CFLAGS	?= $(CC_DEBUG)
export CFLAGS
override CPPFLAGS += -I. -Ilibc $(TOMCRYPT_CPPFLAGS) $(TOMMATH_CPPFLAGS) \
	$(PCRE_CPPFLAGS) $(LZ4_CPPFLAGS) $(ZLIB_CPPFLAGS) $(LEGACY_DIGEST_CPPFLAGS)
ifeq ($(TCL_ORIGIN),bundled)
override CPPFLAGS += -DBK_PRIVATE_TCL
endif
ifneq ($(BK_TCLSH_NAME),)
override CPPFLAGS += -DBK_TCLSH_DEFAULT='"$(BK_TCLSH_NAME)"' -DBK_WISH_DEFAULT='"$(BK_WISH_NAME)"'
endif
# Override this if you don't have it.
RANLIB	?= ranlib

# list of C sources in bk
SRCS	= bk.c $(OBJ:.o=.c)
# list of headers in bk
HDRS	= bam.h bkd.h bk-features.h config.h configvars.def diff.h digestfmt.h fsfuncs.h \
	  graph.h legacy_digest.h nested.h \
	  progress.h range.h rcs.h resolve.h rootid.h sccs.h \
	  cmd.h poly.h proj.h redblack.h libc/system.h xfile.h

# list of non-C sources in bk
SCRSRCS	= bk.sh import.sh git2bk.sh uuwrap.sh unuuwrap.sh \
	  port/unix_platform.sh port/win32_platform.sh \
	  gzip_uuwrap.sh ungzip_uuwrap.sh \
	  substvars.sh b64wrap.sh gzip_b64wrap.sh \
	  unb64wrap.sh ungzip_b64wrap.sh 
MISC	= bkmsg.doc t/doit.sh

default:
	$(MAKE) p

SUBDIRS = libc

all: $(ALL)

# Build only the executable, without GUI, docs, or historical MSYS staging.
.PHONY: bk-cli
bk-cli: $(BK)

prof:
	$(MAKE) CFLAGS="$G -pg -O2" LDFLAGS=-pg all
gprof:
	$(MAKE) CFLAGS="$G -DPROFILE -pg -O2" LDFLAGS=-pg all
ggprof:
	$(MAKE) CFLAGS="$G -DPROFILE -pg" LDFLAGS=-pg all
# Debugging...
d:
	$(MAKE) CFLAGS="$G -DDEBUG" all
debug:
	$(MAKE) CFLAGS="$G -DDEBUG" all
debug2:
	$(MAKE) CFLAGS="$G -DDEBUG2" all

gWall Wall:
	$(MAKE) CFLAGS="$(CC_WALL)" all

# production builds
p:  ## Build a production version of BitKeeper (no -g)
	$(MAKE) CFLAGS="$(CC_FAST) $(CF)" all

trial:
	$(MAKE) TRIAL="3*WEEK" CFLAGS="$(CC_FAST) $(CF)" all

trial3M:
	$(MAKE) TRIAL="3*MONTH" CFLAGS="$(CC_FAST) $(CF)" all

g:  ## Build a debug version of BitKeeper (-g)
	$(MAKE) CFLAGS="$(CC_DEBUG)" all
gO:
	$(MAKE) CFLAGS="$(CC_FAST_DEBUG)" all
gcov:
	$(MAKE) CFLAGS="$(CC_DEBUG) -fprofile-arcs -ftest-coverage" all

clean: doc-clean FORCE  ## Remove object files and executables
	$(if $(Q),@echo Cleaning up,)
	$(Q)for sub in $(SUBDIRS) ../doc ../man gui utils win32 t t/win32; \
	do	$(MAKE) -C$$sub "CFLAGS=$(CFLAGS)" $@; \
	done
	$(Q)$(RM) $(OBJ) legacy_digest.o bk.o $(BKG_O) $(BINS) $(SCRIPTS) \
	    $(PSRC) $(PROGS)
	$(Q)$(RM) tags TAGS tags.local cscope.out substvars a.out cmd.c cmd.h \
		core *.bb *.bbg *.da *.gcov \
		bk.ico \
		bkmsg.txt bkhelp.txt bkver.c version \
		t/doit t/guitest kw2val_lookup.c bkres.o svcmgr.exe \
		conf.mk
	$(Q)$(RM) -r tmp
ifeq (true,$(INREPO))
ifneq (,$(INSTALLED_BK))
	$(Q)EXTRALIST=`"$(INSTALLED_BK)" -Aax | \
		grep -v '~$$\|conf-.*\.mk$$'` ; \
	if [ "$$EXTRALIST" ]; then \
		echo "Clean left behind the following files:" ; \
		for file in $$EXTRALIST; do \
			echo "  $$file" ; \
		done ; \
	else \
		echo Clean complete ; \
	fi
endif
endif

clobber: clean FORCE ## Same as 'clean' but also bk clean files
	-@$(BK) -A clean

# XXX subdirs? (see tags)
wc: $(HDRS) $(SRCS) $(SCRSRCS) $(MISC)
	wc -l $(SRCS) $(HDRS) $(SCRSRCS) $(MISC)

get-e: FORCE
	-@$(BK) edit -qT `echo $(HDRS) $(SRCS) $(SCRSRCS) $(MISC) | fmt -1|sort -u`
	$(Q)$(MAKE) tags

srcs: $(SRCS) $(HDRS) FORCE
	$(Q)for sub in $(SUBDIRS); do $(BK) -r$$sub co -q; done

tags: $(patsubst %,%/tags.local, $(SUBDIRS)) tags.local
	@if [ -x $(BK) ]; \
	then	$(BK) get -Sq tags.skippats; \
		$(BK) _sort -u $^ | grep -v -ftags.skippats > $@; \
	else \
		bk get -Sq tags.skippats; \
		bk _sort -u $^ | grep -v -ftags.skippats > $@; \
	fi
	@echo ctags completed

tags.local: $(SRCS) $(HDRS)
	@ctags -f $@ --file-tags=yes --c-types=d+f+s+t $^

%/tags.local: FORCE
	$(Q)$(MAKE) -C $(dir $@) tags.local

ssh sshtest:
	$(MAKE) realtest

rsh rshtest:
	PREFER_RSH=YES $(MAKE) realtest

test tests:
	DO_REMOTE=NO $(MAKE) -C t

nonet nonet_test localtest:
	BK_NONET=YES PREFER_RSH=YES $(MAKE) realtest

realtest: $(ALL) t/doit
	-$(BK) get -qS t/setup t/win32/win32_common
	$(BK) -rt get -qTS 't.*'
	cd t && ./doit -f 5

guitest: $(ALL) t/doit
	-$(BK) get -qS t/SCCS/s.g.* t/setup t/win32/win32_common t/guitest.tcl
	cd t && ./doit -g -i

t/doit: t/doit.sh substvars
	./substvars t/doit.sh > t/doit
	chmod +x t/doit

t/guitest: t/guitest.tcl
	cat < t/guitest.tcl > t/guitest

.PHONY: FORCE
FORCE:

win32: FORCE
	cd win32 && $(MAKE) BINDIR=$(BINDIR)
	cd t/win32 && $(MAKE)

# build libraries in sub directories
%.a: FORCE
	$(Q)$(MAKE) -C $(dir $@) $(notdir $@)

libc/mtst$(EXE): libc/libc.a FORCE
	$(Q)$(MAKE) -C libc mtst$(EXE)

include windows-resource.mk

ifneq ($(TOMCRYPT_SYSTEM),1)
# add dependency on building libraries first
$(BK): $(TOMCRYPT_LDFLAGS)
endif
ifneq ($(TOMMATH_SYSTEM),1)
# add dependency on building libraries first
$(BK): $(TOMMATH_LDFLAGS)
endif

$(BK): $(LIBS) bk.o $(RESOURCE) $(OBJ)
	$(if $(Q),@echo LINKING $(BK),)
	$(Q)$(LD) $(LDFLAGS) -o $@ bk.o $(OBJ) $(RESOURCE) $(LIBS) \
		$(TOMCRYPT_LDFLAGS) $(TOMMATH_LDFLAGS) \
		$(PCRE_LDFLAGS) $(LZ4_LDFLAGS) $(ZLIB_LDFLAGS) $(LEGACY_DIGEST_LDFLAGS) $(XLIBS)

# Windows only rule, BKGUI should be blank on other platforms
$(BKGUI): bkg.o $(RESOURCE)
	$(if $(Q),@echo LINKING $(BKGUI),)
	$(Q)$(LD) $(LDFLAGS) -o $@ bkg.o $(RESOURCE) -Llibc -lc -mwindows $(XLIBS)

bk.script: bk.sh port/$(SYS)_platform.sh
	cat port/$(SYS)_platform.sh bk.sh > bk.script
	chmod +x bk.script 

bkmsg.txt: bkmsg.doc
	cp -f $< $@

# Clean documentation files generated by Tcl tools
doc-clean: FORCE
	@cd ../man/man2help && $(MAKE) clean
	@rm -f bkhelp.txt

# Keep the historical documentation targets as aliases.
.PHONY: L-doc L-docs html-docs docs
L-doc L-docs: bkhelp.txt

# Git and plain source distributions do not need a target bk for generators.
# Keep the historical checkout mechanism for real BitKeeper repositories.
ifneq ($(wildcard ../BitKeeper/etc ../.bk),)
NATIVE_LEGACY_BK = $(BK)
endif
bkhelp.txt: $(NATIVE_LEGACY_BK) version FORCE
	$(MAKE) -C ../man/man2help BK="$(HERE)/bk$(EXE)" BK_VERSION_FILE="$(HERE)/version" helptxt
	cp ../man/man2help/helptxt $@

html-docs: bkhelp.txt
	$(MAKE) -C ../man/man2html BK="$(HERE)/bk$(EXE)" html

../doc/bk_refcard.ps: FORCE
	$(MAKE) -C ../doc bk_refcard.ps
	test -s $@

../doc/bk_refcard.pdf: ../doc/bk_refcard.ps
	$(MAKE) -C ../doc bk_refcard.pdf
	test -s $@

docs: html-docs

# Re-evaluate the build metadata; SOURCE_DATE_EPOCH permits stable output.
bkver.c: utils/bk_version ../scripts/gen-bkver.tcl FORCE
	$(if $(Q),@echo Building $@,)
	$(Q)"$(BUILD_TCLSH)" ../scripts/gen-bkver.tcl "$(BK_TARGET_PLATFORM)" "$(TRIAL)" "$(BK_HOST_OS)" "$(BUILD_CC)" utils/bk_version


ifneq ($(BK_NATIVE_WINDOWS),)
version: ../scripts/gen-version.tcl FORCE
	$(Q)"$(BUILD_TCLSH)" ../scripts/gen-version.tcl "$@"
else
version: version.sh ../scripts/gen-version.tcl $(NATIVE_LEGACY_BK) FORCE
	$(Q)set -e; trap 'rm -f "$@.tmp"' 0; trap 'exit 1' HUP INT TERM; \
	    BUILD_TCLSH="$(BUILD_TCLSH)" $(SHELL) version.sh > "$@.tmp"; \
	    test -s "$@.tmp"; \
	    if ! cmp -s "$@.tmp" "$@"; then mv -f "$@.tmp" "$@"; fi
endif

%: %.sh
	$(if $(Q),@echo Building $@,)
	$(Q)$(RM) $@
	$(Q)cp $< $@
	$(Q)chmod +x $@

# Removed .l file processing - using Tcl equivalents
# %: %.l
#	$(if $(Q),@echo Not lexing $@,)

import: import.sh port/$(SYS)_platform.sh
	cat port/$(SYS)_platform.sh import.sh > import.T
	chmod +x import.T
	mv -f import.T import

# Quick and dirty target so we can make all the gui tools without the rest
.PHONY: GUI
GUI: $(NATIVE_LEGACY_BK)
ifeq ($(GUI_ENABLED),yes)
	@$(MAKE) -Cgui BK=$(HERE)/bk$(EXE) gui
endif

# The top-level install target is package-manager friendly.
install:
	+$(MAKE) -C .. install

.PHONY: install installdir image _image
ifeq ($(SYS),win32)
installdir image _image:
	@echo "The legacy Windows installer is retired; use the native Windows ZIP preview." >&2
	@exit 1
else
installdir: all utils/registry.tcl
	rm -rf "$(IMGDIR)"
	mkdir -p "$(IMGDIR)/contrib"
	cp -R -P www $(BINS) $(SCRIPTS) lscripts "$(IMGDIR)/"
ifeq ($(GUI_ENABLED),yes)
	mkdir -p "$(IMGDIR)/gui"
	cp -R -P gui/lib gui/images "$(IMGDIR)/gui/"
endif
ifeq ($(TCL_ORIGIN),bundled)
	sh ../scripts/stage-runtime.sh "$(IMGDIR)/runtime" "$(GUI_ENABLED)"
endif
	@for component in $(if $(filter bundled,$(TOMMATH_ORIGIN)),libtommath) $(if $(filter bundled,$(TOMCRYPT_ORIGIN)),libtomcrypt) $(if $(filter bundled,$(PCRE_ORIGIN)),pcre2) $(if $(filter bundled,$(LZ4_ORIGIN)),lz4) $(if $(filter bundled,$(ZLIB_ORIGIN)),zlib); do \
	    mkdir -p "$(IMGDIR)/licenses"; \
	    version=$$(awk -F '|' -v n="$$component" '$$1==n {print $$2}' ../vendor/sources.lock); \
	    cp -R -P "../build/deps/$$component-$$version/licenses/$$component" "$(IMGDIR)/licenses/" || exit 1; \
	done
	cp -f $(DATA) "$(IMGDIR)/"
	cp -f $(CONTRIB) "$(IMGDIR)/contrib/"
	$(MAKE) -C ../doc/nested install HTML="$(IMGDIR)/html"
	$(MAKE) -C ../man install BINDIR="$(IMGDIR)"
	chmod -R a+rX "$(IMGDIR)"

image:  ## Build the installer (left in src/utils/bk-*)
	$(MAKE) p
	$(MAKE) _image

_image:
	$(MAKE) installdir
	${MAKE} -Cutils BINDIR=$(IMGDIR) "CC=$(CC)" "BK=$(HERE)/bk$(EXE)" "CFLAGS=$(CFLAGS)" image

endif # legacy image is Unix-only

crankturn: crank.sh remote.sh  ## Run a clean-build + regressions in cluster
	REPO=$(REPO) URL=$(URL) REMOTE=remote.sh LOG=$(LOG) $(SHELL) crank.sh

cranksave: crank.sh remote.sh  ## Run a crankturn but save the built images
	REPO=$(REPO) URL=$(URL) REMOTE=remote.sh LOG=$(LOG) $(SHELL) crank.sh save

crankstatus: crank.sh remote.sh  ## See how the crank is going
	REPO=$(REPO) URL=$(URL) REMOTE=remote.sh LOG=$(LOG) $(SHELL) crank.sh status

crankrelease nightly: $(BK) crank.sh remote.sh  ## Do a BitKeeper release (or nightly build)
	@(TAG=$(shell $(BK) changes -r+ -d:TAG:) ; \
	test x$$TAG = x && { \
		echo Cannot crankrelease with a non-tagged tip ; \
		exit 1 ; \
	} ; \
	case $@ in \
	crankrelease ) \
		TYPE=release; DIR=/home/bk/images/$$TAG; \
		;; \
	nightly ) \
		TYPE=nightly; DIR=/home/bk/images/nightly; \
		HOSTS="$(NIGHTLY_HOSTS)" ; \
		;; \
	esac ; \
	test -d $$DIR || mkdir -p $$DIR ; \
	REPO=$(REPO) URL=$(URL) HOSTS=$$HOSTS REMOTE=remote.sh \
	    LOG=$(LOG) $(SHELL) crank.sh $$TYPE ; \
	$(BK) -R get -qS ../RELEASE-NOTES.md ; \
	cp ../RELEASE-NOTES.md $$DIR ; \
	SAVED_WD=$(shell pwd) ; \
	cd $$DIR && chmod +rx bk-* >/dev/null 2>&1 ; \
	rm -f MD5SUMS ; \
	md5sum bk-* >> MD5SUMS ; \
	echo "Your images are in $$DIR" ; \
	case $@  in  \
	crankrelease ) \
	     	echo "Run './mkrelease $$TAG' to release this version of bk."; \
		;; \
	nightly ) \
#		cd $$SAVED_WD ; \
#		./mkupgrades --nightly $$TAG ; \
		;; \
	esac)

crankclean: crank.sh remote.sh
	REPO=$(REPO) URL=$(URL) REMOTE=remote.sh LOG=$(LOG) $(SHELL) crank.sh clean

# This target assumes a bk repository
.PHONY: src-tar
src-tar: $(BK) version ## build tar.gz image for the current tree
ifeq (false,$(INREPO))
	$(error This target only works in a BK source repository)
else
	$(Q)-mkdir -p tmp/src
	$(Q)(DIR=bk-$(shell $(BK) version -s) ; \
	     TAR="$$DIR".tar.gz ; \
	     echo "Creating $$TAR in tmp/src..." ; \
	     cd tmp/src ; \
	     rm -rf "$$DIR" ; \
	     ../../bk export -tplain -kwr+ -sdefault "$$DIR" ; \
	     cat ../../version > "$$DIR/src/bkvers.txt" ; \
	     tar -czf "$$TAR" "$$DIR" ; \
	     rm -rf "$$DIR" ; \
	     echo Done ; \
	)
endif

# only depend on conf.mk.local if it exists
ifneq ($(BK_NATIVE_WINDOWS),)
BK_WINDOWS_CC ?= $(BUILD_CC)
conf.mk: ../scripts/windows-config.tcl
	"$(BUILD_TCLSH)" ../scripts/windows-config.tcl "$(BK_WINDOWS_CC)" "$(BK_WINDOWS_DEPS)" "$@" "$(BK_WINDOWS_RC)"
else
conf.mk: mkconf.sh $(wildcard conf.mk.local ../build/config.env)
	sh mkconf.sh > $@ || { $(RM) $@; false; }
endif

tclsh.o: windows-runtime-select.h

%.o: %.c
	$(if $(Q),@echo CC $<,)
	$(Q)$(CC) $(CFLAGS) $(CPPFLAGS) -c $< -o $@

port/startmenu.o: port/startmenu.c $(HDRS)
	$(if $(Q),@echo CC $<,)
	$(Q)$(CC) $(CFLAGS) -fno-strict-aliasing $(CPPFLAGS) -c $< -o $@

depend: $(SRCS)
	$(CC) -MM -MG -D_DEPEND $(SRCS) > depends

# for system.h we need to actually run libc's makefile because it includes
# calculated header files
libc/system.h: cmd.h FORCE
	$(MAKE) -C libc system.h

libc/libc.a: libc/system.h

sccs.h: PCRE
.PHONY: PCRE
PCRE:
	@echo "Using $(PCRE_ORIGIN) PCRE2"

$(OBJ) bk.o: $(HDRS) conf.mk $(wildcard ../build/config.mk)

# One interpreter writes both files. Serialize generation in parallel builds.
cmd.h: cmd.tcl bk.sh $(filter bkd_%,$(SRCS)) ../scripts/run-generator.tcl
	$(if $(Q),@echo Building $@,)
	$(Q)"$(BUILD_TCLSH)" ../scripts/run-generator.tcl cmd "$(CURDIR)"

cmd.c: cmd.h
	$(Q)"$(BUILD_TCLSH)" ../scripts/run-generator.tcl cmd-if-missing "$(CURDIR)"

# This parses slib.c and extracts the meta-data keywords expanded
# by kw2val() and generates the lookup table directly in Tcl.
slib.o:	kw2val_lookup.c
kw2val_lookup.c: slib.c kw2val.tcl ../scripts/run-generator.tcl
	$(if $(Q),@echo Building $@,)
	$(Q)"$(BUILD_TCLSH)" ../scripts/run-generator.tcl kw "$(CURDIR)"

check-syntax:
	$(CC) $(CFLAGS) $(CPPFLAGS) -c -S ${CHK_SOURCES} -o /dev/null

# print a make variable  'make print-REPO'
#   http://www.cmcrossroads.com/article/printing-value-makefile-variable
print-%:
	@echo $* = \"$($*)\"

.PHONY: help

help:
	@grep -E -h '^[-a-zA-Z_\ ]+:.*?## .*$$' $(MAKEFILE_LIST) | sort | awk 'BEGIN {FS = ":.*?## "}; {printf "\033[36m%-30s\033[0m %s\n", $$1, $$2}'
	@echo Suggested: make -j12 image


# Verify native code/data generators before the target executable exists.
.PHONY: native-tools
native-tools: cmd.h cmd.c kw2val_lookup.c version bkhelp.txt GUI
