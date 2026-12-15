# Copyright 2000-2010,2015-2016 BitMover, Inc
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

all: svcmgr msys populate
	$(MAKE) -C pub/winctl

.PHONY: clean
include ../host.mk

ifneq ($(BK_WINDOWS),)
clean:
	for sub in svcmgr pub/blat pub/winctl; \
	do	$(MAKE) -C $$sub clean; \
	done
else
clean:
endif

clobber: clean
	-bk -r. clean
FORCE:

svcmgr: FORCE
	$(MAKE) -C svcmgr

blat: FORCE
	$(MAKE) -C pub/blat

# Transitional local staging only. Do not fetch or rebuild historical MSYS.
MSYSBIN = ../gnu
msys: stage-msys.tcl msys-files.txt FORCE
	"$(BUILD_TCLSH)" stage-msys.tcl msys "$(MSYSBIN)" msys-files.txt

# Require a complete local source tree; no implicit VCS or network access.
populate: FORCE
	"$(BUILD_TCLSH)" stage-dll.tcl dll

install: all blat data/bk.ico
	@if [ X$(BINDIR) = X ]; then echo Must set BINDIR; exit 1; fi
	cp -f svcmgr/svcmgr.exe $(BINDIR)/svcmgr.exe
	cp -f data/bk.ico $(BINDIR)/bk.ico
	"$(BUILD_TCLSH)" stage-dll.tcl dll "$(BINDIR)"
	$(MAKE) -C pub/blat BINDIR="$(BINDIR)" install
	$(MAKE) -C pub/winctl BINDIR="$(BINDIR)" install
	$(MAKE) MSYSBIN="$(BINDIR)/gnu" msys	
