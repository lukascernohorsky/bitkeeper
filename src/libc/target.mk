# SPDX-License-Identifier: Apache-2.0
# Target platform is independent of the host running GNU make.
BK_TARGET_OS ?= $(BK_HOST_OS)
LIBC_WINDOWS := $(filter Windows_NT MSYS% MINGW% CYGWIN%,$(BK_TARGET_OS))
ifneq ($(LIBC_WINDOWS),)
override CPPFLAGS += -D_FILE_OFFSET_BITS=64
XLIBS = -lws2_32
EXE = .exe
# Use standalone LLVM tools for native Windows unless explicitly configured.
ifneq ($(BK_NATIVE_WINDOWS),)
ifneq ($(filter default undefined,$(origin AR)),)
AR := llvm-ar
endif
ifneq ($(filter default undefined,$(origin RANLIB)),)
RANLIB := llvm-ranlib
endif
endif
endif
