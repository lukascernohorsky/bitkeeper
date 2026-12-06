# The shell need only provide POSIX sh syntax. Classify the host using uname.
BK_HOST_OS ?= $(shell uname -s)
BK_WINDOWS := $(filter MSYS% MINGW% CYGWIN%,$(BK_HOST_OS))

ifndef TCLSH
TCLSH := $(shell command -v tclsh || command -v tclsh8.6 || command -v tclsh9.0)
endif
