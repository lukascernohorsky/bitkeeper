# Copyright 1999-2000,2012-2013,2016 BitMover, Inc

# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at

#     http://www.apache.org/licenses/LICENSE-2.0

# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.

# Makefile for the regression tests

ifneq ($(strip $(BK_TEST_SOURCE)),)
include $(BK_TEST_SOURCE)/host.mk
else
include ../host.mk
endif

ifneq ($(BK_WINDOWS),)
	EXE=.exe
	TST_DIR?=$(shell if [ -d /r/build ]; then echo R:\\; else echo C:\\; fi)build\test-$(shell bk getuser)
else
	EXE=
	TST_DIR?=$(shell if [ -d /build ]; then echo /build ; else echo /tmp/build; fi)/test-$(shell bk getuser)
endif

BK_ROOT ?= $(abspath ../../)
# The test t.bkd-svc cannot be run in parallel with any other
# tests or it will fail
TESTS ?= $(filter-out %~, $(wildcard t.*))
SERIAL_TESTS = $(filter $(TESTS),t.bkd-svc t.installer t.proxy-win32 t.uniq)
PARALLEL_TESTS = $(filter-out $(SERIAL_TESTS),$(TESTS))

.PHONY: all
all: doit
	+@status=0; \
	if test -z "$(strip $(TESTS))"; then echo "No tests selected" >&2; exit 1; fi; \
	if test -n "$(PARALLEL_TESTS)"; then \
	    $(MAKE) $(addprefix output/OUT.,$(PARALLEL_TESTS)) || status=$$?; \
	fi; \
	for target in $(addprefix output/OUT.,$(SERIAL_TESTS)); do \
	    $(MAKE) "$$target" || status=$$?; \
	done; \
	exit $$status

doit: doit.sh
ifneq ($(strip $(BK_TEST_SOURCE)),)
	sh "$(BK_TEST_SOURCE)/substvars.sh" "$<" > $@.tmp
	chmod +x $@.tmp
	mv $@.tmp $@
else
	cd .. && $(MAKE) t/doit
endif

output/OUT.t.%: t.% ../bk$(EXE) doit
	@mkdir -p output
	@rm -f output/BAD.$<
	@DIR="$(TST_DIR)/p$$$$"; \
	rm -rf "$$DIR"; \
	mkdir -p "$$DIR" || exit; \
	BK_ROOT="$(BK_ROOT)"; \
	export BK_ROOT; \
	if test -n "$$BK_MEMCHECK_DIR"; then \
	    test -d "$$BK_MEMCHECK_DIR" || exit 1; \
	    set -- valgrind --tool=memcheck --trace-children=yes --leak-check=full \
	        --show-leak-kinds=all --errors-for-leak-kinds=definite,indirect,possible \
	        --track-origins=yes --error-exitcode=97 --xml=yes \
	        "--xml-file=$$BK_MEMCHECK_DIR/$<.%p.xml"; \
	else set --; fi; \
	if test -n "$$BK_SANITIZER_LOG_DIR"; then \
	    test -d "$$BK_SANITIZER_LOG_DIR" || exit 1; \
	    ASAN_OPTIONS="$$ASAN_OPTIONS:log_path=$$BK_SANITIZER_LOG_DIR/$<.asan"; \
	    UBSAN_OPTIONS="$$UBSAN_OPTIONS:log_path=$$BK_SANITIZER_LOG_DIR/$<.ubsan"; \
	    export ASAN_OPTIONS UBSAN_OPTIONS; \
	fi; \
	rc=0; \
	"$$@" ../bk time -f'Test $< (%e secs)\n' "$(SHELL)" \
		-c 'exec ./doit -t "$$1" "$$2" > "$$3" 2>&1' sh "$$DIR" "$<" "$@" || rc=$$?; \
	if test -n "$$BK_SANITIZER_LOG_DIR"; then \
	    for report in "$$BK_SANITIZER_LOG_DIR/$<.asan."* "$$BK_SANITIZER_LOG_DIR/$<.ubsan."*; do \
	        if test -s "$$report"; then \
	            printf 'Sanitizer finding captured: %s\n' "$$(basename "$$report")" >> "$@"; \
	            rc=1; \
	        fi; \
	    done; \
	fi; \
	if test "$$rc" -eq 0; then	rm -rf "$$DIR"; \
	else	printf 'failure of %s in %s\n' "$$PWD/$<" "$$DIR" >> "$@"; \
		cat "$@"; \
		cp "$@" "$$DIR"; \
		mv "$@" "output/BAD.$<"; \
		false; \
	fi

# delete any stale regression areas
clean:
	@rm -rf output
	@test ! -d "$(TST_DIR)" || chmod -R +w "$(TST_DIR)" || :
	@for dir in "$(TST_DIR)"/p[0-9]*[0-9]; do \
	    test -d "$$dir" || continue; \
	    find "$$dir" -prune -type d -ctime +1 -exec rm -rf {} + || :; \
	done

clobber: clean
	bk clean

