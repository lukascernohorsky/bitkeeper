# SPDX-License-Identifier: Apache-2.0
# Run from the repository root; no target or shell is needed for host-check.
.DEFAULT_GOAL := host-check
include src/host.mk

ifneq ($(BK_HOST_OS),$(EXPECT_HOST))
$(error Expected host $(EXPECT_HOST), got $(BK_HOST_OS); MAKE_HOST=$(MAKE_HOST))
endif
ifneq ($(BK_WINDOWS),$(EXPECT_WINDOWS))
$(error Unexpected Windows classification: $(BK_WINDOWS))
endif
ifneq ($(BK_NATIVE_WINDOWS),$(EXPECT_NATIVE))
$(error Unexpected native Windows classification: $(BK_NATIVE_WINDOWS))
endif
ifneq ($(TCLSH),$(EXPECT_TCLSH))
$(error Unexpected Tcl selection: $(TCLSH))
endif
ifneq ($(BUILD_TCLSH),$(EXPECT_BUILD_TCLSH))
$(error Unexpected build Tcl selection: $(BUILD_TCLSH))
endif
ifneq ($(BUILD_CC),$(EXPECT_CC))
$(error Unexpected build compiler: $(BUILD_CC))
endif

.PHONY: host-check probe
host-check: ;
probe: host-check
	"$(BUILD_CC)" -std=c17 -Wall -Wextra -Werror -O2 -static scripts/windows-toolchain-probe.c -o "$(PROBE_EXE)"
