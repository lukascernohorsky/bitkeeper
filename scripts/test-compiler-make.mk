# SPDX-License-Identifier: Apache-2.0
.DEFAULT_GOAL := compiler-check
include src/host.mk
include src/compiler.mk

ifeq ($(strip $(GCC_MAJOR_REV)),)
$(error Compiler version probe returned no major version)
endif
ifneq ($(strip $(EXPECT_MAJOR)),)
ifneq ($(GCC_MAJOR_REV),$(EXPECT_MAJOR))
$(error Major version: expected $(EXPECT_MAJOR), got $(GCC_MAJOR_REV))
endif
endif
ifneq ($(strip $(EXPECT_MINOR)),)
ifneq ($(GCC_MINOR_REV),$(EXPECT_MINOR))
$(error Minor version: expected $(EXPECT_MINOR), got $(GCC_MINOR_REV))
endif
endif
ifneq ($(BK_TARGET_OS),$(EXPECT_TARGET))
$(error Target OS: expected $(EXPECT_TARGET), got $(BK_TARGET_OS))
endif
ifneq ($(strip $(filter-out $(WARNINGS),$(EXPECT_FLAGS))),)
$(error Missing expected warning flags: $(filter-out $(WARNINGS),$(EXPECT_FLAGS)))
endif
ifneq ($(strip $(filter $(REJECT_FLAGS),$(WARNINGS))),)
$(error Unexpected warning flags: $(filter $(REJECT_FLAGS),$(WARNINGS)))
endif
ifneq ($(strip $(XLIBS)),$(EXPECT_LIBS))
$(error Unexpected system libraries: $(XLIBS))
endif
ifneq ($(strip $(G)),$(EXPECT_G))
$(error Unexpected platform flags: $(G))
endif
.PHONY: compiler-check
compiler-check: ;
