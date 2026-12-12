# Generate nested documentation in the working directory when out-of-tree.
ifndef NESTED_SRCDIR
NESTED_SRCDIR := $(abspath $(dir $(lastword $(MAKEFILE_LIST))))
endif
include $(NESTED_SRCDIR)/../../src/host.mk
HTML ?= html
ifeq ($(CURDIR),$(NESTED_SRCDIR))
NESTED_HTML := ../www/nested.html
else
NESTED_HTML := nested.html
endif
.DEFAULT_GOAL := all
.DELETE_ON_ERROR:
.PHONY: all install clean
all: $(NESTED_HTML)

$(NESTED_HTML): $(NESTED_SRCDIR)/nested.doc $(NESTED_SRCDIR)/../www/template.html $(NESTED_SRCDIR)/../bin/pod2html.tcl
	(cd "$(NESTED_SRCDIR)" && "$(BUILD_TCLSH)" ../bin/pod2html.tcl \
		--title="BitKeeper Nested Overview" \
		--template=../www/template.html -- nested.doc) > "$@.tmp"
	mv "$@.tmp" "$@"

install: $(NESTED_HTML)
	mkdir -p "$(HTML)/images"
	cp "$(NESTED_SRCDIR)"/../www/images/*.gif "$(NESTED_SRCDIR)"/../www/images/*.jpg "$(HTML)/images"
	cp "$(NESTED_HTML)" "$(HTML)/"

clean:
	$(RM) "$(NESTED_HTML)" "$(NESTED_HTML).tmp"
