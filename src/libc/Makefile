TCLSH ?= tclsh

# Copyright 2004-2010,2015-2016 BitMover, Inc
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

ifndef LIBC_SRCDIR
LIBC_SRCDIR := $(abspath $(dir $(lastword $(MAKEFILE_LIST))))
endif
include $(LIBC_SRCDIR)/../host.mk
.DEFAULT_GOAL := all
.DELETE_ON_ERROR:
include $(LIBC_SRCDIR)/config.mk

include $(LIBC_SRCDIR)/target.mk
all: libc.a mtst$(EXE)

include $(LIBC_SRCDIR)/fslayer/Makefile
include $(LIBC_SRCDIR)/hash/Makefile
include $(LIBC_SRCDIR)/mdbm/Makefile
include $(LIBC_SRCDIR)/string/Makefile
include $(LIBC_SRCDIR)/stdio/Makefile
include $(LIBC_SRCDIR)/tcp/Makefile
include $(LIBC_SRCDIR)/udp/Makefile
include $(LIBC_SRCDIR)/utils/Makefile
ifneq ($(LIBC_WINDOWS),)
include $(LIBC_SRCDIR)/win32/Makefile
XCPPFLAGS=-Wno-redundant-decls
endif

OBJS = $(FSLAYER_OBJS) $(HASH_OBJS) $(MDBM_OBJS) \
	$(STRING_OBJS) $(STDIO_OBJS) \
	$(TCP_OBJS) $(UDP_OBJS) $(UTILS_OBJS) $(WIN32_OBJS)
SRCS = $(OBJS:%.o=%.c)
HDRS = $(FSLAYER_HDRS) $(HASH_HDRS) $(MDBM_HDRS) \
	$(STRING_HDRS) $(STDIO_HDRS) \
	$(TCP_HDRS) $(UDP_HDRS) $(UTILS_HDRS) $(WIN32_HDRS)

CC ?= gcc
CFLAGS ?= -fno-builtin -g -O2 -Wall -Wno-parentheses -Wno-char-subscripts -Wno-format-y2k -Wstrict-prototypes -Wchar-subscripts -Wredundant-decls -Wextra -Wno-sign-compare -Wno-unused-parameter -Wdeclaration-after-statement -Wmissing-prototypes
ifeq ($(CURDIR),$(LIBC_SRCDIR))
LIBC_INCLUDES = -I.
LIBC_HEADERS = $(HDRS)
LIBC_CONFIG_DEPS = $(wildcard ../conf.mk ../../build/config.mk)
else
LIBC_INCLUDES = -I. -I$(LIBC_SRCDIR) -I$(LIBC_SRCDIR)/fslayer
GENERATED_HEADERS = $(FSLAYER_HDRS) string/str.cfg
LIBC_HEADERS = $(GENERATED_HEADERS) $(addprefix $(LIBC_SRCDIR)/,$(filter-out $(GENERATED_HEADERS),$(HDRS)))
LIBC_CONFIG_DEPS = $(LIBC_CONFIG) $(wildcard $(BK_CONFIG_FILE))
endif
override CPPFLAGS += $(LIBC_INCLUDES) $(LZ4_CPPFLAGS) $(ZLIB_CPPFLAGS)
AR ?= ar
ARFLAGS = rc
RANLIB ?= ranlib

LIBC_FILE_TOOL = "$(BUILD_TCLSH)" "$(LIBC_SRCDIR)/../../scripts/build-files.tcl"

# no make depends
$(OBJS) mdbm/mtst.o: $(LIBC_HEADERS) $(LIBC_CONFIG_DEPS)
string/str.cfg: $(LIBC_CONFIG_DEPS)

libc.a: $(OBJS)
	$(if $(Q),@echo AR libc.a,)
	$(Q)$(LIBC_FILE_TOOL) delete "$@"
	$(Q)$(AR) $(ARFLAGS) $@ $(OBJS)
ifneq ($(BK_NATIVE_WINDOWS),)
	$(Q)$(RANLIB) $@
else
	-$(Q) ($(RANLIB) $@ || true) >/dev/null 2>&1
endif

mtst$(EXE): mdbm/mtst.o libc.a
	$(Q)$(CC) $(LDFLAGS) -o $@ $^ $(LZ4_LDFLAGS) $(ZLIB_LDFLAGS) $(XLIBS)

.PHONY: clean
clean:
	$(if $(Q),@echo Cleaning libc,)
	$(Q)$(LIBC_FILE_TOOL) delete $(OBJS) libc.a tags.local mtst$(EXE) mdbm/mtst.o $(JUNK)

.PHONY: clobber
clobber: clean
	-bk -r. clean

.PHONY: srcs
srcs: $(SRCS) $(LIBC_HEADERS)

# touch system.h when any other headers change
# a fake way to make bk's Makefile have the right dependancies
ifeq ($(CURDIR),$(LIBC_SRCDIR))
system.h: $(filter-out system.h,$(HDRS))
ifneq ($(BK_NATIVE_WINDOWS),)
	$(if $(call bk_legacy_source,../..),$(error Native Windows requires a materialized plain or Git source tree))
	$(Q)$(LIBC_FILE_TOOL) touch "$@"
else
	@if test ! -f "$@" || test ! -s "$@"; then \
	    if test -n "$(call bk_legacy_source,../..)" && command -v "$(if $(strip $(INSTALLED_BK)),$(INSTALLED_BK),bk)" >/dev/null 2>&1; then \
	        "$(if $(strip $(INSTALLED_BK)),$(INSTALLED_BK),bk)" get -qS "$@" || exit $$?; \
	    fi; \
	    { test -f "$@" && test -s "$@"; } || { printf '%s\n' 'Missing materialized libc/system.h; restore the source checkout (legacy BK-only checkouts need an installed bk).' >&2; exit 1; }; \
	fi
	touch "$@"
endif
else
# The external object build must not touch the tracked system.h.
.PHONY: system.h
system.h: $(GENERATED_HEADERS)
endif

tags.local: $(SRCS) $(HDRS)
	cd ..;\
	ctags -f libc/$@ --file-tags=yes --c-types=d+f+s+t \
		$(patsubst %,libc/%,$^)
%.o: %.c
	$(if $(Q),@echo CC libc/$<,)
	$(Q)$(LIBC_FILE_TOOL) mkdir "$(@D)"
	$(Q)$(CC) $(CFLAGS) $(XCPPFLAGS) $(CPPFLAGS) -c "$<" -o "$@"
