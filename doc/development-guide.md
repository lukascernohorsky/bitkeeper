# BitKeeper development guide

This guide describes the configured build frontend on the stable branch. For platform prerequisites see [installation](installation-guide.md); for detailed historical validation see [build portability](build-portability.md). GNU make is required: substitute gmake for make on FreeBSD.

## Source and build layout

| Path | Responsibility |
| --- | --- |
| configure | POSIX shell configuration and dependency probes |
| Makefile | Configured build, staging, packaging and test frontend |
| src/ | Core C implementation and legacy build rules |
| src/libc/ | Internal portability library |
| src/gui/ | Tcl/Tk graphical tools and generated GUI assets |
| src/t/ | Regression scenarios and harness |
| scripts/ | Build, dependency, packaging and platform helpers |
| vendor/sources.lock | Pinned upstream archive inventory |
| packaging/ | Debian and FreeBSD reference recipes |
| doc/ and man/ | Reference documentation and help sources |

## Choose a build layout

For ordinary local development, configure in the checkout:

```sh
./configure --with-deps=system
make -j4
make config-summary
```

For isolated builds of working sources, choose an empty object directory outside the source tree, with an existing parent:

```sh
./configure --objectdir=/tmp/bk-dev-objects --with-deps=system
make -C /tmp/bk-dev-objects -j4
make -C /tmp/bk-dev-objects install DESTDIR=/tmp/bk-dev-stage
```

Use a fresh object directory when changing compiler, target or dependency mode. The alternative --builddir option copies committed Git sources into a separate directory; it deliberately excludes uncommitted changes. Packaging likewise builds committed sources, so do not use package output to validate uncommitted patches.

The configured frontend separates the native generators from target compilation. BUILD_CC and BUILD_TCLSH run on the build machine; target executables must not run during cross configuration or compilation. The `native-tools` target generates command tables, version, help and GUI scripts without linking or executing target bk. After configuring the build, run:

```sh
make native-tools
# Or, for an already configured object directory:
make -C /tmp/bk-dev-objects native-tools
```

This is a generator-stage check, not a complete target build.

## Dependencies

Prefer system libraries with distribution security updates. The configure modes are:

- auto: prefer compatible system providers, fall back to verified local archives.
- system: require compatible system providers.
- bundled: use pinned private providers.

Use `make config-summary` to record selected providers. Tcl/Tk 8.6+ is accepted by the native Tcl startup probe; private Tcl/Tk uses the pinned matching 9.1.0 pair. Native configure prefers a series-matched Wish, then generic Wish, but does not execute its GUI during the probe. For a known system pair, set `TCLSH` and `WISH` to the actual versioned executables when running `./configure --with-deps=system`; do not retain explicit overrides for private Tcl/Tk. Always run the GUI test. A CLI-only build disables GUI with `--disable-gui` but still needs native Tcl generators. On X11, install the platform X11/Xft and HarfBuzz development prerequisites described in the installation guide before building private Tk.

```sh
make fetch-deps
make check-deps
./configure --with-deps=bundled
make -j4
```

Only explicit fetching requests network access. For read-only source builds, populate the archive cache first or set BK_VENDOR_ARCHIVES to an absolute cache directory. Each object build maintains separate dependency work trees. Do not edit extracted upstream sources. Review upstream releases, hashes, security implications and notices before changing vendor/sources.lock; keep dependency updates in dedicated commits. See [vendor policy](../vendor/README.md).

## Cross compilation

Documented configurations include Linux AMD64 to ARM64 and Linux to FreeBSD 15.2 AMD64 (new qualification pending). Use --host for the target compiler triplet and --with-sysroot where appropriate. --build must match BUILD_CC -dumpmachine. Target pkg-config metadata must describe target libraries; ambient host PKG_CONFIG_PATH is cleared. TARGET_TCLSH and TARGET_WISH name target commands, not native generators.

Example Linux-to-FreeBSD configuration, with Clang/LLD and a prepared FreeBSD 15.2-RELEASE sysroot:

```sh
make fetch-deps COMPONENTS="libtommath libtomcrypt pcre2 lz4 zlib"
./configure --objectdir=/tmp/bk-freebsd \
    --host=x86_64-unknown-freebsd15.2 --with-sysroot=/opt/freebsd15.2-sysroot \
    --with-deps=bundled --with-tcl=system --with-tk=system
make -C /tmp/bk-freebsd -j4
```

This example requires target Tcl/Tk and the toolchain prerequisites described in the portability notes. Verify target ABI and run tests on the target OS or a suitable VM. Cross-build success alone does not establish runtime compatibility.

## Tcl migration and focused regression tests

The fork replaced Little with Tcl. The historical commands `bk little` and
`bk little_gui` are absent. The shell function behind `bk L` now invokes
`bk _tclsh` without Little mode. Port Little sources before running them.
Use `bk tclsh` for Tcl scripts. The old `bk-little.1.pfmt` describes the
historical language. The new `git2bk` shell wrapper runs the Tcl converter.

From the repository root, run these checks in separate processes with Tcl
8.6 or newer and tcltest 2. Neither check requires a compiled bk executable.

```sh
tclsh scripts/test-command-compat.tcl
xvfb-run -a tclsh scripts/test-tk-widgets.tcl
```

The first test needs Git history including the upstream commit `0524ffb3f`.
It compares command declarations and generated names. Runtime behavior still
requires the installed regression suite. The second test needs Tk and a
display. On a desktop omit `xvfb-run -a`. It exercises the check-in icon
handler, preview search, the standalone ListBox port and the Setup window.
Setup uses a simulated transaction and leaves the host installation alone.
The current check-in tool uses a direct ttk treeview, independently of ListBox.

## Test workflow

Run as a non-root user. Provide a resolvable fully qualified hostname, localhost SSH and required network utilities; use a disposable test environment.

```sh
make test-build
make test-regression REGRESSION_JOBS=2
# For an independent object build:
make -C /tmp/bk-dev-objects test-regression REGRESSION_JOBS=2
```

The regression frontend accepts `TESTS` to restrict scenarios, passing the named files to `src/t/doit`. For example, `t.triggers` exists in the stable tree:

```sh
make test-regression TESTS=t.triggers REGRESSION_JOBS=2
```

Omit `TESTS` for the complete suite. `test-build` checks build infrastructure; it is not a substitute for the regression suite. The in-tree frontend writes results under build/regression-full. Preserve BAD.t.* artifacts and the full log on failure. Do not remove assertions, skip failing tests or treat infrastructure failures as passes. Compare with a baseline using the same OS, toolchain and test prerequisites.

For installation changes, stage into a fresh DESTDIR and run `scripts/smoke-installed.sh` against the staged public bk path. Example for the default `/usr/local` prefix:

```sh
make install DESTDIR="$PWD/pkgroot"
BK="$PWD/pkgroot/usr/local/bin/bk"
sh scripts/smoke-installed.sh "$BK" cli
# On X11 with Xvfb and xauth installed:
xvfb-run -a sh scripts/smoke-installed.sh "$BK" gui
```

For another configured prefix adjust the staged path. On a working graphical desktop, run the GUI test directly without Xvfb. The GUI test starts the actual Tcl/Tk runtime and exercises GUI repository operations; use it for GUI changes, not for explicit CLI-only builds. For cross builds, execute installed tests on the target architecture in a suitable VM or native system, not on the build host. Windows consumer validation is described in [Windows preview](windows-native-preview.md).

## CI and release review

Review the [Windows toolchain workflow](../.github/workflows/windows-toolchain.yml), other workflow definitions under [`.github/workflows`](../.github/workflows) and the [Actions results](https://github.com/lukascernohorsky/bitkeeper/actions) for the exact revision being reviewed. Historical green runs in the portability audit are evidence for their recorded commits only.

For a build-related change, record the revision, OS, architecture, compiler, dependency mode, Tcl/Tk series, configure arguments, failing or passing tests and relevant CI links. Select the affected native, cross, packaging, reproducibility and regression jobs. Do not claim untested platforms as supported.

For reproducibility, compare builds using identical toolchains and dependencies, fixed SOURCE_DATE_EPOCH and appropriate compiler path mapping. make dist-core exports committed source; make dist-full adds verified upstream archives. Local packages are unsigned reference outputs; consult [packaging policy](../packaging/README.md) before distribution.

## Contribution checklist

- Keep functional changes and unrelated dependency updates separate.
- Explain the problem, implementation and validation in the pull request.
- Update installation or developer documentation when interfaces change.
- Preserve third-party license notices and record unresolved portability limitations.
- Report tests not run explicitly.
