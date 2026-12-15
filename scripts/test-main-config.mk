# SPDX-License-Identifier: Apache-2.0
.DEFAULT_GOAL := config-check
include $(BK_TEST_ROOT)/src/host.mk
include $(BK_TEST_ROOT)/src/main-config.mk
ifneq ($(SYS),$(EXPECT_SYS))
$(error Expected SYS=$(EXPECT_SYS), got $(SYS))
endif
ifneq ($(EXE),$(EXPECT_EXE))
$(error Expected EXE=$(EXPECT_EXE), got $(EXE))
endif
ifneq ($(INSTALL),$(EXPECT_INSTALL))
$(error Expected INSTALL=$(EXPECT_INSTALL), got $(INSTALL))
endif
ifneq ($(BINDIR),$(EXPECT_BINDIR))
$(error Expected BINDIR=$(EXPECT_BINDIR), got $(BINDIR))
endif
ifneq ($(INREPO),$(EXPECT_INREPO))
$(error Expected INREPO=$(EXPECT_INREPO), got $(INREPO))
endif
ifneq ($(HERE),$(CURDIR))
$(error Incorrect HERE: $(HERE))
endif
ifneq ($(ROOT),$(EXPECT_ROOT))
$(error Incorrect ROOT: $(ROOT))
endif
ifneq ($(REPO),$(notdir $(EXPECT_ROOT)))
$(error Incorrect REPO: $(REPO))
endif
.PHONY: config-check clean
config-check clean: ;
