# SPDX-License-Identifier: Apache-2.0
# Use the same generated configuration as the parent native Windows build.
ifneq ($(CURDIR),$(LIBC_SRCDIR))
ifeq ($(strip $(LIBC_CONFIG)),)
$(error Set LIBC_CONFIG to src/conf.mk from a configured build)
endif
include $(LIBC_CONFIG)
vpath %.c $(LIBC_SRCDIR)
else ifneq ($(BK_NATIVE_WINDOWS),)
ifneq ($(MAKECMDGOALS),clean)
include ../conf.mk
endif
endif
