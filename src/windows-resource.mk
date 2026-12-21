# SPDX-License-Identifier: Apache-2.0
# Resource file references the original icon relative to src/.
# Use a single executable path; native recipes do not require a POSIX shell.
BK_WINDRES ?= windres
bkres.o: win32/data/bk.rc win32/data/bk.ico win32/data/bk.manifest
	$(Q)"$(BK_WINDRES)" -i "$<" -o "$@"
