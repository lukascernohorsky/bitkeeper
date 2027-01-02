# GNU Make frontend. The legacy src/Makefile is still available.
.DEFAULT_GOAL := all
-include build/config.mk
COMPONENTS ?=
DESTDIR ?=
COMPAT_LINKS ?= yes
.PHONY: all install prepare-install install-prepared clean check-config fetch-deps check-deps extract-deps build-deps config-summary
check-config:
	@test -f build/config.mk || { echo 'Run ./configure first.' >&2; exit 1; }
all: check-config
	+$(MAKE) -C src all
prepare-install: check-config
	+$(MAKE) -C src installdir
install: prepare-install
install-prepared: check-config
# Both entrypoints use the same validated installer; install-prepared never
# runs a generator, compiler or staged executable (for packaging fakeroot).
install install-prepared:
	@test -x "$(CURDIR)/src/tmp/bitkeeper/bk" && test -s "$(CURDIR)/src/tmp/bitkeeper/bkhelp.txt"
ifeq ($(GUI_ENABLED),yes)
	@test -s "$(CURDIR)/src/tmp/bitkeeper/gui/images/bklogo.gif" && test -s "$(CURDIR)/src/tmp/bitkeeper/gui/lib/citool"
endif
	sh scripts/install.sh "$(CURDIR)/src/tmp/bitkeeper" "$(DESTDIR)" "$(BINDIR)" "$(BKDIR)" "$(DATADIR)" "$(MANDIR)" "$(DOCDIR)" "$(COMPAT_LINKS)"
clean:
	+$(MAKE) -C src clean
fetch-deps:
	sh scripts/vendor.sh fetch $(COMPONENTS)
check-deps:
	sh scripts/vendor.sh check $(COMPONENTS)
extract-deps:
	sh scripts/vendor.sh extract $(COMPONENTS)
build-deps:
	+MAKE="$(MAKE)" sh scripts/build-deps.sh $(COMPONENTS)
config-summary: check-config
	@cat build/config.mk
	@grep -E '^([A-Z0-9_]+_ORIGIN|LEGACY_DIGEST_PROVIDER)=' src/conf.mk

.PHONY: dist dist-core dist-full test-build update-dep
dist: dist-core
dist-core:
	sh scripts/dist.sh core
dist-full:
	sh scripts/dist.sh full
test-build:
	sh scripts/test-build.sh

.PHONY: test-manpages
test-manpages:
	sh scripts/test-manpage-rendering.sh
update-dep:
	sh scripts/update-deps.sh "$(NAME)" "$(VERSION)" "$(ARCHIVE)" "$(SHA256)" "$(URL)"

.PHONY: package-deb package-deb-source package-pkg
package-deb-source:
	sh scripts/package-deb-source.sh
package-deb:
	+sh scripts/package-deb.sh
package-pkg:
	+sh scripts/package-pkg.sh

# Without TESTS, run the complete historical CLI regression suite.
REGRESSION_JOBS ?= 2
TESTS ?=
.PHONY: test-regression
test-regression:
	@test "$(BK_CROSS)" != yes || { echo 'Run regression tests on the target system.' >&2; exit 1; }
	sh scripts/check-freebsd-test-release.sh --if-freebsd
	+$(MAKE) all
	+cd src/t && MAKE="$(MAKE)" ./doit -i -j$(REGRESSION_JOBS) -t "$(CURDIR)/build/regression-full" $(TESTS)

.PHONY: native-tools
native-tools: check-config
	+$(MAKE) -C src native-tools
