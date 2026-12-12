# Copyright 2008-2009,2016 BitMover, Inc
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

fslayer.fake:
	$(MAKE) -C.. fslayer

fslayer/fslayer.makefile: $(LIBC_SRCDIR)/fslayer/gen_fslayer.tcl $(LIBC_SRCDIR)/fslayer/win_remap.h
	mkdir -p fslayer
	cd fslayer && "$(BUILD_TCLSH)" "$(LIBC_SRCDIR)/fslayer/gen_fslayer.tcl" .

.PHONY: fslayer.fake

include fslayer/fslayer.makefile

# Recover the entire generated set if an individual file was removed.
FSLAYER_GENERATED := $(FSLAYER_HDRS) $(FSLAYER_OBJS:.o=.c)
ifneq ($(strip $(filter-out $(wildcard $(FSLAYER_GENERATED)),$(FSLAYER_GENERATED))),)
.PHONY: fslayer-regenerate
fslayer/fslayer.makefile: fslayer-regenerate
endif
