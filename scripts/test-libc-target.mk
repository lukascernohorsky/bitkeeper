# SPDX-License-Identifier: Apache-2.0
include src/libc/target.mk
ifneq ($(LIBC_WINDOWS),$(EXPECT_WINDOWS))
$(error unexpected target classification $(LIBC_WINDOWS))
endif
ifneq ($(EXE),$(EXPECT_EXE))
$(error unexpected executable suffix $(EXE))
endif
ifneq ($(EXPECT_AR),)
ifneq ($(AR),$(EXPECT_AR))
$(error unexpected archiver $(AR))
endif
endif
ifneq ($(EXPECT_RANLIB),)
ifneq ($(RANLIB),$(EXPECT_RANLIB))
$(error unexpected ranlib $(RANLIB))
endif
endif
include src/libc/stdio/Makefile
ifneq ($(filter stdio/mkstemp.o,$(STDIO_OBJS)),$(if $(EXPECT_WINDOWS),,stdio/mkstemp.o))
$(error wrong mkstemp implementation for target $(BK_TARGET_OS))
endif
ifneq ($(filter stdio/gettemp.o stdio/mkdtemp.o,$(STDIO_OBJS)),stdio/gettemp.o stdio/mkdtemp.o)
$(error missing temporary directory support)
endif
.DEFAULT_GOAL := check
.PHONY: check
check:
