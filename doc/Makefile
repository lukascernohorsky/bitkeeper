# bk_refcard.tr needs groff version 1.15 or later, earlier version
# does not work.  

# For win32, WIN32_GS_PATH should points to the install directory of Ghost Script
WIN32_GS_PATH=/cygdrive/c/gs/gs7.00

.SCCS_GET:
	$(Q)$(BK) get -q $@

all: bk_refcard.ps bk_refcard.pdf

ps: bk_refcard.ps

pdf: bk_refcard.pdf

ifndef DOC_SRCDIR
DOC_SRCDIR := $(abspath $(dir $(lastword $(MAKEFILE_LIST))))
endif
include $(DOC_SRCDIR)/../src/host.mk
.DELETE_ON_ERROR:

bk_refcard.ps: $(DOC_SRCDIR)/bk_refcard.tr $(DOC_SRCDIR)/flip.tcl
	(cd "$(DOC_SRCDIR)" && groff -P-g -P-l bk_refcard.tr) > $@.tmp
	"$(BUILD_TCLSH)" "$(DOC_SRCDIR)/flip.tcl" < $@.tmp > $@
	$(RM) $@.tmp

bk_refcard.pdf: bk_refcard.ps $(DOC_SRCDIR)/bk_refcard.pdf.preformatted
	if command -v ps2pdf >/dev/null 2>&1; then \
		if [ -n "$SOURCE_DATE_EPOCH" ]; then \
			ps2pdf -dOmitInfoDate -dOmitID -dOmitXMP $< $@; \
		else \
			ps2pdf $< $@; \
		fi; \
	else \
		cp "$(DOC_SRCDIR)/bk_refcard.pdf.preformatted" $@; \
	fi

gv: bk_refcard.tr
	groff -P-g -P-l bk_refcard.tr > bk_refcard.ps
	gv -geom +1+1 bk_refcard.ps

g: bk_refcard.tr
	g groff -P-g -P-l bk_refcard.tr

.PHONY: clean
clean:
	$(if $(Q),@echo Cleaning doc,)
	$(Q)rm -f *.ps PS PDF *.pdf www/nested.html

clobber: clean
	-$(BK) clean
