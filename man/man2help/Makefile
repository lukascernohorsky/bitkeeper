BK = ../../src/bk
include ../../src/host.mk
export BK BK_VERSION_FILE

# Override Solaris make.rules.
.SCCS_GET:
	@$(BK) get -q $@

# Preserve the order of the sections in helptool.
SUM = All Overview Common Repository GUI-tools File Nested Admin Compat Utility

helptxt: summaries

pages: ../bk-macros ../man.tmac man2help.tcl verify-dspecs FORCE
	@if test -d ../../.bk; then $(BK) get -STq ../man1; fi
	$(RM) -- *-1.fmt
	"$(BUILD_TCLSH)" man2help.tcl ../bk-macros bk- ../man1/bk-*.1

helptxt2: pages
	@set -e; cat -- *-1.fmt > helptxt2.tmp; \
	"$(BUILD_TCLSH)" ../../scripts/native-tool.tcl undos < helptxt2.tmp > helptxt2; \
	$(RM) helptxt2.tmp

summaries: helptxt2 ../bk-macros help2sum.tcl FORCE
	@if test -d ../../.bk; then $(BK) get -qS; fi
	$(RM) -- *.done *.summaries
	"$(BUILD_TCLSH)" help2sum.tcl helptxt2
	@for i in $(SUM); do \
		if test -f $$i.done; then cat $$i.done; fi; \
	done > helptxt
	@cat helptxt2 >> helptxt
	@$(RM) helptxt2
	@grep '^help://' helptxt | sort > ALL
	@grep '^help://' helptxt | sort -u > UNIQUE
	@cmp -s ALL UNIQUE || { echo "Not unique"; diff ALL UNIQUE; }

verify-dspecs: ../man1/bk-log.1 verify-dspecs.tcl
	"$(BUILD_TCLSH)" ./verify-dspecs.tcl $<

clean: FORCE
	$(RM) -- *.fmt *.sum* *.roff *.done helptxt* ALL UNIQUE tmp

clobber: clean
	-$(BK) clean

.PHONY: FORCE
FORCE:
