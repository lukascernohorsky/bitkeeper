# Copyright 2006-2007,2012-2013,2016 BitMover, Inc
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

string.fake:
	$(MAKE) -C.. string

STRING_OBJS = $(patsubst %,string/%, \
	memmem.o strcasestr.o strndup.o strsep.o \
	strcnt.o trim.o)

STRING_HDRS = string/str.cfg string/local_string.h

string: $(STRING_OBJS)

string/str.cfg: $(LIBC_SRCDIR)/string/mk_str_cfg.tcl $(LIBC_SRCDIR)/string/local_string.h
	$(Q)mkdir -p string
	$(Q)cd string && CC="$(CC)" "$(BUILD_TCLSH)" "$(LIBC_SRCDIR)/string/mk_str_cfg.tcl" "$(LIBC_SRCDIR)/string"

JUNK += string/str.cfg
