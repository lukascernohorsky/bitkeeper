# Native build separation and cross-compilation audit

The package targets build a separate copy of the committed source archive.
This is isolated native building, not a VPATH build: the original checkout
is not modified by compilation, but the copy is still built in place.
The package builder sets GIT_CEILING_DIRECTORIES so version and repository
detection cannot accidentally discover the parent checkout.

## Remaining work for true out-of-tree builds

- Introduce distinct source, object and generated-data roots. GNU make
  VPATH alone is insufficient: src/Makefile and sub-makes generate files
  directly beside source files, including Tcl-generated headers, command
  tables, documentation and GUI scripts.
- Make source paths explicit in src/, src/libc/, src/gui/, doc/ and man/.
  Make the regression harness consume the built binary and source tests
  from separate paths. Preserve read-only source operation.
- Keep generated conf.mk and object dependencies in the object tree.
  Test two independent configurations simultaneously from a read-only
  source tree.

## Remaining work for cross-compilation

- Distinguish build machine tools (BUILD_CC, BUILD_CFLAGS, native Tcl)
  from target CC, AR, RANLIB, target libraries and target Tcl/Tk.
- src/Makefile runs utils/bk_version, substvars, and the newly linked bk
  during generation; src/version.sh invokes bk repotype, changes and
  gethost; GUI and help generation also depend on a working bk. Replace
  executable target probes with metadata or native helper executables.
- Replace host uname checks in mkconf.sh and host.mk with explicit target
  platform feature probes; use target pkg-config sysroot and preserve
  build-host tool selection. Do not execute target binaries during build.
- Define --build/--host only once both toolchains are supported. Verify
  x86_64 -> aarch64 Linux cross builds and run target smoke tests separately.

Do not advertise cross compilation or VPATH support before these tests pass.
Native ARM64 CI does not constitute cross-compilation testing.

## Implemented native generator separation

BUILD_TCLSH is independently selected and checked by configure, and BUILD_CC
is used by the native platform identifier helper. `make native-tools` builds
the command table, keyword table, version, help and GUI scripts on Git or
plain source trees without linking or executing the target bk. Native Tcl
filters replace bk base64 and bk undos during generation. The original
BitKeeper-checkout path is retained. The complete build is still native-only;
target platform configuration, compiler/sysroot selection and remaining
legacy installer tools require further work.

## Independent native builds

From a Git checkout, `./configure --builddir=/absolute/path --with-deps=system`
creates a clean snapshot of the committed HEAD, copies available pinned source
archives, and configures the new directory. Run GNU make there. The checkout
can remain read-only; each destination must be empty, and generated files
are not shared. Uncommitted edits are intentionally excluded. Release archives
can instead be extracted independently into multiple directories. Snapshot
revision and timestamp are preserved without a Git repository.

This is source-copy isolation, not a VPATH build. Cross-compilation is still
unsupported. Build directories containing arbitrary uncommitted changes or
previous outputs are deliberately not overwritten.

## Initial Linux cross-build interface

Linux GNU AMD64 and ARM64 targets can be selected using `--host` (compiler
triplet) and `--with-deps=system`. `--build` must match `BUILD_CC -dumpmachine`.
The target compiler, archiver and ranlib are selected by triplet unless
explicitly set. Target pkg-config metadata is required; ambient PKG_CONFIG_PATH
is cleared. An optional `--with-sysroot` sets compiler/linker and pkg-config
sysroot flags. `BUILD_TCLSH` is native; `TARGET_TCLSH` and `TARGET_WISH` name
commands expected on the target and are never executed by configure.
Target Tcl/Tk packages are the responsibility of the distributor.
This does not yet support cross-building bundled libraries, arbitrary Unix
platform pairs or legacy self-extracting installers. Cross CI checks target
ELF architecture and executes simple commands via QEMU separately.

## Regression comparison

The first complete branch run (0f6dff7) executed 381 test entries and reported
19 failures. Some were attributable to missing netstat, localhost SSH and
container hostname resolution; several reported leftover RESYNC temporary
files. The baseline workflow builds and runs the original master snapshot
f7d7f15623ee913366df9342fd5aeea5c529ae0a with the same CI prerequisites.
It is triggered when its definition changes. Both regression jobs run under
an explicit child subreaper (tini) to avoid container PID 1 retaining orphan
zombies from the lock tests. These measures do not change assertions or ignore
failures. Compare BAD.t.* artifacts before attributing remaining failures to
the dependency migration.

## Reproducible source archives and build metadata

Core and full archives use Git archive extra-file support (Git 2.29 or
newer), pinned commit time, normalized archive file modes and gzip -n.
CI compares two archives byte for byte. With SOURCE_DATE_EPOCH, generated
bkver.c uses the supplied epoch and a stable build directory; the version
file uses a fixed build identity. The reproducibility workflow additionally
passes compiler file-prefix-map flags and compares two native binary builds
from different directories. This is not a guarantee of byte-identical
packages, generated PDF documentation or builds with different toolchains.

## Private C libraries in Linux cross builds

The five C libraries can now be compiled with the target toolchain from
verified upstream archives. Use --with-deps=bundled --with-tcl=system
--with-tk=system. PCRE2 receives explicit build/host triplets; the other
libraries receive target CC, AR and RANLIB. A toolchain stamp prevents
reusing incompatible private archives. Clean BitKeeper objects when changing
compilers or flags, or use independent build directories. Target Tcl/Tk
cross compilation remains unsupported. CI verifies all five archives and
checks that the final ELF does not dynamically depend on those libraries.

## Native runtime data lookup

The installer records a relative .bk-data-path beside bk. Unix startup
resolves it relative to the real executable, rather than trusting inherited
BK_DATA or a configured absolute path. Existing in-tree and legacy installs
without a descriptor retain their historical layout. BK_BIN continues to
name the executable directory; BK_DATA names the resolved data directory.
Help, commit messages, dspecs, web content and GUI images/scripts use the
data directory. Configure --disable-compat-links (or install with
COMPAT_LINKS=no) to omit individual data symlinks. This remains opt-in until
legacy third-party scripts and older installer commands are audited. CI
stages, relocates and exercises the no-links layout. Windows retains the
legacy layout.

## Experimental private cross runtime

Linux GNU cross configuration can explicitly select bundled Tcl and Tk as a
pair. The native BUILD_TCLSH remains independent. Tcl and Tk are configured
with both triplets; only their core binaries, script libraries and necessary
Tcl headers are built/installed, not optional upstream extension packages.
Target Tcl/Tk are never executed during configure. Runtime toolchain stamps
invalidate a native or different-target cache. The CI private-runtime job
checks ARM64 ELF headers and initializes the staged interpreters explicitly
with QEMU and Xvfb after compilation. System X11/HarfBuzz libraries are still
required for the target Tk. This is not a fully static standalone runtime.

## First read-only-source component build

GUI generation accepts an independent output directory without copying or
linking its input files. For example:

```sh
mkdir -p /tmp/bk-gui-output
make -C /tmp/bk-gui-output -f /path/to/bitkeeper/src/gui/Makefile \\
    BUILD_TCLSH=/usr/bin/tclsh gui
```

The GUI Makefile resolves source prerequisites against GUI_SRCDIR and
creates lib/ and images/ only in the working directory. CI uses two separate
output directories with a read-only source tree and compares their output
with the native full build. Legacy developer-only tags and test targets
still assume an in-tree build. This is component-level out-of-tree support,
not full VPATH support for BitKeeper's C and documentation build.

## Independent documentation generation

The reference card (doc/Makefile), nested HTML documentation
(doc/nested/Makefile), and compiled help (man/man2help/Makefile) can be
generated in distinct working directories using their source Makefiles
with GNU make -f. The help builder accepts an absolute BK_VERSION_FILE
from the configured build and creates its own bkver-macro; no target bk
or source-tree write is needed. Native in-tree builds retain the original
output locations. CI compares the reference PostScript, compiled help and
nested HTML against the in-tree build. PDF generation is exercised, but
individual PDF bytes are not asserted separately in this component test.
The legacy manball/man2html targets still need a separate migration.

## Separate internal C library objects

src/libc/Makefile supports an independent object directory with the original
source Makefile, a selected build/config.mk (BK_CONFIG_FILE) and matching
src/conf.mk (LIBC_CONFIG) from a configured build. The generated fslayer
stubs and string compatibility configuration live in that object directory,
and C compilation uses the source path and generated-header path separately.
For example:

```sh
mkdir -p /tmp/bk-libc
make -C /tmp/bk-libc -f /path/to/bitkeeper/src/libc/Makefile \
    BK_CONFIG_FILE=/path/to/configured/build/config.mk \
    LIBC_CONFIG=/path/to/configured/src/conf.mk all
```

CI builds two independent libc.a and mtst outputs using a read-only source
tree, compares archive members and exported symbols with the in-tree build,
compares generated headers, and exercises mtst. This does not yet separate
the main bk executable's object files from its source directory.

## Separate main executable objects (experimental)

The Unix-only src/Makefile.objects reuses the native object inventory and
compiler options. It compiles C files directly from the source directory,
creates all generated command/keyword tables and version metadata in the
object directory, builds libc there, and generates help independently.
For now supply the configuration from a separate configured snapshot:

```sh
mkdir -p /tmp/bk-objects
make -C /tmp/bk-objects -f /path/to/bitkeeper/src/Makefile.objects \
    BK_CONFIG_FILE=/path/to/configured/build/config.mk \
    BK_OBJECT_CONFIG=/path/to/configured/src/conf.mk all
```

This target does not create an install image, build GUI assets or run the
source-tree regression harness. Those operations and direct out-of-tree
configuration are the next integration steps. Use a fresh Git or release
source tree, not a legacy BitKeeper repository. CI checks the executable,
command tables and help against the ordinary configured build and checks
that no source objects are created.

## Direct object-directory configuration and install (experimental)

Use `./configure --objectdir=/tmp/bk-objects --with-deps=system` followed
by GNU make in that directory. The destination must be empty, outside
the source tree, with an existing parent directory. No source snapshot
is created: the generated Makefile references the original source paths.
The frontend builds the main executable, libc, GUI, help and reference
documentation and supports DESTDIR installs using the same installer.
System or private Tcl/Tk and C libraries are supported; see the private
dependency section below. The
ordinary --builddir interface is unchanged. The regression harness and direct object builds with bundled components
have independent CI jobs.

## Object-tree regression harness

The generated object-tree Makefile also accepts test-regression,
REGRESSION_JOBS and TESTS. It first generates the install image, then
creates a writable copy of the test scenarios and fixtures in src/t.
The C sources and developer Tcl generators are read directly from the
original source via BK_TEST_SOURCE. No source C files are copied or
symlinked into the object directory. The test binary uses the generated
image for runtime data and the ordinary test harness. The CI matrix runs
the same full legacy suite for both layouts. The object variant marks the
original checkout read-only. This extension is under CI validation.

## Private dependencies in direct object builds

The --objectdir frontend now accepts auto/system/bundled and per-component
overrides. Fetch the pinned archives explicitly in the source checkout
before making it read-only (or supply BK_VENDOR_ARCHIVES pointing to an
absolute directory containing the verified archives). No implicit network
access occurs. The object tree stores extracted sources in build/sources,
dependency work trees in build/vendor, C libraries in build/deps and the
private Tcl/Tk pair in build/runtime. The install image includes only the
selected private interpreters, libraries required at runtime, and notices.
Separate object builds do not write into the original source or share
mutable dependency build trees. System and bundled selections remain
available independently, subject to the Tcl/Tk matching-series rule.

```sh
make fetch-deps
./configure --objectdir=/tmp/bk-private --with-deps=bundled
make -C /tmp/bk-private -j4
make -C /tmp/bk-private install DESTDIR=/tmp/bk-stage
```

This interface is under CI validation; the existing --builddir snapshot
interface remains supported.

## Experimental Linux-to-FreeBSD cross toolchain

Linux GNU can target x86_64-unknown-freebsd15.0 with Clang and LLD, an
explicit FreeBSD 15.0-RELEASE sysroot, private C dependencies, and system
target Tcl/Tk. Platform feature flags come from the target OS rather than
the build machine. The target compiler must first link a FreeBSD C probe;
no target program is executed during configuration. The Linux-to-FreeBSD
workflow downloads base.txz with the SHA-256 pinned from the official
FreeBSD ports release manifest, stages an independent object build,
verifies the ELF ABI and transfers it to a FreeBSD VM for execution.
This initial cross implementation is experimental until both CI jobs pass.
Private FreeBSD Tcl/Tk, other FreeBSD releases and architectures, and
additional cross-OS pairs are not covered by this workflow.

```sh
make fetch-deps COMPONENTS="libtommath libtomcrypt pcre2 lz4 zlib"
./configure --objectdir=/tmp/bk-freebsd \
    --host=x86_64-unknown-freebsd15.0 --with-sysroot=/opt/freebsd15-sysroot \
    --with-deps=bundled --with-tcl=system --with-tk=system
make -C /tmp/bk-freebsd -j4
```
