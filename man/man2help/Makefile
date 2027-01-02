ifndef HELP_SRCDIR
HELP_SRCDIR := $(abspath $(dir $(lastword $(MAKEFILE_LIST))))
endif
MAN_SRCDIR := $(abspath $(HELP_SRCDIR)/..)
BK = $(MAN_SRCDIR)/../src/bk
include $(MAN_SRCDIR)/../src/host.mk
ifeq ($(CURDIR),$(HELP_SRCDIR))
HELP_MACRO_FILE := ../bkver-macro
HELP_INCLUDE := ..
LEGACY_GET := $(call bk_legacy_source,../..)
else
HELP_MACRO_FILE := bkver-macro
HELP_INCLUDE := $(MAN_SRCDIR)
endif
export BK BK_VERSION_FILE HELP_MACRO_FILE HELP_INCLUDE
.DEFAULT_GOAL := helptxt
.DELETE_ON_ERROR:

# Override Solaris make.rules.
.SCCS_GET:
	@$(BK) get -q $@

# Preserve the order of the sections in helptool.
SUM = All Overview Common Repository GUI-tools File Nested Admin Compat Utility

helptxt: summaries

pages: $(MAN_SRCDIR)/bk-macros $(MAN_SRCDIR)/man.tmac $(HELP_SRCDIR)/man2help.tcl verify-dspecs FORCE
	@if test -n "$(LEGACY_GET)"; then $(BK) get -STq ../man1; fi
	$(RM) -- *-1.fmt
	"$(BUILD_TCLSH)" "$(HELP_SRCDIR)/man2help.tcl" "$(MAN_SRCDIR)/bk-macros" bk- "$(MAN_SRCDIR)"/man1/bk-*.1

helptxt2: pages
	@set -e; cat -- *-1.fmt > helptxt2.tmp; \
	"$(BUILD_TCLSH)" "$(MAN_SRCDIR)/../scripts/native-tool.tcl" undos < helptxt2.tmp > helptxt2; \
	$(RM) helptxt2.tmp

summaries: helptxt2 $(MAN_SRCDIR)/bk-macros $(HELP_SRCDIR)/help2sum.tcl FORCE
	@if test -n "$(LEGACY_GET)"; then $(BK) get -qS; fi
	$(RM) -- *.done *.summaries
	"$(BUILD_TCLSH)" "$(HELP_SRCDIR)/help2sum.tcl" helptxt2
	@for i in $(SUM); do \
		if test -f $$i.done; then cat $$i.done; fi; \
	done > helptxt
	@cat helptxt2 >> helptxt
	@$(RM) helptxt2
	@grep '^help://' helptxt | sort > ALL
	@grep '^help://' helptxt | sort -u > UNIQUE
	@cmp -s ALL UNIQUE || { echo "Not unique"; diff ALL UNIQUE; }

verify-dspecs: $(MAN_SRCDIR)/man1/bk-log.1 $(HELP_SRCDIR)/verify-dspecs.tcl
	"$(BUILD_TCLSH)" "$(HELP_SRCDIR)/verify-dspecs.tcl" "$<"

clean: FORCE
	$(RM) -- *.fmt *.sum* *.roff *.done helptxt* ALL UNIQUE tmp bkver-macro

clobber: clean
	-$(BK) clean

.PHONY: FORCE
FORCE:
