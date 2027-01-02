# Native build separation and cross-compilation audit

The package targets build a separate copy of the committed source archive.
This is isolated native building, not a VPATH build: the original checkout
is not modified by compilation, but the copy is still built in place.
The package builder sets GIT_CEILING_DIRECTORIES so version and repository
detection cannot accidentally discover the parent checkout.

## Current validation and support boundaries

For the later tested checkpoint on 2026-12-21 (11 workflows, 64 successful jobs), see the [checkpoint support matrix](cs/DOC-55-SUPPORT-MATRIX.md). The detailed results below remain historical evidence for the revisions named there.

The following five workflows passed on c31c009ebfef5b488dd232c6d4f4152d5ef24d0c (22 jobs):

- [Build and package](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49086167710):
  Debian AMD64/ARM64 native builds, auto/system/bundled dependency modes,
  CLI and GUI, direct object builds with private dependencies, native
  FreeBSD 15.0 CLI builds, and FreeBSD packages with Tcl/Tk 8.6 and 9.1.
- [Reproducible native build](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49086167836):
  independent native builds, read-only source object builds, relocation
  without compatibility links, and byte-identical local Debian and FreeBSD
  packages with matching toolchains.
- [Linux cross compilation](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49086167719):
  AMD64 build host to ARM64 Linux with system libraries, private C
  libraries and private Tcl/Tk, followed by separate QEMU execution.
- [Linux to FreeBSD cross compilation](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49086167702):
  AMD64 FreeBSD 15.0 sysroot, private C libraries and system Tcl/Tk;
  CLI smoke test on 15.0, GUI smoke test on 15.1, and repository operations
  (setup, new, commit, changes, get) on both releases.
- [Full legacy regressions](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49086167765):
  both Debian in-tree and read-only-source object-tree CLI suites.

These are results for the tested snapshot, not a guarantee for future
commits or every platform. The configure --objectdir interface separates
source and generated objects; --builddir instead copies committed sources.
Legacy developer and self-extracting installer targets, Windows object builds,
other Unix targets, and cross-OS/toolchain combinations outside the CI matrix
are not covered by this validation. FreeBSD 15.0 GUI execution is not covered:
its Xvfb package dependencies were incompatible with the VM's base system.
The same cross-built executable passes the GUI smoke test on FreeBSD 15.1.

## Implemented native generator separation

BUILD_TCLSH is independently selected and checked by configure, and BUILD_CC
is used by the native platform identifier helper. `make native-tools` builds
the command table, keyword table, version, help and GUI scripts on Git or
plain source trees without linking or executing the target bk. Native Tcl
filters replace bk base64 and bk undos during generation. The original
BitKeeper-checkout path is retained. The configured Linux and FreeBSD cross
builds use the separated generators; legacy installer tools are not covered.

## Independent native builds

From a Git checkout, `./configure --builddir=/absolute/path --with-deps=system`
creates a clean snapshot of the committed HEAD, copies available pinned source
archives, and configures the new directory. Run GNU make there. The checkout
can remain read-only; each destination must be empty, and generated files
are not shared. Uncommitted edits are intentionally excluded. Release archives
can instead be extracted independently into multiple directories. Snapshot
revision and timestamp are preserved without a Git repository.

This is source-copy isolation, not an object-directory build. Use --objectdir
for direct builds from the original source paths. Build directories containing
arbitrary uncommitted changes or previous outputs are deliberately not overwritten.

## Initial Linux cross-build interface

Linux GNU AMD64 and ARM64 targets can be selected using `--host` (compiler
triplet) and `--with-deps=system`. `--build` must match `BUILD_CC -dumpmachine`.
The target compiler, archiver and ranlib are selected by triplet unless
explicitly set. Target pkg-config metadata is required; ambient PKG_CONFIG_PATH
is cleared. An optional `--with-sysroot` sets compiler/linker and pkg-config
sysroot flags. `BUILD_TCLSH` is native; `TARGET_TCLSH` and `TARGET_WISH` name
commands expected on the target and are never executed by configure.
Target Tcl/Tk packages are the responsibility of the distributor.
Private C libraries and private Linux Tcl/Tk are also supported as described
below. Arbitrary Unix platform pairs and legacy self-extracting installers
are not covered. Cross CI checks target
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
from different directories. Separate package jobs also compare complete Debian and FreeBSD packages
byte for byte. This does not guarantee reproducibility with different
toolchains or dependency sets.

## Private C libraries in Linux cross builds

The five C libraries can now be compiled with the target toolchain from
verified upstream archives. Use --with-deps=bundled --with-tcl=system
--with-tk=system. PCRE2 receives explicit build/host triplets; the other
libraries receive target CC, AR and RANLIB. A toolchain stamp prevents
reusing incompatible private archives. The stamp requires a successful, nonempty compiler target probe (`CC -dumpmachine`); a failed probe is a build error, not an empty target key. Clean BitKeeper objects when changing
compilers or flags, or use independent build directories. For private target Tcl/Tk on Linux, see the cross runtime section below.
CI verifies all five archives and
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
make -C /tmp/bk-gui-output -f /path/to/bitkeeper/src/gui/Makefile \
    BUILD_TCLSH=/usr/bin/tclsh gui
```

The GUI Makefile resolves source prerequisites against GUI_SRCDIR and
creates lib/ and images/ only in the working directory. CI uses two separate
output directories with a read-only source tree and compares their output
with the native full build. Legacy developer-only tags and test targets
still assume an in-tree build. This component interface remains available independently of the complete
--objectdir frontend described below.

## Independent documentation generation

The reference card (doc/Makefile), nested HTML documentation
(doc/nested/Makefile), and compiled help (man/man2help/Makefile) can be
generated in distinct working directories using their source Makefiles
with GNU make -f. The help builder accepts an absolute BK_VERSION_FILE
from the configured build and creates its own bkver-macro; no target bk
or source-tree write is needed. Native in-tree builds retain the original
output locations. CI compares the reference PostScript, compiled help and
nested HTML against the in-tree build. The current reproducibility workflow also compares the reference PDF
byte for byte.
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
compares generated headers, and exercises mtst. The main executable object build described below uses the same separation.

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

This low-level target does not itself create an install image, build GUI
assets or run the regression harness. The integrated --objectdir frontend
below provides these operations. Use a fresh Git or release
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
Each preparation now copies the current inputs into a private staging
directory and verifies the exact CLI-test inventory before publishing it.
Removed or renamed tests and nested fixtures cannot survive into the next
run. A previous recognized prepared tree is retained under
`src/.bk-test-history/run.*/t` (including any local output), not reused as
the new input tree. An older or unrecognized `src/t` without the marker
is left untouched: preserve it and use a clean object directory. Do not
run concurrent regressions against the same object directory; the lock
only serializes preparation. Keep the history until its evidence is no
longer needed, and remove it explicitly if desired. The inert preparation
regression does not run BitKeeper or qualify the actual legacy test suite.
The C sources and developer Tcl generators are read directly from the
original source via BK_TEST_SOURCE. No source C files are copied or
symlinked into the object directory. The test binary uses the generated
image for runtime data and the ordinary test harness. In the object lane,
the CLI repository-scope regression also uses this prepared binary
after the historical run; a plain object build alone has not yet staged
the runtime data (such as dspec-changes). Its exit status is recorded
separately and remains mandatory alongside the legacy receipt.
The CI matrix runs the same full legacy suite for both layouts. The object variant marks the
original checkout read-only. Both CLI regression layouts passed in the validation snapshot above.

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

The private object-build job passed in the validation snapshot above.
The existing --builddir snapshot interface remains supported.

## Experimental Linux-to-FreeBSD cross toolchain

Linux GNU can target x86_64-unknown-freebsd15.2 with Clang and LLD, an
explicit FreeBSD 15.2-RELEASE sysroot, private C dependencies, and system
target Tcl/Tk. Platform feature flags come from the target OS rather than
the build machine. The target compiler must first link a FreeBSD C probe;
no target program is executed during configuration. The Linux-to-FreeBSD
workflow downloads base.txz with the SHA-256 pinned from the official
FreeBSD ports release manifest, stages an independent object build,
verifies the ELF ABI and transfers it to a FreeBSD VM for execution.
The build and both execution jobs passed in the validation snapshot above.
The historical artifact targeted FreeBSD 15.0 and was executed on 15.0 (CLI) and 15.1
(GUI). Private FreeBSD Tcl/Tk, other target sysroots and architectures, and
additional cross-OS pairs remain outside this workflow.

```sh
make fetch-deps COMPONENTS="pcre2 lz4 zlib"
TARGET_TCLSH=tclsh8.6 TARGET_WISH=wish8.6 \
    ./configure --objectdir=/tmp/bk-freebsd \
    --host=x86_64-unknown-freebsd15.2 --with-sysroot=/opt/freebsd15.2-sysroot \
    --with-deps=bundled --with-tcl=system --with-tk=system
make -C /tmp/bk-freebsd -j4
```

## Closing audit: shell and license coverage

At 92460dc1490b00650e7910629bfb1b6659ed55d3 the recursive tracked tree
contained 49 Makefile/Makefile.* and *.mk files and 48 shell entry points
(configure and files ending in .sh). A text scan of these files found no
explicit Bash reference or bk L invocation. GNU diffutils and patch
Makefile.in explicitly select /bin/sh; the legacy import script can open
an interactive user-selected SHELL to resolve rejects, defaulting to /bin/sh.
This is a bounded static check, not a proof of POSIX semantics for all
recipes, scripts without .sh suffixes, upstream archive contents or Windows.
The configured frontend also runs sh -n on configure and scripts/*.sh in
its offline test target. The successful Unix CI and full regressions are
separate execution evidence, not a cross-platform guarantee.

License boundaries: the project LICENSE and NOTICE apply to the BitKeeper
project; individual third-party files may carry other terms. Both native
and object-tree installs use scripts/install.sh, which retains these project
notices under the configured docdir. Private dependencies have separate
notices in the installation image. Debian's local binary package generates
a copyright text from the project notices and the FreeBSD package recipe
retains them as well. This does not constitute a complete Debian DEP-5
inventory or a distribution license review.

The committed source archive still contains historical GNU diffutils and
patch (their COPYING files contain GPL version 2; individual file headers
must determine the precise grant), Windows MSYS (COPYING and COPYING.LIB),
and WinCtl (GPL version 2 or later in its LICENSE). The MSYS subtree contains
61 tracked .exe/.dll files. The archive script exports the committed tree;
these legacy files must be considered in a source distribution review even
when they are not built or installed by the current Unix package targets.
Do not infer Apache-2.0 for every tracked file or represent the existing
reference packages as distribution-approved. A complete file-level
copyright/provenance inventory, legacy binary corresponding-source review,
and release maintainer metadata remain open. No legacy Windows files were
removed by this audit.

## Windows migration: transitional MSYS staging (W01/W02)

Baseline: d45efb4d2c2aea0428d394549f1782881cc18580, all six push
workflows successful, including [Windows source inventory](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49515410855).
The tracked MSYS subtree contains 106 files (61 EXE/DLL). The old
src/win32/Makefile msys target invoked msysver.sh, prior bk commands,
tar and a possible remote BitKeeper repository. It now stages the explicit
105-file msys-files.txt inventory with BUILD_TCLSH, excluding rxvt.exe as
before, without invoking bk, tar or any historical executable. Missing or
empty inputs fail instead of silently accepting an incomplete stage.
This does not approve redistribution or remove the remaining runtime
dependency: 61 historical binaries remain tracked, 60 are staged.

Evidence: scripts/test-stage-msys.tcl fixture (Tcl 8.6 on Linux);
windows-inventory.yml additionally invokes the make target, compares the
manifest to tracked paths and compares each staged file to its input.
Windows execution and the new CI cycle are not yet verified.

Open: audit remaining shell execution paths and build/test/runtime
dependencies; add a native AMD64 UCRT compiler/linker probe (LLVM-MinGW
preferred), then migrate internal commands and build recipes away from
POSIX shell on Windows. Do not remove historical binaries before their
replacements and clean Windows CLI/GUI tests pass. MSYS 1.0 is a removal
target, not a license-approved dependency. No new runtime dependency was
introduced. GNU make and Tcl >=8.6 remain the selected build tools.

## Windows AMD64/UCRT toolchain smoke (W03/W04 prerequisite)

Verified predecessor: 60a07fba277f603d59b0669d5488779abc30c8a8,
six successful workflows, including
[local MSYS staging CI](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49523799587).

Added a standalone C17 compiler/linker probe, independent of legacy BK
make recipes, and a separate Windows AMD64 toolchain smoke workflow.
LLVM-MinGW release 20261202 UCRT Windows AMD64 ZIP and Ubuntu 22.04
AMD64 cross tarball are pinned to SHA-256 digests published in the
[upstream release metadata](https://api.github.com/repos/mstorsjo/llvm-mingw/releases/tags/20261202).
CI checks archive hashes before extraction; no toolchain is committed or
added to the BitKeeper installation image. PowerShell is used only for
Windows CI orchestration, not as a new project build dependency.
The Windows job restricts PATH during compilation and to Windows system
directories during execution from both PowerShell and CMD. The Linux job
cross-compiles the same probe and checks both actual PE files with
llvm-readobj and the Tcl import checker (AMD64, UCRT, no non-allowlisted
direct or delay imports).

Local evidence: Tcl 8.6 checker fixtures passed (including wrong
architecture, missing UCRT, MSYS/Cygwin/legacy CRT and unexpected
compiler runtime DLL imports, and malformed import blocks).
Actual Windows and cross compiler execution is pending CI.
This is not yet a BitKeeper build, complete DLL dependency audit, clean
Windows VM test or proof of POSIX-shell-free GNU make recipes.
Historical MSYS counts are unchanged (61 tracked EXE/DLL, 60 staged).
CLI remains targeted for Tcl without Tk; Tk is for GUI only.
Next: once the toolchain smoke and existing CI are green, migrate the
Windows host/target configuration and native generator recipes in
src/host.mk, configure and src/Makefile; audit shell() runtime callers
before removing any of the legacy payload.

## Native Windows host configuration (W03/W04)

Verified predecessor db199e0ce799d9624c05b9a3c501617653d4bf5b:
seven successful push workflows, including
[Windows AMD64 toolchain smoke](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49540189765).
This confirms the standalone compiler/linker and PE import smoke tests,
not a complete BitKeeper build.

src/host.mk now identifies a native Windows GNU make from MAKE_HOST and
OS=Windows_NT without executing uname or command -v. MSYSTEM preserves
the existing POSIX-oriented path when present; Cygwin and Unix still
use uname. BK_HOST_OS remains explicitly overridable. Native defaults
are tclsh.exe and x86_64-w64-mingw32-clang, with TCLSH, BUILD_TCLSH and
BUILD_CC overrides retained. A versioned Tcl installation may be selected
explicitly. Tcl availability/version checks in the main Makefile are not
yet migrated.

Local Linux GNU make 4.4.1: scripts/test-host-make.sh passed seven
configuration cases, including a deliberately nonexistent shell for
native classification, explicit tool overrides, Unix with OS=Windows_NT,
and legacy MSYS/MINGW/Cygwin host names. The Windows smoke workflow now
also stages the portable GNU make 4.4.1 executable from the
[versioned Chocolatey package](https://community.chocolatey.org/packages/make/4.4.1),
checks its published SHA-256 before execution, and uses it to compile
the existing C17 probe with the default native compiler. Chocolatey
installation scripts are not executed. This package is a CI acquisition
mechanism only; it is not a new BitKeeper build/runtime dependency.
The new Windows run is pending; Linux fixtures simulate classification
and do not prove native Windows execution.

Counts unchanged: 61 historical MSYS EXE/DLL tracked, 60 staged.
Next: migrate compiler.mk version inspection and src/Makefile parse-time
POSIX commands, then replace native generator recipes with Tcl and C.
Full Windows configure, build, install and regression tests remain open.

## Compiler flags without POSIX text utilities (W03/W04)

Verified predecessor eee38eaf5aae3c3398810f6fc6cc2ab008dcf06f:
all seven push workflows passed, including
[native GNU make and LLVM-MinGW](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49544550714).

src/compiler.mk now queries the selected compiler directly and parses
the version using GNU make functions instead of sed and expr. The
minor version is the second component (e.g. 8 in 4.8.5); the existing
GCC 4.6-4.9 unused-result policy is retained. The target OS defaults to
BK_HOST_OS supplied by host.mk, and an explicit cross-target OS still
takes precedence. Clang-specific warning selection is unchanged.
No new build or runtime dependency is introduced.

Eight local GNU make 4.4.1 test cases passed: six simulated compiler
versions, a Darwin cross-target override, and a real Unix compiler.
The seven simulated cases ran with a nonexistent shell and preselected
compiler probe results. scripts/test-compiler-make.mk and
scripts/test-compiler-make.sh retain these checks; the Windows workflow
also exercises the real LLVM-MinGW compiler.mk probes with its existing
restricted PATH. The new Windows and full regression CI results remain
pending. The full source checkout was unavailable locally (DNS failure),
so this local test is limited to the relevant make fragments and fixtures.

Historical MSYS counts remain 61 tracked EXE/DLL and 60 staged.
Next: move the main Makefile Tcl version check and parse-time platform
operations to portable GNU make/Tcl, then migrate native generators
before building the internal Win32 libc. Full configure/build/runtime
without POSIX shell and removal of the historical payload remain open.

## Main Makefile configuration without Windows POSIX utilities (W03/W04)

Verified predecessor dbf9106d34552aeccb8615405aced4ac5a23c093:
seven successful push workflows, including
[Windows toolchain](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49556672886)
and [full legacy regressions](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49556672928).

src/main-config.mk contains the main in-tree configuration previously
in src/Makefile. GNU make handles repository-directory detection and
path metadata. scripts/check-build-tcl.tcl replaces the POSIX printf
pipeline and /dev/null redirection, retaining Tcl >=8.6 as a hard
requirement except for the clean-only goal. Native Windows configuration
does not discover or execute a previously installed bk or use its
registry command; BINDIR is overridable and defaults to ProgramFiles
(or C:/Program Files) plus /BitKeeper. Legacy POSIX MSYS and Unix
installation selection is retained. The native installation recipes
are not yet migrated; the path default alone is not an installer.
The historical LOG shell operation remains lazy and is used only
by legacy crank/developer targets.

Local tests: GNU make 4.4.1 and Tcl 8.6.16 passed nine configuration
cases (five native simulations with empty PATH, Unix, legacy MINGW,
missing Tcl rejection, and clean without Tcl). The actual Tcl checker
also passed the current interpreter and six simulated patchlevels,
rejecting 8.5 and 8.6 alpha, accepting 8.6 and 9.x. Tests:
scripts/test-main-config.mk, scripts/test-main-config.sh,
scripts/test-build-tcl.tcl. The existing Windows toolchain workflow
runs these fixtures in its Linux job. Native Windows execution of
the main configuration with an actual Windows Tcl and full CI
remain pending. Local full checkout is blocked by DNS resolution
of github.com; relevant fragments were tested independently.

No new build/runtime dependency. Historical MSYS EXE/DLL counts
remain 61 tracked and 60 staged. Next: port cmd.h/cmd.c and
kw2val_lookup.c generation/error cleanup away from POSIX recipes,
then version metadata generation and Win32 libc object recipes.
Full Windows configure/build/install/runtime tests, dependency audit
and deletion of historical payload remain open.

## Portable command and keyword generator invocation (W03/W04)

Verified predecessor 03b4b3db05b1fd7b7fa39f4f457cbe78815b7ac3:
seven successful push workflows, including
[Windows toolchain](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49559458363)
and [full legacy regressions](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49559458710).

The in-tree and object-tree rules for cmd.h, cmd.c and kw2val_lookup.c
now use scripts/run-generator.tcl instead of shell test, rm, conditional
pipelines and subshells. The wrapper invokes the selected Tcl interpreter
directly, checks expected nonempty outputs, restores a missing command
table through the existing serialized cmd.h dependency, and deletes
incomplete generated files and .new staging files on failure.
The generators and command/keyword table algorithms are unchanged;
optional gperf selection remains an independent open item.

Local evidence: Tcl 8.6.16 ran scripts/test-run-generator.tcl successfully
against scripts/run-generator.tcl, covering eight subprocess cases:
successful generation, no-op recovery, missing output recovery failure,
partial command output failure, empty/missing output rejection, keyword
generation, keyword cleanup and invalid operation. Paths with spaces and
separate source/output directories are checked. The Windows toolchain
workflow now runs these fixtures in its Linux job; actual full build and
Windows Tcl execution on the new commit remain pending.
No new dependency; historical MSYS counts remain 61 tracked EXE/DLL,
60 staged. Next: port build/version metadata generation and filesystem
generator recipes in libc; obtain the first actual native Windows
libc.a build. Native configure, runtime shell removal, CLI/GUI
regressions and removal of the historical payload remain open.

## Portable build metadata (W03/W04)

Predecessor a2c63e2fb40c00b3c1e2e4487839af200a912187: all seven push workflows passed, including [legacy regressions](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49566009585) and [Windows toolchain](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49566009423).

Both object layouts now generate bkver.c through scripts/gen-bkver.tcl. Explicit target metadata needs no POSIX utilities; native Windows requires BK_TARGET_PLATFORM rather than guessing an ABI identifier. Unix retains the existing shell platform probe when no target is configured. The generator preserves reproducible epoch/path semantics, escapes C strings, and avoids rewriting identical output. CI fixtures cover epoch normalization, unchanged mtime, escaping and invalid inputs. Local execution not verified in this run; full CI pending. No new dependency or historical MSYS deletion. Next: libc filesystem generator recipes and native Windows target configuration. version.sh remains open.

## Local pull trigger stress regression follow-up

HEAD 12c9e72486016d63179d82e070ca5c2a5449ebd8: six successful push
workflows; [full legacy regressions](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49586001130)
failed in both Debian object-tree and in-tree CLI jobs at the newly
added 100-changeset local pull trigger stress case in src/t/t.triggers.
All preceding cases in t.triggers passed. The downloaded object-tree
artifact 16900554856 (BAD.t.triggers) contains only a generic failure,
so it does not establish the precise failing command. src/configvars.def
defaults checkout to none; the test expected a materialized worktree
file after pull without selecting a checkout policy. An earlier case in
the same test already uses BK_CONFIG=checkout:get explicitly.
The stress case now selects that policy and compares the retrieved file
contents, while retaining all 100 iterations and the exact ordered,
duplicate-sensitive trigger marker comparison. Setup, clone, new,
commit, pull and content failures now provide diagnostic context.
No runtime trigger or protocol code is changed, and no existing
regression is disabled. Local validation: sh -n on the modified
block and a mock bk fixture completed all 100 iterations; this does
not verify real BitKeeper trigger behavior. No local bk executable
is available. Root-cause confirmation and real regressions are pending
the new CI. If the test still fails, inspect the newly reported step
and its output before further changes. Resume native libc migration
only after successful regression CI.

## Native build compiler architecture follow-up

HEAD 10f9565dd63d0ce21c2e5f6f75f1f55d6fa5a35c: six successful workflows including full legacy regressions; [Windows smoke](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49605737244) failed before compilation because GNU make selected i686 instead of x86_64. Prefer Windows native OS architecture (PROCESSOR_ARCHITEW6432 under WOW64, otherwise PROCESSOR_ARCHITECTURE), then make triplet; preserve explicit BK_BUILD_ARCH and BUILD_CC overrides. Add fixtures for WOW64 AMD64/ARM64 and explicit override. No new dependency. Local execution not verified; CI must confirm. Next: native libc build after green CI.

## Native libc filesystem generator (W05)

Verified predecessor 4f188e164a4b9593d7d7ba75fc63739572746a12: all seven push workflows successful, including [Windows toolchain](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49607285548) and [legacy regressions](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49607278680). Invoke gen_fslayer.tcl directly with its existing output-directory argument, removing mkdir and shell cd from the make recipe. Use Windows readonly attributes on Windows and POSIX permissions elsewhere, preserving regeneration of readonly outputs. No new dependency. CI pending; actual Windows libc compilation remains open. Next: string configuration generator and archive/object recipes.

## Native libc recipe migration (W05)

Verified d5d22a22d3a250974581c48f1391eac6ca495f63: seven successful workflows including [FreeBSD cross rerun](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49609781064). Move string configuration working directory and compiler selection into Tcl; replace archive removal, clean and object-directory creation with a shared Tcl file helper. Native Windows ranlib failures are fatal; Unix retains legacy behavior. No new dependency. Full native libc build and CI remain pending; target OS selection and compiler diagnostics require further work.

## libc target selection (W05)

Verified 705ad0726384724c53d131f2c7c88de0c51f3d7a: seven successful workflows including [Windows smoke](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49624881602). Separate libc target OS from host OS in target.mk; Windows target selects Win32 objects, Winsock and executable suffix even on Unix cross hosts. Native Windows defaults to llvm-ar and llvm-ranlib, preserving explicit overrides. Five make fixtures cover cross directions, native defaults, overrides and legacy MINGW. CI pending; full native libc compilation not yet verified.

## First Windows libc cross build (W05)

Verified ed1f2f8553c3b26384bd9e6bbf088b15efab21ec: all seven workflows successful, including [Windows smoke](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49626533108). Extend its Linux job with a mandatory actual libc.a build for Windows AMD64, using the existing verified LLVM-MinGW and manifest-verified zlib/LZ4 source headers. Build in a separate object directory, inspect archive members and upload the archive on success. This is a compilation gate, not a linked executable or native Windows runtime test. First CI result pending; fix actual compiler diagnostics before expanding the architecture matrix.

## MinGW CRT header compatibility (W05)

HEAD 54031719e9bcfa9188153c751de6edc5573f0a5f: six workflows passed; [Windows cross job](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49628587868/job/152843486408) failed compiling the first fslayer object: duplicate struct timezone in win32/times.h and MinGW time.h. Use MinGW sys/time.h and its gettimeofday implementation instead of the legacy shim on MinGW; retain the shim for other Windows compilers. Preserve CRT-provided stat permission macros and ELOOP rather than redefining them. MinGW gettimeofday uses Unix epoch semantics; legacy non-MinGW behavior is unchanged. No new dependencies. Local cross compilation not performed; mandatory actual libc cross gate remains unchanged and must verify this fix. Next: inspect the first remaining compiler error, then verify archive and runtime separately.

## W05-A–C: Windows compatibility audit and baseline

Minimum supported Windows release: Windows 10 (user-approved); Windows 11, AMD64, ARM64 and i686 are targets; ARMv7 is experimental. Do not remove legacy paths before replacement validation. At b5761252f7117b8cc5a0d2523f1704b74a9a92c2, six workflows passed; Windows cross build failed in stdio/fdopen.o on ftruncate/usleep declarations (run 49632587977). Prefer MinGW declarations and implementations for these two functions, retain non-MinGW fallback, use CRT declaration of _mktemp. Replace long intermediate pointer casts with intptr_t/uintptr_t; keep int return contract. Fix HANDLE diagnostic format. Remaining audit: dirent, mmap offsets, Winsock SOCKET width, process APIs, stdio CRT isolation, large-file semantics, all pointer conversion call sites. Full Windows compilation/runtime and Windows 10 minimum API enforcement remain pending.

## W05-D: socket length and descriptor query compatibility

HEAD f89dee89bc190f75cfc64e3c5708379e6f11f09c: six of seven workflows passed on 2026-12-15; [Windows cross job](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49642359077/job/152892812251) first fails in tcp/tcp.c:71 because socklen_t is not declared by the included Winsock headers. Use a private int length type on Windows, POSIX socklen_t elsewhere. issock now supplies a separate int result and correctly sized length; Windows getsockopt is remapped through the existing CRT descriptor-to-SOCKET conversion, like setsockopt. No new dependencies. Source review only; actual cross compilation and runtime pending. Audit also found long directory handles in win32/dirent.h, off_t mmap interface in win32/mman.h, and narrowing SOCKET conversions plus fixed select map in win32/w32sock.c. These require separate ownership, offset and runtime validation; not fixed by this commit. Next: inspect new cross diagnostics, then address those issues with targeted tests. Windows 10 runtime remains unverified.

### W05: whole-tree compatibility inventory

At bed033d093f67a92270e9bcde74abc187379db33, Windows cross run 49644846872 failed on uppercase CONIO.H in tty.c; WINDOWS.H in the same file also corrected. Add Tcl source scanner for include spelling, backslashes, selected legacy APIs, handle narrowing and platform branches. Run against src in Windows cross CI; report candidates, not proof of defects. Full report review pending. Existing w32sock.c int socket and fixed select map, wapi_intf.c GetVersionEx remain open. Local checkout unavailable (DNS), so no claim of completed whole-tree content audit.

At 9020160, cross run 49647749291 scanned 618 C/C++ files and failed at reg.c:145: SendMessageTimeout requires PDWORD_PTR. Correct the actual storage type to DWORD_PTR; no pointer cast. Publish audit TSV even on compile failure for subsequent review. Six other workflows passed. Runtime remains unverified.

At d3bdf8dcfc5a60559802453649e973a377bf8ab0, all seven workflows passed, including Windows AMD64 libc cross compilation (49651771191). Modernize socket descriptor conversion, preserve full SOCKET width, handle allocation failure, replace fixed select map with independent fd_set copies. Existing socket close ownership and native runtime still require tests; archive compilation alone is not runtime validation.

## W05-D: directory handle width and bounds

Predecessor 0a65715117e0874b36059ccc3911bd8531f5c457: all seven push workflows passed on 2026-12-15, including [Windows libc cross](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49655233334) and [full legacy regressions](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49655233239). No intervening commits observed. win32/dirent.h now stores CRT find handles as intptr_t, and win32/wapi_intf.c bounds the directory slot search before indexing and rejects paths that cannot fit the wildcard buffer. Preserve existing 96-slot policy. Also close the mapping handle on MapViewOfFileEx failure. Source inspection only; cross CI and native runtime pending. mmap still passes zero high offset and length words; review win32/mman.h, off_t/stat and mapping callers together before changing the mapping size contract. Windows 10 runtime and directory exhaustion tests remain open. No new dependencies.

## W05: mapping offsets and stat overflow

At 62bbcd35f37c228f9b802878b3caad27b0aac42c, all seven workflows passed (Windows 49666943991). Use explicit int64_t Windows mmap offset, validate nonnegative offset and nonzero length and signed 64-bit end, pass high/low words of end and offset to Win32 mapping APIs. Correct pointer diagnostics. nt_stat combines both file size words and returns EOVERFLOW rather than asserting or truncating when current signed CRT stat ABI cannot represent the size. This does not yet migrate the entire stat/off_t/ftruncate ABI or prove >4 GiB support. Audit callers, zero-length mapping assumptions and runtime tests on sparse files remain required. No local Windows execution; cross CI pending.

## W05 LFS ABI baseline

At d85971464194770ffb562a6bcb9bae3d0b30cea9 all seven workflows passed. Enable _FILE_OFFSET_BITS=64 in Windows libc and main compiler flags; enforce off_t and stat size in system.h. MinGW supplies 64-bit POSIX lseek/ftruncate/stat/fstat with this setting. Add native CRT/Win32 sparse-file regression (5 GiB) and file-ABI candidate inventory. Probe does not link BitKeeper libc and does not validate its private mmap or stdio; full caller review and linked tests remain pending. No local execution. CI pending.

At e721afd698986d8867ef9d17d4e5bb8a1b24d9a9 all seven workflows passed, including native CRT sparse file test. Add linked nt_stat/mmap sparse file probe and Windows execution job, reject ftell overflow, use _chsize_s in legacy non-MinGW fallback, remove unnecessary named mapping. Linked archive dependencies and runtime pending CI; private stdio runtime and complete caller review still open.

At 06c6b8b46c24983f4e0e3fe935f807522b818808 all seven workflows passed; Windows linked-lfs job 153178204400 printed BK_WINDOWS_LFS_OK (run 49724922665). Add separate private stdio test translation unit (fseeko, ftello, fgetpos, fsetpos, ftell overflow, relative seek overflow), reject signed overflow in fseeko for GNU-compatible compilers, test mmap invalid offsets, and require actual libc archives for ARM64 and i686. No local execution; multiarch compilation and new runtime checks pending. Full CLI and all file ABI callers remain open.

## W05 LFS: remove duplicate ftello archive provider

At 9533a78f049f5a5b41ed23d533189b08ba0f1cdc, six workflows succeeded; Windows cross job 153187184247 (run 49727883410) failed linking the private stdio test: libc.a(_ftello.o):(bk_ftello) references undefined _ftello at _ftello.c:47. The imported alias wrapper and the complete ftello.c both export bk_ftello after stdio_remap.h. Exclude the obsolete wrapper from STDIO_OBJS on all targets; retain its source/license, use the complete implementation. Archive recipe recreates libc.a from selected objects. Remove duplicate fseeko/ftello macro definitions and report the exact private stdio test failure line. No tests disabled; AMD64 linked runtime and ARM64/i686 compilation remain mandatory. New CI pending.

## W06-01–03: native CLI configuration and version metadata

At 3cadf36edbe53e3284dcea52cbf771c1b65513a4 all seven workflows passed, including Windows AMD64 linked sparse file runtime, ARM64 and i686 libc cross archives (run 49729446939). Add bk-cli target, native-only Tcl conf.mk generation with explicit BK_WINDOWS_DEPS prefix (include/ and lib/ containing PCRE2, TomCrypt, TomMath, LZ4, zlib headers/static archives), Windows 10 API flags, and native plain-source version generation. BK_WINDOWS_CC defaults to BUILD_CC; paths may contain spaces. No implicit downloading or installed bk. This is initial configuration only: archive ABI/API compatibility must be established by actual target compilation/link, dependency building and full CLI remain open. Native resource rules and remaining POSIX recipes still require work. Unix and legacy MSYS configuration unchanged. Fixtures cover missing dependency, spaces, reproducible epoch and failure preserving output; CI pending.

## W06 configuration: fix Tcl dependency variable expansion

At a2c8f08a7cb2d3647bb49fa4acf22f80f6234002, six workflows passed; [Windows cross job 153208560516](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49734447574/job/153208560516) failed in scripts/test-windows-config.tcl with `Missing PCRE_SYSTEM=1`, and linked-lfs was skipped. The escaped dollar signs in scripts/windows-config.tcl emitted literal `${name}` instead of dependency-specific make variables and exports. Remove all seven escapes. Local Tcl fixture reproduced exit 1 using the three exact source blobs (verified by git hash-object), then passed with exit 0 after the change, including the missing-archive and invalid-epoch output-preservation checks. No test changed or disabled. New CI pending; next verify Windows cross and linked-lfs, then proceed with native CLI build recipes. Full native CLI and Windows 10 runtime remain unverified.

## W06-04: target-aware Windows resource compilation

At 84b9adf4b46f4926bcb6e6c22ba1b49c350bab1d all seven workflows passed, including [Windows](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49738851842) and [full legacy regressions](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49738851693). Derive BK_WINDRES from the target-prefixed clang/gcc executable, or accept explicit BK_WINDOWS_RC when generating conf.mk. Preserve the legacy windres default. The shared src/windows-resource.mk rule consumes the original icon directly and avoids cp. Local Tcl fixtures passed (AMD64, ARM64, i686, GCC naming, explicit override, spaces, unsafe path rejection, missing dependency and reproducible metadata); local GNU make stub verified quoted arguments, no copied icon and rebuild when the source icon changes. Actual LLVM-MinGW is not installed locally. CI now compiles and links the actual resource using the shared rule on native AMD64 and Linux cross AMD64/i686/ARM64, with PE architecture/import checks. Full native CLI, native GCC toolchain and Windows 10 runtime still unverified. Next: after green CI, audit remaining bk-cli generator/recipe prerequisites for native execution.

## W06-05: native libc header timestamp refresh

At a22d460af8e79b318b682b4c39f9cc1371dd1b94 all seven workflows passed, including [Windows native/cross resource compilation](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49740555643) and [full legacy regressions](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49740555531). Replace the in-tree native Windows system.h refresh shell conditional and touch command in src/libc/Makefile with the existing Tcl filesystem helper. Native builds reject actual BitKeeper repository trees rather than silently skipping their historical checkout step; Unix and out-of-tree rules are unchanged. The helper requires an existing regular file, changes only its timestamp, and rejects missing files and directories. Local Tcl 8.6.16 ran scripts/test-build-files.tcl successfully (spaces, timestamp, byte preservation, negative cases, existing mkdir/delete behavior); the original helper blob was verified with git hash-object. The fixture is added to Windows cross CI. Native Windows execution of the full libc make rule and full CLI remain unverified; next verify CI and inspect the remaining native CLI prerequisites and dependency propagation.

## CI infrastructure: refresh Ubuntu host QEMU packages before FreeBSD VM

At 72355cbf5c36ced3d104674391586b63556cdb69 six workflows passed, including Windows; FreeBSD cross compilation and FreeBSD 15.0 CLI passed, but FreeBSD 15.1 GUI failed twice before booting the guest: [attempt 1](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49742254687/job/153234418446), [attempt 2](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49742254687/job/153241322788). Ubuntu runner APT requested obsolete QEMU 8.2.2+ds-0ubuntu1.18 archives (HTTP 404), then the VM action's silent update/retry exited 100. The pinned action's index.js confirms that its initial installation uses the preinstalled package index and its cache stores downloaded .debs. Add an explicit host preparation step with a strict, visible apt-get update and installation of the same QEMU/OVMF packages before the VM action, on both runtime jobs. Keep the pinned action, package signature validation, guest releases and all smoke assertions unchanged. Local validation: parsed the inserted YAML step using PyYAML and checked its POSIX shell syntax with sh -n; actual Ubuntu runner and GUI execution pending CI. If strict update still fails, inspect the exposed mirror/index diagnostics rather than repeatedly rerunning blindly. W06-06 dependency propagation remains the next technical task.

## W06-06: share native libc build configuration

At 21b4bb45280235d78d5d5d43a0036479effad3be all seven workflows passed, including [FreeBSD runtime](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49745629490) and [Windows](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49745629380). Previously the in-tree libc submake did not read src/conf.mk directly, while the external object build required LIBC_CONFIG. Extract the selection to src/libc/config.mk and require ../conf.mk for native Windows in-tree compilation (except clean). The submake now reads the same CC, AR, RANLIB and library flags as the parent; explicit command-line overrides retain GNU make precedence. Existing Unix and external object rules are unchanged. Local GNU make configuration fixtures passed for environment conflicts, explicit overrides, external objects, Unix, missing configuration rejection and clean; the target.mk blob matches 4d37e4f4b043b083b9d4b160f3bfb211b9e3d33b. Fixture added to Windows cross CI. This validates configuration selection, not native compilation or execution. Next: verify CI, fix native compiler argument transport to mk_str_cfg.tcl (embedded quoting), then validate the full CLI build. Windows 10 runtime and full native build still open.

## W06-07: explicit compiler argv and checked string configuration probes

At 7273512151fce3cb3e14d7669b4effb697535e84 all seven workflows passed, including [Windows](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49748972385) and [FreeBSD](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49748972458). Pass compiler arguments directly from make after -- rather than nesting quotes around CC. Preserve legacy Tcl-list invocation. Check a baseline compiler invocation before probing each BK_STR declaration; tolerate only recognized declaration conflicts or redundant declarations, reject unexpected errors and preserve str.cfg on failure. Temporary probe is uniquely named and removed on error. Local Tcl 8.6.16 fixture passed with simulated compiler argv, paths with spaces, expected conflict, baseline/probe failure and output preservation; actual Linux GCC and Clang probes ran on a reduced header containing the four original declarations, including GCC executable and include paths with spaces. Clang does not diagnose compatible redundant declarations like GCC; the existing compiler-specific fallback selection is not claimed to be fully unified. Actual Windows toolchain and complete regression validation pending CI. Next: verify CI, then remove remaining native CLI build blockers and compile/link the executable with real external dependency archives.

## CI infrastructure: apply verified QEMU preflight to remaining FreeBSD jobs

At df22ed6a73da1f9dac5e9d0557b28110b5b73ae7 Windows, Linux cross, FreeBSD cross, build/package and inventory passed; legacy regressions were still running when inspected. Reproducibility workflow [freebsd-package job 153262570408](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49751131854/job/153262570408) failed before the VM boot with the same Ubuntu QEMU archive HTTP 404 and APT exit 100 as the earlier FreeBSD cross job. The preflight introduced in 21b4bb45280235d78d5d5d43a0036479effad3be already passed real FreeBSD cross CI. Audit all eight workflow files for the pinned freebsd-vm action: three workflow files contain four call sites; the cross-freebsd call already has the preflight. Copy that exact step to the two build-deps call sites and the reproducibility call site (including Tcl/Tk matrix coverage). Verified additive-only changes against the fetched source; locally parsed the inserted step with PyYAML and checked its POSIX shell syntax using sh -n. No guest commands, releases, pins, checks or signature validation changed. Runner execution and package reproducibility pending new CI. W06-08 full Windows CLI with real dependency archives remains open; do not claim native runtime yet.

## W06-08a: prepare real Windows AMD64 dependency archives

At a8263677b57baf67103062534d7ba0c37c7fa03b all seven workflows passed, including [Windows](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49752608221), [FreeBSD package reproducibility](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49752608274) and [legacy regressions](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49752608213). Add an independent LLVM-MinGW UCRT AMD64 cross dependency job using the existing SHA-256-pinned manifest and build-deps.sh. Stage the five completed prefixes into one new prefix, requiring matching toolchain keys and preserving all notices and manifest. Link actual PCRE2, TomCrypt SHA-256, TomMath, LZ4 and zlib API probes; inspect PE imports and execute on Windows with system-only PATH. Existing libc and multiarch tests remain independent. Local Tcl 8.6.16 staging fixture passed for paths with spaces, five headers/archives/notices, existing output, mismatched toolchain, missing archive, colliding header and cleanup (stage script blob c0d5b359d9e6cdfd0f621a48228a5c35152ddd21, test e52bb30cb0de3c81be4f762b05874d57b6fbdeea). Actual cross dependency compilation and Windows runtime are pending CI; no local LLVM-MinGW or complete dependency set. This provides a cross-built dependency prefix, not a native Windows dependency build and not bk.exe. Next: verify all five archives and runtime probe, then consume the prefix in native bk-cli compilation with Tcl and standalone GNU make.

## W06-08b: require a real native Windows AMD64 CLI build

At 2aea567e69894d50f1593df7dcf211cd0a3db0eb all seven workflows passed, including [Windows dependency cross](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49761921203/job/153298681210), [dependency runtime](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49761921203/job/153299457686), [linked sparse files](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49761921203/job/153300523831), and [legacy regressions](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49761921197). Add a required native-cli job after native toolchain and dependency runtime checks. Reuse the pinned/hash-verified native LLVM-MinGW and GNU make downloads; use the manifest-pinned Tcl 9.1 source with upstream documented Visual C++/NMAKE release/install targets (an upstream dependency-only exception, not a BitKeeper build requirement). Compile with the actual staged five static archives, explicit target metadata and native Tcl/GNU make, rejecting sh/bash/cygpath/uname in the restricted build PATH. Require actual bk.exe and version output, AMD64 PE/UCRT checks, reject MSYS/Cygwin and named third-party/compiler DLL imports, and run version -s in both PowerShell and CMD with system-only PATH. Preserve prior jobs and tests; upload the executable and metadata when available. Validation in this turn: fetched exact baseline and upstream Tcl win/README and win/makefile.vc at core-9-1-0, reused the existing native download steps without changes, checked additive workflow structure. No local Windows runner, PowerShell, MSVC or LLVM-MinGW is available; native Tcl build, full CLI compilation/link, import validation and runtime must be confirmed by CI. This is a new strict CI gate, not evidence that the full CLI already builds. Next: diagnose its first concrete failure if any, then run setup/new/commit/changes/get without MSYS. Windows 10 execution remains unverified.

## W06-08b-01: isolate native build PATH from Windows WSL launchers

At 0b9013b9834c4c5b3eac7b1de4ddb1bff7aaaed6 six workflows and five Windows jobs passed, including dependency runtime and linked libc LFS. The [native-cli job 153336524779](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49772761070/job/153336524779) successfully built and installed manifest-pinned native Tcl 9.1.0, but failed in build-windows-cli.ps1 line 33 before make: Unexpected POSIX tool on PATH: bash.exe. The log did not include its resolved path; System32's optional WSL launcher is a plausible cause, not a confirmed identity. Narrow the build PATH to LLVM-MinGW, GNU make and Tcl directories, set COMSPEC to absolute native cmd.exe, clear MAKESHELL, keep the existing POSIX checks, add wsl.exe and log resolved paths on failure. Require a native CMD execution smoke under this restricted PATH. Do not remove or alter runner OS files. Keep the system-only runtime PATH, PE/import validation, Tcl checks and actual CLI build unchanged. Validation: exact source hashes checked, guarded one-to-one replacements, unchanged runtime/build assertions verified; local environment has no PowerShell or Windows runner, so actual isolation and compilation remain pending CI. Next: inspect the first real native CLI build error, or proceed to functional CLI tests if green.

## W06-08b-02: fix direct Windows Shell API declaration and LLP64 date formatting

At b894eae966a6018efaac4f5d37dcaaa74b20436f six workflows and five Windows jobs passed. The [native-cli job 153359108501](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49779341259/job/153359108501) passed the restricted PATH gate, built native Tcl and reached real BitKeeper compilation. Its first fatal error was src/port/gethomedir.c:43: SHGetFolderPath, CSIDL_APPDATA and CSIDL_FLAG_CREATE undeclared; the local FLAGS macro also collided with sccs.h. Include shlobj.h directly (lowercase for case-sensitive cross hosts), use the explicit ANSI SHGetFolderPathA for the existing char buffer and inline the CSIDL flags. Remove the obsolete MSYS SDK workaround for SHGFP_TYPE_CURRENT and the conflicting FLAGS macro. Keep the existing roaming AppData location, directory naming, error handling and BK_TEST_HOME override; known-folder/Unicode migration is not part of this minimal fix. Also fix the confirmed poly.c:521 LLP64 format mismatch by casting the u32 on-disk date to unsigned long for %lu (sccs.h date field and poly.h cmark.oldtime are u32), preserving decimal representation and format compatibility. Validation: checked exact source hashes, actual CI diagnostics, date field types and minimal replacements; no Windows SDK or cross compiler is available in the local environment. Existing native-cli gate will compile the changed translation units, link and execute version smoke; other regression checks remain unchanged. Next: verify CI, fix first subsequent native compilation/link/runtime blocker if any; wider LLP64 warnings and full CLI regression remain open.

## W06-08b-03: use SDK function pointer types for Windows proxy loading

At 32bbf0184f9757999fc0e25226702610a0ec3f82 six workflows and five Windows jobs passed. The [native-cli job 153374012422](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49783508954/job/153374012422) compiled past gethomedir.c and stopped at http_proxy.c lines 389/392/395 with incompatible FARPROC assignments. Use the existing MinGW-w64 wininet.h pfnInternetInitializeAutoProxyDll, pfnInternetDeInitializeAutoProxyDll and pfnInternetGetProxyInfo typedefs and AutoProxyHelperVtbl/AutoProxyHelperFunctions structures (verified in upstream mingw-w64-headers/include/wininet.h). Match callback WINAPI and DWORD/LPDWORD types; use a typed WINAPI pointer for DetectAutoProxyUrl, without converting through void *. Check required exports outside the one-time load block so repeated calls cannot invoke missing pointers. Preserve explicit/environment/registry proxy selection and existing PAC behavior. GitHub code search (default branch, not exhaustive for build/deps) returned http_proxy.c, wapi_intf.c and historical blat.cpp; fetched both latter files at the actual branch SHA and verified their GetProcAddress calls already have explicit typed casts. Microsoft documents InternetGetProxyInfo as unsupported on Windows 11 (https://learn.microsoft.com/en-us/windows/win32/wininet/internetgetproxyinfo); WinHTTP PAC replacement is a separate open compatibility task, not claimed fixed by this compile repair. Validation: exact blob checks and reviewed SDK declarations; no Windows SDK or LLVM-MinGW is installed locally. Existing strict native-cli CI will compile and link the actual code. Next: verify CI, fix further native blockers, then implement WinHTTP migration with dedicated proxy regressions before declaring Windows 11 support.

## W06-08b-04: resolve duplicate bk_mkstemp at native Windows link

At b6ea1f58455225ce1ab9f2f198166e57046fb669 five workflows passed. The [native-cli job 153393879062](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49789477214/job/153393879062) compiled the actual CLI through all sources and failed at ld.lld: duplicate symbol bk_mkstemp, defined in win32/wcrt_intf.c:289 and stdio/mkstemp.c:62. Select the existing Windows-specific implementation on Windows targets only; retain the NetBSD mkstemp on Unix and gettemp/mkdtemp on every platform. Correct the Windows open access mode to read/write and make its descriptor non-inheritable, retaining exclusive creation, binary mode and 0600. Add target selection fixtures, check that each Windows libc archive exports exactly one bk_mkstemp using llvm-nm (AMD64, ARM64, i686), and extend the linked Windows LFS runtime probe to create two distinct temporary files in a mkdtemp directory, verify non-inheritance and read/write, and remove them. The [FreeBSD Tcl 8.6 package job 153393048304](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49789477187/job/153393048304) failed before VM setup at packages.microsoft.com HTTP 403 (APT exit 100); other FreeBSD jobs passed. Treat as infrastructure, not a package regression; new push reruns the workflow without weakening signature verification or repeating the old failed job. Local GNU make selection test planned/checked separately; no local Windows toolchain or runner. Actual link and runtime validation pending new CI. WinHTTP migration and remaining LLP64 warnings stay open.

## W06-09 / W06-10a: audit and exercise the real native CLI

At b43858f9bbbbf33c7880eef9146d2c8e9800fc12 all seven workflows passed. [Native CLI job 153398511877](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49790848096/job/153398511877) printed BK_NATIVE_CLI_OK version=none after actual Windows compilation/link and PowerShell/CMD version smoke. [Linked LFS/tempfile job 153399373171](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49790848096/job/153399373171) passed; all three architecture libc archives passed the symbol check. [FreeBSD build/package](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49790848149) recovered without weakening APT checks. W06-08b verified on Windows Server 2022 AMD64, not yet Windows 10/11 clients. [CLI artifact 16995393879](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49790848096/artifacts/16995393879) is a test binary with version metadata, not a finished installation. Add an independent native-repository job consuming the actual artifact, staging required bkmsg and dspec data only, checking all direct imports against system DLLs/API sets, rejecting named POSIX and third-party DLLs, isolating home/temp and using only the staged binary plus Windows system PATH. Require successful setup/new/commit/changes/get with a known changeset comment and matching retrieved content line. No shell helper or POSIX program staged. Existing native build and regressions unchanged. Validation: reviewed existing cross-FreeBSD CLI smoke, setup.c, dspec-changes, and exact artifact/CI evidence; Windows execution and complete/transitive DLL auditing remain pending CI. Next: diagnose first functional failure or expand to edit/delta/clone and ARM64/i686. WinHTTP migration, GUI and installer remain open.

## W06-10a-01: give hosted Windows repository tests a valid host identity

At 8274418e5bd669246625c40440d8f9638749c337 six workflows passed. In [Windows run 49792905569](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49792905569) the original six jobs succeeded, including native-cli, dependency runtime and linked LFS. The [native-repository job 153407557010](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49792905569/job/153407557010) verified all 18 direct PE imports (advapi32, kernel32, ole32, shell32, user32, ws2_32 and 12 UCRT API-set DLLs), downloaded the actual artifact with a matching digest, and passed version -s. First functional failure: setup reports sane: bad host name "runnervm7itno", requires a fully qualified hostname, then fails its initial commit and reports duplicate IDs. src/sane.c chk_host checks sccs_gethost; src/port/gethost.c honors BK_HOST for this effective identity, while src/gethost.c gethost without -r returns the effective identity. Set BK_HOST=bkci.example.test in the isolated fixture (after clearing inherited BK variables), assert the effective hostname via bk gethost before setup, retain all existing repository and import assertions. No hostname validation, ID uniqueness checks or product code disabled; no runner-wide hostname changes or DNS dependency introduced. A duplicate-ID defect independent of the invalid host has not been ruled out; inspect the next setup log. Native FQDN discovery on domainless Windows and transitive/dynamically loaded DLLs remain open. Local Windows execution unavailable; validation is source inspection and guarded edits against exact blobs, with execution pending CI.

## W06-10a-02: repair LLP64 directory enumeration and expose real commit subprocess failures

At be090271f0ef93c96768422f997360163364b1fa six workflows passed. [Native repository job 153423870603](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49797299518/job/153423870603) verified the effective hostname, then failed setup initial commit with the same duplicate_IDs message. Source inspection of commit.c shows that this message is emitted for any nonzero pclose of bk gfiles -vpC, not proof of duplicate rootkeys. Found a concrete LLP64 defect on the gfiles directory traversal path: src/libc/utils/dirs.c getdir stores the pointer-width _findfirst search handle in long, truncating it on Win64, unlike the already corrected opendir table. Use intptr_t and its failure sentinel, bound the search pattern and reject incomplete enumerations on errors other than normal ENOENT. Extend the existing linked LFS/tempfile probe to require both files and a subdirectory, correct sorted names and type bytes, and reject overlong directory paths. Replace misleading commit message with the actual command/wait status; handle popen failure without assertion, continue to fail on every nonzero child status. After setup failure run direct gfiles in the remaining test repository for diagnostics and rethrow failure. No ID validation or commit gate relaxed. Confirmed source bug, but its causal role in this runtime failure still requires CI. Local Windows toolchain unavailable. Next: verify linked directory probe and native-repository job; if setup still fails, inspect the new child status and direct gfiles output before changing identifier logic.

## W06-10a-03/04: process ABI and directory fixture corrections

At 0ff60f1079df812b05b355d20053097740210505 five workflows passed. [Repository job 153456020843](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49806661811/job/153456020843) confirmed direct gfiles lists four initial files and exits zero; setup aborts at sane.c:116 because pid_t is wider than int. Use intptr_t round trips in system.c and spawn_filterpipeline.c, pid_t in safe_pclose and Windows _waitpid, and check the actual pointer storage capacity in sane. Other process ABI consumers remain subject to audit. [Linked LFS job 153454692564](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49806661811/job/153454692564) failed the extended tempfile test; source inspection of liblines confirms arrays are counted, not implicitly NULL terminated. Check the actual length metadata before indexing and print individual assertion lines, retaining all directory/type checks. [FreeBSD job 153452458937](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49806662137/job/153452458937) failed Ubuntu preflight due to unrelated Microsoft APT HTTP 403. Scope all four VM preflights to the existing signed Ubuntu sources file for update and installation, preserving strict update errors and package signature checks. No system source files modified. Local Windows execution unavailable; CI must verify the fixes. Next: verify native repository and linked LFS, then resume process ABI audit and CLI functionality.

## W06-10a-05: LF/CRLF parser and repository-wide byte audit

At eb84cd97e6bc6b000355f3e810c2afabe1443e4b [native repository job](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49814914378/job/153485788714) passed setup/new/commit and failed changes with missing brace. dspec_collapse recognized only LF v2 headers and left the entire CRLF source uncollapsed. Accept CRLF headers and normalize physical CRLF in the recognized v2 body before parsing; preserve bare CR and escaped sequences. Test actual changes template in LF and CRLF, requiring identical output and the committed marker. Full Git tree inventory: 2175 blobs, 2173 regular files and two symlinks, no submodules, not truncated. No .gitattributes found. Add conservative * -text policy to preserve all committed bytes, without renormalizing historical files; author new ordinary source with LF. Add Tcl byte audit of every tracked regular file against index blob SHA, recording LF/CRLF/bare CR/NUL and reporting nonregular entries separately; run on Linux inventory CI and publish TSV. Local clone unavailable (DNS blocked), so full content audit pending CI, not claimed executed. No automatic rewriting of binary or regression data. Next inspect audit TSV and classify existing CRLF/mixed text where appropriate; verify native changes/get and extend parser coverage.

## W06-10b: native revision and local synchronization regression

At f073b6ed051870775ff19ea0ca640d0f1b1ce135 six workflows passed and one was cancelled. [Native repository job 153582751364](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49842018511/job/153582751364) printed BK_WINDOWS_DSPEC_EOL_OK and BK_WINDOWS_REPOSITORY_OK after setup/new/commit/changes/get; [linked LFS job 153580517510](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49842018511/job/153580517510) printed TEMPFILES/GETDIR/LFS OK. All seven Windows jobs passed. [Inventory job 153577915429](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49842018536/job/153577915429) reported 2175 regular files, two nonregular entries and zero byte mismatches. [Build/package job 153577916618](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49842018557/job/153577916618) (FreeBSD Tcl/Tk 9.1) was cancelled inside VM setup after package work; other nine package jobs passed. No assertion failure demonstrated for the cancelled job; new push revalidates it. W06-10a basic AMD64 repository and LF/CRLF tests verified. Extend the existing isolated native-repository fixture to read the original file revision, edit/delta/commit, verify historical and tip contents, clone by explicit local filesystem path, pull a subsequent source changeset, then commit in the peer and push back. Require matching actual ChangeSet tip keys (bk prs -hd:KEY: -r+ ChangeSet), changed keys for each new commit, and correct file contents in both repositories. Retain the existing restricted runtime PATH, BK_NONET, import audit and all original tests; no shell utilities or network endpoint added. Reviewed existing src/t/t.clone, t.pull-push, t.get-eoln and t.prs command syntax. Local PowerShell/Windows unavailable; runtime validation pending CI. Next: diagnose any local synchronization failure, then full ARM64/i686 build and dynamic/transitive DLL audit. Full line-ending classification, Windows 10/11 client runtime, GUI and installer remain open.

## W06-10b-01: deterministic checkout state for explicit edit regression

At 791c2e2eb695fa86cc06c0d1b29c040024663108 six workflows passed; [native repository job 153619043692](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49852536641/job/153619043692) passed base operations, LF/CRLF, get, prs (revision 1.1 and actual ChangeSet key), then `bk edit -q file.txt` returned 1 without diagnostics. Source review: configvars.def defines CHECKOUT fallback none but setup default edit; setup.c mkconfig/config_loadSetup installs that default, -F supports name=value overrides; delta.c CO_EDIT/CO_LAST deliberately retains the writable file and edit state; slib.c sccs_get rejects an already writable regular file for explicit edit (silent under -q), protecting existing work. This is a verified flaw in fixture assumptions, and the precise runtime state before the previous failure was not logged. Select explicit checkout=get via setup -Fcheckout=get and clone --checkout=get (existing t.checkout-edit and t.setup cover these syntax/semantics). Assert effective configuration and native READONLY state after initial commit, before/after each explicit edit, after each subsequent commit and after clone. Remove quiet mode from edit/delta/commit and clone in the extended fixture. All revision content and tip-key comparisons remain unchanged; no production edit protections bypassed or changed. Windows runtime unavailable locally; CI to verify the proposed diagnosis and complete delta/clone/pull/push. If readonly assertion fails, inspect delta.c saveGfile/chmod and native file state before modifying core. Next: verify all synchronization markers, then ARM64/i686 and transitive DLL audit.

## W06-11a: full i686 and ARM64 CLI cross-build on native Windows host

At 5f7a1ea61c9ae8282a96e0302c87937301d9671c all seven workflows passed. [Native repository job 153657290272](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49863578577/job/153657290272) printed BK_WINDOWS_DSPEC_EOL_OK, REPOSITORY_OK, DELTA_OK, CLONE_OK, PULL_OK, PUSH_SENT and SYNC_OK. W06-10b closed for AMD64 Windows Server 2022. Add independent i686/aarch64 dependency and CLI job matrices, using existing pinned LLVM-MinGW UCRT downloads, five manifest-pinned static dependency builds, target-specific artifact prefixes, explicit compiler and resource compiler, native Tcl and GNU make with restricted PATH. Keep existing AMD64 jobs and regression gates intact. Distinguish host generator compiler x86_64 from target compiler; verify staged dependency host key and PE machine, UCRT, no forbidden runtime imports. i686 version smoke under WOW64 plus actual target-linked sparse-file regression; ARM64 cross-only with explicit switch, no runtime claim. Fix libc mopen whole-file size truncation before assigning st_size to size_t; reject negative or unrepresentable regular file sizes with EOVERFLOW, retain empty/nonregular handling. Linked 32-bit probe requires failure on a 5 GiB sparse file, not truncation. No Windows runtime available locally; new jobs pending CI. Next verify actual ARM64/i686 build and i686 LFS, then execute full repository suite on i686 and ARM64 runner when available, audit transitive DLLs, then GUI. Client Windows 10/11 and ARM64 runtime still unverified.

## W06-11b: actual i686 and ARM64 repository and libc runtime

At 2a3a584e6d68ed25afe7314806eb71630261a099 all seven workflows and all eleven Windows jobs passed. [i686 job 153697481321](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49875394751/job/153697481321) printed BK_WINDOWS_MOPEN_OVERFLOW_OK, BK_WINDOWS_LFS_OK and BK_NATIVE_CLI_OK arch=i686; [ARM64 job 153697481342](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49875394751/job/153697481342) printed BK_WINDOWS_CROSS_CLI_OK arch=aarch64; [AMD64 repository job 153700947264](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49875394751/job/153700947264) printed REPOSITORY_OK and SYNC_OK. W06-11a verified. Repository is public and current GitHub hosted runner documentation lists windows-11-arm for public repositories (https://docs.github.com/en/actions/reference/runners/github-hosted-runners). Add target repository matrix on Windows Server 2022 AMD64/WOW64 for i686 and Windows 11 ARM64 for aarch64, consuming the already verified per-target CLI and dependency artifacts, not recompiling on runtime runners. Compile linked libc probe for ARM64 before returning from CrossOnly. Require expected OS architecture, exact target PE format and machine, UCRT, direct system DLLs (SysWOW64 for i686), execute five-dependency probe and linked libc sparse-file tests on both architectures, require i686 overflow marker, and run unchanged repository lifecycle with architecture-specific success marker. AMD64 regression remains unchanged except shared strengthened PE/OS verification. Runtime validation pending CI, no Windows environment locally. No client Windows 10 coverage yet; transitive/dynamically loaded DLL audit, GUI and installer remain open. Next verify actual ARM64/i686 runtime and diagnose first failure if any, then W06-12.

## W06-12a: concrete PE dependency closure and dynamic-loader inventory

At 4534564d23fff1987a28302cef0e7cd28b1ebc48 all seven workflows and all thirteen Windows jobs passed. [ARM64 native Windows 11 job 153741775114](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49886986284/job/153741775114) reported target=aarch64 os=Arm64 shell=Arm64, DEPS_OK, LFS_OK, SYNC_OK and ARCH_REPOSITORY_OK; [i686 WOW64 job 153741775118](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49886986284/job/153741775118) reported DEPS_OK, MOPEN_OVERFLOW_OK, LFS_OK and ARCH_REPOSITORY_OK; [AMD64 job 153742083257](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49886986284/job/153742083257) reported ARCH_REPOSITORY_OK. W06-11b closed on those runner OSes. W06-12a adds a native-host PowerShell/.NET PEReader traversal of concrete ordinary and delay-load imports, cycle detection, root cross-check against independent LLVM readobj, correct System32/SysWOW64 lookup, reports per-target TSV with module/import/kind/resolution/path. Reject forbidden DLLs and missing required concrete imports; record unresolved OS delay imports and API-set contracts explicitly, not pretend that API-set host resolution or runtime dynamic loading was verified. Add source inventory tags dynamic-loader and dll-literal to existing C/C++ scanner. Retain all previous repository tests; separate actual dynamic runtime module trace still required (including API-set host mapping and child processes). Local Windows/PowerShell execution unavailable; CI will validate parser and reports. Next inspect closure and dynamic-loader reports; trace runtime loader and remediate any non-system dependencies before GUI. Windows 10 and AMD64 Windows 11 client OS remain unverified.

## W06-12a-01: recognize non-DLL PE import filenames

At f07e28803df798f22202edfa370ccaa792d07e98 six workflows passed; Windows had ten successful jobs and three failed repository jobs. [AMD64 153757965875](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49891515466/job/153757965875), [i686 153757410413](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49891515466/job/153757410413), [ARM64 153757410426](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49891515466/job/153757410426) all stopped in the new audit at `Invalid DLL import name: winspool.drv`. i686/ARM64 dependency and LFS tests passed before audit; repository tests were not reached in this run. This is a defect in the audit's name restriction, not evidence of a BitKeeper runtime defect. Windows imports can name PE modules with non-DLL suffixes. Validate bare non-device filenames with a suffix instead of requiring .dll; reject separators, ADS, traversal, whitespace, reserved device names, and retain concrete resolution only in target system directory, recursive parsing and required-import checks. Broaden forbidden dependency prefixes across suffixes, and compare root import names across suffixes. Add positive/negative filename fixtures and persist partial traversal TSV on parsing failure with failing module diagnostic. No production code change; no reduction of dependency checks. Local PowerShell unavailable; CI validation pending. Next verify concrete closure reports before runtime dynamic-loader tracing.

## W06-12a verified; CI infrastructure registry recovery

At 55c2230fc3ce3af49f2814e7af73a18a6848863a all 13 Windows jobs and Windows source inventory passed. [AMD64 153774343984](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49896634502/job/153774343984): 209 modules, 7950 edges, 6392 API-set contracts, 1522 system edges, 36 unresolved delay edges; [ARM64 153775242095](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49896634502/job/153775242095): 242 modules, 9753 edges, 7876 contracts, 1823 system edges, 54 unresolved delay edges; [i686 153775242196](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49896634502/job/153775242196): 200 modules, 7481 edges, 6010 contracts, 1427 system edges, 44 unresolved delay edges. All emitted PE_CLOSURE_OK and ARCH_REPOSITORY_OK; no forbidden or unresolved required import edges. W06-12a concrete PE traversal verified; API-set host mapping and runtime loading are not established by this result.

Five other workflows failed before checkout/build at Docker Hub debian:trixie container initialization. Failed jobs retried once, with same infrastructure failure: [cross FreeBSD 153788979948](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49896634550/job/153788979948) unauthorized incorrect username or password; [Linux cross 153788987969](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49896634514/job/153788987969) unauthorized; [legacy 153789006707](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49896634599/job/153789006707) too many failed login attempts; [build/package 153789026116](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49896634450/job/153789026116) same; [reproducibility 153789043463](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49896634472/job/153789043463) unauthorized then throttled. Native FreeBSD package jobs passed. Stop blind retries. Use the Docker Official Images namespace in Amazon ECR Public (https://gallery.ecr.aws/docker/; https://gallery.ecr.aws/docker/library/debian) for the same trixie tag in all ten Debian container declarations, including manual baseline. No credentials, distro change, test exclusions or changes to build commands. Image availability for this tag and runner architectures remains to be demonstrated by CI; no local registry pull available. Existing rolling-tag policy unchanged, not a byte-pinned image claim. Next: verify container startup and original test gates; proceed with W06-12b runtime loader measurement after infrastructure is restored.

## W06-12b: observe DLLs actually loaded by native Windows CLI

The native repository regression now runs each staged `bk.exe` command
through a CI-only Windows debugger. It records process image and DLL load
events for the command and its descendants, including modules freed before
exit. AMD64 and ARM64 use native collectors. The i686 CLI runs under WOW64
with an AMD64 collector so the trace can also observe native child processes.
The workflow keeps per-architecture UTF-8 traces even if the tests fail.
No collector or fixture is staged alongside the CLI.

The gate requires resolved module paths and rejects DLLs outside Windows'
System32, SysWOW64 and WinSxS directories. Non-system process images are
limited to the staged executable. POSIX and unwanted compiler/library
runtimes are rejected by name as well as by location. A fixture loads and
immediately frees a non-system DLL in a child process. The test requires the
trace to find it and the policy to reject it, and checks quoted arguments,
captured output and exit-code forwarding. The original CLI behavior checks
still verify the full local repository lifecycle.

The log lists concrete runtime DLL names absent from the static PE closure,
which may include loader-selected hosts and modules loaded at runtime. It
does not identify the host of each API-set contract, prove that all optional
delay imports were exercised, or cover GUI, network-only paths or other
Windows versions. The next step after native CI verification is W07 Tcl/Tk GUI.

### W06-12b-01: give the uniq server its own traced lifetime

CI #56 passed the dynamic DLL fixture on AMD64, i686 and ARM64, but all
three jobs timed out tracing `bk setup`. The usual `uniq_server` is a
detached descendant with a ten-minute idle lifetime. A per-command trace
must not wait for that server to time out. Start the regular server under a
separate collector with a private test database; use the existing loopback
readiness handshake and require an acknowledged `uniq_server --quit` at
the end of the repository scenario. Audit both traces, keep both artifacts,
and leave the CLI commands, DLL policy and per-command timeout unchanged.

## W07a: native Windows Tcl/Tk preview

The AMD64 Windows job builds matching Tcl and Tk releases from the pinned
archives with upstream MSVC/NMAKE and assembles the BitKeeper scripts and
images using Tcl 8.6+ alone. The Unix GUI generator uses the same assembler;
the historical output was compared byte for byte. The CLI-only artifact
remains independent. The preview holds a private runtime beside `bk.exe`,
compiled help and the relevant Tcl, Tk and third-party notices. Explicit
interpreter overrides still win, and a CLI-only Windows build can still
fall back to system Tcl/Tk.

The CI smoke test relocates the preview under a path containing spaces,
removes inherited Tcl/Tk and POSIX setup, checks the Tcl and Tk versions,
and opens and closes real `bk msgtool` and `bk helptool` windows belonging
to its own Wish executable. The preview is uploaded only after the gate
passes. This step does not package or validate the GUI on i686/ARM64, cover
all GUI tools or replace the existing Windows installer.

## W07b: native i686 and ARM64 Tcl/Tk GUI preview

At d3f04299892c890a501f365ba0f1203ef506f5b1 all seven workflows and all fifteen Windows jobs passed. [AMD64 GUI 154131191917](https://github.com/lukascernohorsky/bitkeeper/actions/runs/50001440574/job/154131191917) emitted NATIVE_GUI_OK tcltk=9.1.0, GUI_REPO_DIFF_OK, GUI_REPO_COMMIT_CONFIRMED and GUI_REPO_OK. Runtime CLI trace [AMD64 154131004353](https://github.com/lukascernohorsky/bitkeeper/actions/runs/50001440574/job/154131004353), [ARM64 154131058797](https://github.com/lukascernohorsky/bitkeeper/actions/runs/50001440574/job/154131058797), [i686 154131058815](https://github.com/lukascernohorsky/bitkeeper/actions/runs/50001440574/job/154131058815) passed PE closure and runtime fixture plus 51 roots/55 children; respectively 3218/3241/3854 DLL load events and 35/36/40 unique names. W06-12b and W07a validated for these tested paths, not all GUI/network paths. Add independent GUI jobs for i686 on WOW64 and ARM64 on the actual Windows 11 ARM64 runner. Use existing manifest verification and upstream NMAKE, select architecture-specific VS component/vcvarsall and MACHINE, retain default AMD64. Validate PE machine in installed shells and every staged EXE/DLL, including extension packages, and verify Tcl pointer size and correct relocated interpreter. Run unchanged real dialog/help/diff/check-in/repository check suite, publish per-architecture previews only on success. No MSYS, no new upstream fork. CI pending; native Windows toolchain not available locally. Next verify multiarch GUI, address upstream architecture build issues if any, audit GUI dynamic dependencies and complete notices/installer and removal of legacy MSYS. Windows 10 and AMD64 Windows 11 client not yet covered.

## W07c-01: trace native GUI runtime and enforce exact staged module paths

At 59627a85aa61f9a3387a2d8e363c34d3b45d8c93 all seven workflows and all seventeen Windows jobs passed. GUI jobs [AMD64 154194112447](https://github.com/lukascernohorsky/bitkeeper/actions/runs/50020010533/job/154194112447), [ARM64 154194112502](https://github.com/lukascernohorsky/bitkeeper/actions/runs/50020010533/job/154194112502), [i686 154194112537](https://github.com/lukascernohorsky/bitkeeper/actions/runs/50020010533/job/154194112537) each verified eight PE images, Tcl/Tk 9.1.0, real GUI diff and commit, and GUI_ARCH_OK. W07b verified. Reuse existing architecture-appropriate CLI debug collector outside the relocated GUI preview. Trace Tcl/Tk initialization, public dialogs, help, repository CLI and driven diff/commit, including descendants. Use separate proven loopback handshake and traced uniq_server lifetime. GUI-specific policy admits only exact staged private DLLs and shell EXEs, with narrowly scoped exception for staged Tcl zlib1/libtommath; CLI policy unchanged, other POSIX/compiler/third-party dependencies forbidden even inside stage. Require actual observed private shells/core DLLs and reject synthetic same-name zlib outside stage. Report MSVC runtime names for packaging review; retain actual TSV even on failure. No tracer packaged, no production code changes. Windows execution unavailable locally; CI to verify GUI traces, then inspect MSVC redistributable requirements and complete license notices before installer/MSYS removal. Coverage remains limited to exercised GUI paths, not all GUI/network tools or client Windows versions.

## W07c-02: propagate and validate Windows distribution notices

At 41b662bb907ec6c768dd123a73edfe8ab57f239a all seven workflows passed after the single ECR-throttled FreeBSD cross job was retried; [FreeBSD cross](https://github.com/lukascernohorsky/bitkeeper/actions/runs/50025854617) cross 154234981623 and native execution CLI 154236031341 / GUI 154236031347 passed, [build/package](https://github.com/lukascernohorsky/bitkeeper/actions/runs/50025854656) passed. All 17 Windows jobs passed; [AMD64 GUI 154213793055](https://github.com/lukascernohorsky/bitkeeper/actions/runs/50025854692/job/154213793055), [ARM64 154213816215](https://github.com/lukascernohorsky/bitkeeper/actions/runs/50025854692/job/154213816215), [i686 154213816105](https://github.com/lukascernohorsky/bitkeeper/actions/runs/50025854692/job/154213816105) each traced 22 roots/80 children, 3169/3205/3783 DLL load events and 77/81/82 unique DLL names respectively, emitting GUI_RUNTIME_OK. All reported vcruntime140.dll in addition to Windows msvcp_win.dll and msvcrt.dll. W07c-01 verified for exercised GUI paths. CLI output previously omitted notices from its five manifest-verified static dependency prefixes; GUI preview copied only four Tcl/Tk notices plus project LICENSE/NOTICE. Add shared PowerShell notice validation, require all previously audited named static notices from actual build prefix, copy them byte-for-byte together with project and GNU notices and exact sources.lock/toolchain key. GUI validates the same CLI artifact, copies all of its notices, adds ten previously audited Tcl/Tk archive paths including nested notices. Generate deterministic SHA-256 ledger in each output; require complete and matching ledger after artifact download and GUI relocation. Negative fixture modifies then deletes actual LZ4 library notice and verifies rejection before exact restoration. CI-only probes remain outside preview. No claim of full file-level licensing clearance or MSI/VC redistributable redistribution rights. MSVC runtime dependency remains open: choose supported redistributable prerequisite or verified upstream build option; do not copy DLL from runner. Local PowerShell unavailable; CI to verify. Next validate notices, resolve MSVC runtime distribution, then W08 legacy MSYS removal and W09 installer.

## W07c-03a: rebuild Tcl's bundled Windows dependency DLLs from source

At 7d9a8825bcf822e022d9cd4dd7f2125559ec4129 all seven workflows and all seventeen Windows jobs passed. [Windows run](https://github.com/lukascernohorsky/bitkeeper/actions/runs/50035114322): AMD64 GUI 154245629123, ARM64 GUI 154245792247, i686 GUI 154245792308 each emitted NOTICES_OK gui=False files=24, gui=True files=34, NOTICE_FIXTURES_OK, and GUI_RUNTIME_OK. [Build/package](https://github.com/lukascernohorsky/bitkeeper/actions/runs/50035114272) also passed. W07c-02 verified. Upstream Tcl 9.1.0 win/makefile.vc and win/rules.vc describe OPTS=nomsvcrt for static Tcl builds; shared modules can exchange CRT objects, and blindly switching shared DLLs to separate static CRTs risks ABI incompatibility. Retain the upstream shared CRT for now. Source review at core-9-1-0 shows the shared Tcl build copies zlib1.dll/zdll.lib and libtommath.dll/tommath.lib from compat/zlib and libtommath architecture directories (win32/win64/win64-arm). Those are prebuilt files even though the archive is SHA-256 verified. Remove the selected prebuilt pairs in the extracted work tree before building; use upstream zlib win32/Makefile.msc (shared DLL and import library) and upstream libtommath makefile.msvc (static object archive with /MD) plus link /DLL /DEF:tommath.def /WHOLEARCHIVE to regenerate the shared DLL/import library using the same MSVC architecture and shared CRT. Tcl NMAKE then consumes only the rebuilt pairs. Check machine type and compare installed DLL hashes with freshly built copies; propagate both hashes to GUI preview and verify after relocation. Add Tcl zlib/gzip/CRC32 and bignum arithmetic regression at build and under existing GUI runtime trace; require actual loading of both staged DLLs. No changes to pinned upstream archive or Tcl/Tk public ABI; no Perl or MSYS. Local Windows toolchain unavailable: CI must establish actual source build/export compatibility and runtime results. Keep vcruntime140.dll explicitly unresolved as a supported redistributable prerequisite; do not copy it from runners or claim static CRT removed. Next: verify this source build, resolve supported VC runtime deployment, then W08 and W09.

## W07c-03a-01: match Tcl external LibTomMath ABI, not its embedded variant

At a5c840bee9ebbc052bc24e8a31b8bbb28103e3f7 six workflows passed; [Windows](https://github.com/lukascernohorsky/bitkeeper/actions/runs/50043062477) failed in native-cli 154271388470, i686 154270713740 and aarch64 154270718635 before BitKeeper compilation. zlib DLL/import library built successfully; LibTomMath failed C1083 in tommath_private.h:9 (tclTomMath.h missing). All three builder jobs were AMD64 host Tcl, not three target Tcl builds. Verified Tcl core-9-1-0 libtommath/tommath_private.h selects tclTomMath.h unless TCL_WITH_EXTERNAL_TOMMATH; generic/tclTomMathDecls.h changes allocators to Tcl and renames symbols. win/rules.vc selects external TomMath and MP_64BIT for shared AMD64/ARM64 Tcl; bundled tommath.h requires GNU-style 128-bit arithmetic for that mode. Adding an include or default MSVC 32-bit digits would break the external ABI. Use the actual upstream libtommath/makefile.mingw in already verified LLVM-MinGW UCRT Linux cross jobs, compiling the same SHA-256-verified Tcl archive's source, with explicit MP_64BIT or MP_32BIT and original tommath.def. No change to library source or exports. Build and verify a linked ABI probe checking real two-digit storage across the DLL boundary, plus PE format/exports and no POSIX/compiler DLL imports. Store target DLL, probe, export report and archive/DEF/DLL/probe hashes with existing dependency artifacts. Both multiarch CLI builders consume AMD64 host Tcl input; GUI consumes matching target input, checks provenance and machine and executes probe, then generates MSVC import library using upstream DEF. Existing zlib source build, Tcl arithmetic/compression, SHA-256 DLL propagation, GUI trace and all regression gates retained. The source-built DLL is produced by CI, not copied from upstream prebuilt archive. Upstream Unlicense (libtommath/LICENSE) and Tcl license.terms retained; no relicensing or source modification. Linked compiler runtime provenance/licensing remains a separate release audit item. MSVC Redistributable remains unresolved. Local Windows execution unavailable; cross and native CI must verify this correction.

## W07c-03a-02: guarded Clang binary64 support and isolated Tcl dependency jobs

At 870e9ae5ba22f514828ef169bcfcc66d6c01b053 six workflows passed; [Windows run 50055022144](https://github.com/lukascernohorsky/bitkeeper/actions/runs/50055022144) failed in cross jobs ARM64 154310912722 and i686 154310913387 at linker undefined mp_set_double/_mp_set_double. Both logs show bn_mp_set_double.c:44 warning that the function is available only on IEEE754 targets. All compilation units completed. AMD64 154310913522 failed before Tcl extraction on SourceForge HTTP 504. The verified Tcl 9.1.0 source guards the implementation with __STDC_IEC_559__ or __GCC_IEC_559, neither advertised by this Clang invocation. Keep the existing algorithm and DEF export. Apply vendor/patches/tcl-libtommath-clang-ieee754.patch only to the fresh verified archive (no fuzzy patch); extend the condition solely for Clang Windows targets with binary64 compile-time size/radix/mantissa/exponent checks. Original upstream Unlicense header retained and local modification marked. Native ABI probe now checks actual 1.0 and negative-zero bits and mp_set_double on positive/negative fractions, signed zero, +/-2^60, infinity and NaN; unchanged digit ABI test. Require mp_set_double export and record/verify patch SHA-256. Vendor curl retries transient HTTP errors within bounded time, with original HTTPS and archive hash validation intact. Isolate three Tcl LibTomMath cross builds into tcl-tommath-cross matrix jobs, with separate artifacts and explicit needs; existing five-dependency builds and runtime tests no longer fail because of Tcl cross compilation. Host Tcl consumes x86_64 output, GUI consumes target output. No reduction of prior test coverage. Local validation limited to patch application/syntax and fixture inspection; actual Windows execution remains CI-gated. Next: verify all three jobs and native ABI tests, Tcl/Tk full GUI, then MSVC redistributable strategy and W08.

## W07c-03a-03: remove obsolete zlib DLL base address

At cce00e76485f3668c2f76ad2d61b1f706504e02f six workflows passed and [Windows run 50071114236](https://github.com/lukascernohorsky/bitkeeper/actions/runs/50071114236) passed 19/20 jobs. All three separate Tcl LibTomMath cross builds passed (AMD64 154366584590, ARM64 154366584681, i686 154366584880; digit bits 60/60/28). Native ABI and IEEE 754 probes succeeded, including ARM64 GUI job 154371461634 before zlib compilation. AMD64 GUI 154371461570 and i686 GUI 154371461563 emitted SOURCE_DEPS_OK, NATIVE_DEPS_OK, GUI_REPO_OK and GUI_RUNTIME_OK. ARM64 GUI alone failed on MSVC LINK LNK1355 (invalid base address 0x5A4C0000; ARM64 images require a base at or above 4GiB). Upstream Tcl core-9-1-0 compat/zlib/win32/Makefile.msc contains exactly one such option in the shared-library recipe. Remove only that exact option from the freshly manifest-verified extracted ASCII makefile, marking the local alteration, retaining all other original bytes and line endings, and fail if the expected upstream context changes or an explicit base remains. Apply consistently to all architectures (AMD64 linker had previously warned about the low base). Use the modern linker's default, without disabling ASLR or changing zlib C code/exports. After verifying installed DLL identity, require PE dynamic-base flag and nonempty base relocation directory; for 64-bit require PE32+ and image base >=4GiB. Emit BK_WINDOWS_ZLIB_IMAGE_BASE_OK. No test removed. Original zlib license and copyright retained; vendor/LICENSES.md documents the build-only alteration. Source context and unique token verified; native linker/PowerShell execution requires CI. Next: verify all GUI jobs and source-built DLLs, then resolve MSVC runtime deployment and remove legacy MSYS only after verified replacements.

## W07c-03b-01 / W09 prerequisite inventory: classify all native GUI PE imports

At 6a816d7f75f0865b8acabf3deebc3c431e0a583d all seven workflows and all 21 Windows jobs passed. [Windows run 50111773899](https://github.com/lukascernohorsky/bitkeeper/actions/runs/50111773899): AMD64 GUI 154514605979, ARM64 GUI 154514605898 and i686 GUI 154514605871 emitted ZLIB_IMAGE_BASE_OK (0x180000000/0x180000000/0x10000000), SOURCE_DEPS_OK, NATIVE_DEPS_OK, GUI_REPO_OK and GUI_RUNTIME_OK. All reported vcruntime140.dll; ARM64 consumer 154517398533 passed with first_install=False. W07c-03a-03 and W08 bundled MSYS removal verified for exercised CLI/GUI paths. Do not equate that with first-install or full Windows compatibility coverage. Reuse unchanged CLI PE import parser via shared windows-pe-imports.ps1. Add GUI inventory of every staged EXE/DLL, including extension images, with machine verification, unique private names and explicit providers (private, API-set contract, Windows system, VC v14 redistributable). Require direct vcruntime140.dll in the GUI but not CLI, reject other compiler/POSIX runtime imports and missing required imports, report optional missing delay imports, verify matching native system directory and non-ARM64 redistributable machine. ARM64 system/hybrid image loading remains covered by native regression. Store deterministic gui-imports.tsv, independently compare after relocation and test tampered ledger and provider classifier. No bundling or downloading new runtime DLLs, no install side effects. Existing signed Microsoft redistributable procedure remains documented. Actual native CI pending; no local Windows PowerShell/toolchain. Next: verify direct prerequisite evidence, generalize clean desktop consumer gate for x64/i686, then native installer with safe install/update/uninstall and explicit prerequisite handling. Full license review of static compiler runtime and clean Windows 10/11 client validation still open.

## W07c-03b-02 / W09a prerequisite: independent consumer validation on all targets

At 707cc7e63a40faab6dd2eaefa0b6443de5eaff2d all seven workflows and all 21 Windows jobs passed. [Windows run 50128396444](https://github.com/lukascernohorsky/bitkeeper/actions/runs/50128396444): AMD64 GUI 154574374941 audited 8 images/102 import edges, i686 154574375035 8/101, ARM64 154574375049 8/101; all required exactly vcruntime140.dll, installed version 14.52.37029.0 (runner observation, not minimum). All passed GUI_IMPORT_LEDGER_OK, GUI_IMPORT_FIXTURES_OK, GUI_RUNTIME_OK. ARM64 consumer 154576931567 passed first_install=False. Generalize the existing consumer gate to all three artifacts in independent jobs, retaining ARM64 entry point as wrapper. New read-only windows-prerequisite.ps1 selects System32/SysWOW64 by package architecture, verifies native host and non-hybrid target PE, reports actual DLL version and official Microsoft link, and runs an isolated bounded Tcl startup probe with system-only PATH, no Tcl library overrides, noninteractive loader error handling and exact version verification. Preserve the explicit clean desktop gate: matching runtime must be absent and Tcl must return STATUS_DLL_NOT_FOUND before installing a valid Microsoft-signed offline redistributable; recheck and run all GUI regressions after successful setup; restart/other errors fail gate. Hosted jobs never install or uninstall system prerequisites. Prevalidate native layout, notices and dependency hashes, reject bundled runtime/CI executable; original GUI test independently verifies import ledger. No source or license changes to dependencies. Local Windows PowerShell unavailable: CI must verify the new probe and consumer matrix; true first install remains a manual disposable desktop gate. Next W09a implement per-user install/update/uninstall with exact payload inventory and prerequisite checks; retain open W08b shell integration and full release license review. No claims of native i686 on 32-bit Windows or first-install client x64 Windows 10/11 coverage.

## W07c-03b-02 verification and legacy trigger output regression

At aa2972a5a34d6a487f33a269e3d63f45f60cfe79 [Windows 50135302659](https://github.com/lukascernohorsky/bitkeeper/actions/runs/50135302659) passed all 23 jobs, including independent i686 154601765563, AMD64 154601766684 and ARM64 154601766685 consumers. Five other workflows passed. [Legacy regressions 50135302660](https://github.com/lukascernohorsky/bitkeeper/actions/runs/50135302660) object job 154599585622 passed; in-tree job 154599584863 failed only t.triggers "Pull w/trivial triggers" at 19:30:11 UTC: expected post-outgoing header was replaced by a blank line, but its @trigger fired message and following post-incoming header were present. Existing test normalization handles some takepatch progress interleaving; original raw pull.out was not included in the uploaded logs. Source inspection found runTriggers writes header, optional file/status, and newline via separate fprintf calls, while local bkd post-outgoing runs concurrently with takepatch on shared stderr and progress_frame emits CR-delimited bars using a single write. This is a credible race, not a proven raw-byte reconstruction. Assemble the unchanged header string and emit it with one writen on stderr after fflush, retaining stdio path for protocol/GUI/log files and GUI exit message. Keep strict trigger checks; on mismatch print actual pull.out bytes using od before cmpfiles so further diagnosis has evidence. No change to trigger execution, exit behavior, remote protocol content or expected output. Native local full build unavailable; CI must verify both legacy layouts and Windows. Do not start W09 install transaction until regression is green. Clean first-install desktop validation remains open.

## W09a-01: managed Windows package installation

Reference snapshot [74f05bd8](https://github.com/lukascernohorsky/bitkeeper/commit/74f05bd83ff89b6ccce2108f8ba225bad934917a) passed all seven workflows, including both Debian CLI regression layouts ([#146](https://github.com/lukascernohorsky/bitkeeper/actions/runs/50230866016), 381 tests per layout). Retain it on the stable/ci-2026-12-18 reference branch. The strict t.triggers normalization now recognizes the existing zero-merge summary without hiding trigger interleaving.

Implement a native PowerShell 7 per-user installer in the GUI archive. Stage a complete, sorted SHA-256 file/directory ledger after validation; remove empty packaging directories before inventory because artifact ZIPs omit them, and preserve hidden package files in uploads. Install to LOCALAPPDATA by default, check the selected PE architecture and VC runtime and execute a bounded Tcl loader probe before publishing. Update and uninstall require a matching receipt and unchanged inventory; reject foreign data and reparse points; use a distinct adjacent directory and a serialized rename with rollback attempt. Do not edit the registry/PATH, redistribute the VC runtime or alter repositories. The checksum inventory does not authenticate the publisher; recovery after abrupt termination is manual. Independent consumer jobs exercise installation, replacement, uninstall, source/destination corruption and architecture/lock/junction rejection across all three package architectures without a compiler. Full native execution remains CI-gated (no local Windows PowerShell); genuine clean Windows desktop first-install, signed distribution, graphical installer and shell integration remain open.

## W09b-01: native bootstrap and private Tcl/Tk graphical setup

W09a passed all seven workflows at cbad725e, including all 23 [Windows jobs](https://github.com/lukascernohorsky/bitkeeper/actions/runs/50233505250); independent consumer logs confirm install/update/uninstall and GUI_RUNTIME_OK for AMD64/i686/ARM64 (210 staged files, first_install=False). W09b-01 precedes shell/registry integration so the setup frontend can be tested independently. Compile setup.exe with the existing target LLVM-MinGW UCRT toolchain. Stage it in each GUI archive, verify its machine and classify its imports separately from downstream Wish (no direct private Tcl/Tk or VC Redistributable imports by setup itself). Launch absolute private Wish with environment isolation and correct UTF-16 argument quoting; report loader errors using a Win32 dialog before relying on Tk. The Tk setup window calls the same W09a PowerShell 7 backend and keeps the safe inventory/transaction checks, including old W09a installations. It opens without system Tcl/Tk and does not require PowerShell to display the window, but installation operations use native PowerShell 7. A missing shared VC prerequisite still prevents Wish startup; no DLL is redistributed or downloaded implicitly. Consumer jobs trace the isolated bootstrap, verify actual private modules, reject incomplete packages and exercise the real GUI buttons. Native Windows compilation and execution remain CI-gated; clean-desktop first-install, Start menu and installed-apps registry integration remain open.

## FreeBSD: versioned Tcl interpreter for provider regression

The native FreeBSD build/package job on 25 December 2026 reached the
legacy provider comparison after both builds succeeded, but its Tcl
reference fixture could not invoke unversioned `tclsh` (exit 126).
Export the already selected system `TCLSH=/usr/local/bin/tclsh8.6`
and `WISH=/usr/local/bin/wish8.6` for the whole guest test shell rather
than only the configure command. Check that both are executable before
building. This does not add a runtime dependency or change the reference
comparison. The separate Docker pull data-limit failures occurred before
compilation and are not addressed by this change.

## Current FreeBSD qualification baseline (25 December 2026)

New native tests use FreeBSD 15.2-RELEASE (or later RELEASE, with patch
levels), checking both running kernel and installed userland before tests.
The VM action is pinned to [v1.6.1](https://github.com/vmactions/freebsd-vm/releases/tag/v1.6.1).
Cross compilation targets FreeBSD 15.2 with the official
[release manifest](https://raw.githubusercontent.com/freebsd/freebsd-ports/main/misc/freebsd-release-manifests/files/MANIFESTS/amd64-amd64-15.2-RELEASE)
SHA-256 for base.txz; configure also checks the 15.2 sysroot version.
The older explicit 15.0 cross option is historical manual compatibility,
not a new CI lane. Earlier 15.0/15.1 successes remain historical evidence.
Real native and cross 15.2 CI qualification is pending.

## Native object-directory provider qualification

Both native Linux configurations (default and experimental system
libcrypto) now share the conditional production object list. Two independent
object directories were built from one read-only source snapshot; staged
CLI installs were moved before smoke tests. Real linked providers passed
the ordinary compatibility and reciprocal repository/BAM tests. The
default remains TomCrypt, the alternate still retains the necessary
legacy TomCrypt/TomMath dependencies, and Tcl's bigint library is separate.
The native FreeBSD 15.2 workflow includes the same qualification next;
cross builds, Windows, macOS and LibreSSL remain outside this mode.

## Defensive artifact qualification (Linux)

The offline `scripts/check-elf-hardening.sh READELF EXECUTABLE` check
inspects a dynamically linked Linux CLI executable without running it.
It requires an ELF DYN executable with an interpreter and the PIE flag,
a non-executable stack and a RELRO segment. Reader errors, empty results
and missing required evidence fail the check. It separately reports
immediate binding and a stack-protector runtime reference; neither is
proof of comprehensive memory safety. A RELRO segment alone is not full
RELRO. The Debian AMD64 package job checks the installed executable
before the existing functional smoke test. The portable `make test-build`
fixture exercises the reader's error handling and missing-property cases.

This is the initial static artifact gate, not a penetration test or a
complete security qualification. Further acceptance work includes
normal regression cases under supported sanitizers, installed-file
permissions, dependency and notice inventories, package integrity, and
ordinary HTTP transport smoke using a disposable local repository and
loopback-only service. HTTP fixtures must not depend on external hosts
or real credentials. Report platform-specific unsupported checks as
not run; never count a missing test as a pass. FreeBSD 15.2-RELEASE or
later is the minimum for new FreeBSD tests; native FreeBSD, Windows and
macOS binary hardening require their own platform-specific evidence.

The same Debian AMD64 job now inspects the extracted package's file
metadata before installation. `scripts/check-staged-permissions.sh STAGE
usr|usr/local` checks the minimum executable, help and notice layout,
including valid gzip-compressed notices, and rejects group-/world-writable
ordinary package entries, unexpected set-ID files and special filesystem
entries. It does not execute the package, inspect production directories,
or follow symlinks while walking the tree. Portable fixture tests cover
complete and incomplete metadata, gzip handling and permission checks.
This is package layout evidence, not proof of all OS access-control policy.

### Plain-source version metadata

Native Windows and the Unix plain-source wrapper use the same Tcl
generator for `version`. Explicit `SOURCE_DATE_EPOCH` values use
canonical decimal seconds and a checked UTC conversion; an invalid epoch
is an error even when the export already has `bkvers.txt`. Historical
source revision fields and unknown record values are preserved while old
`BUILD_USER` records are replaced by one current builder field. Unix
retains its local Git timestamp fallback when no explicit or exported
epoch is present. Both Make layouts publish only completed nonempty
metadata, keep valid previous output on failure and avoid rewriting
identical content. `tclsh scripts/test-version-metadata.tcl` covers the
actual generator and Unix wrapper and isolated production Make recipes
without building or running BitKeeper. Full native and binary
reproducibility qualification remains separate.

### Integrated defensive qualification

CI #26 (e3a40559) completed all three ordinary CLI/GUI jobs. Its four
instrumented shards reported 190 PASS, 14 PARTIAL, 16 SKIP, four
NO_ASSERTIONS, 156 FAIL and two MISSING out of 382 selected tests, an
increase of 64 fully passing tests from CI #25. The SCCS path fixture
passed with ASan/UBSan in all four shards. One remaining AddressSanitizer
report concerns reading before an empty basename, and three ordinary
numeric date checks report signed overflow during revision recognition.
These are not a completed full qualification.

The basename scan now checks its lower bound before accessing a previous
character, retaining ordinary and trailing-slash behavior. Revision
recognition parses bounded decimal components before publishing any
result, so a valid long numeric date can be handled by the date parser
rather than overflowing an intermediate signed value. Failed revision
recognition cannot be treated as an exact match; branch lookup bounds
its added suffix. The original decimal helper reproduces the date UBSan
failure in the isolated ordinary fixture, while the corrected fixture
passes. Resolve cleanup now clears closed ownership slots and handles
ordinary early exits and tag-only input; the owned saved cwd and joined
revision string are also released. The tests execute actual source
fragments against ordinary local inputs in normal and UBSan modes;
all five affected production translation units compile as ELF64 with
unchanged warning counts. Full native ASan/UBSan/LSan CI is still required;
no sanitizer or regression selection is disabled.

CI #27 (ef0a6a6c) again passed the ordinary CLI/GUI jobs. The completed
instrumented shards 0–2 produced 153 complete passes of 287 selected
regressions; the previous empty basename and valid-date overflow reports
were not present in the three verified result archives. Shard 3 is still
required for the aggregate result. Confirmed allocation stacks identify
additional ownership errors in `here` list options, copied SCCS and ordinary
paths, `r2c` key-to-path results, product-key lists stored as hash pointer
values, component token lists after nested patch cleanup, and default PCRE2
patterns created within `diff_mem`. Release only
owned allocations, preserve borrowed values and all command semantics.
The ordinary real-source fixture fails against the old `here` list path and
passes 64 cycles with the corrections, with ordinary and UBSan runs under
sh/dash/bash. Six actual production ELF64 objects compile with unchanged
warning counts. Hosted ASan/UBSan/LeakSanitizer remain mandatory; no full
regression qualification or master promotion is claimed.

The same ordinary ownership fixture now checks a sequence of successful
repository file transformations and a controlled mid-sequence failure.
`fixFiles` releases each completed SCCS file before proceeding; its
existing error path still releases only the current file and the DB/list.
It also checks both forms of the takepatch progress summary, whose
formatted conflict count is released immediately after output.
The local-project `bk names` step is an inert checked stub in this
host ownership fixture, not an actual subprocess; this also keeps the
fortified host compiler's unused-result checks intact.

### Integrated qualification follow-up

CI #41 stopped its four instrumented shards before selected regression
execution: the inert Wish launcher fixture lacked the new scope guard
model. The corrected extracted production launcher fixture passes strict
C17 and UBSan controls; real scope regressions remain required. CI #40
also recorded a 34-byte `name2sccs` allocation leak in the ordinary
`t.mv2` destination collision path. The existing error cleanup now
releases its owned `destfile`. Actual native move and rejection controls
passed locally, including UBSan in the changed translation unit. Full
LeakSanitizer qualification remains a hosted CI requirement.

CI #42 identified a recipient-list allocation retained by `mail_main`
when no mail proxy is configured (64 direct and 4 indirect bytes in one
observed process report). The command now checks the proxy before copying
recipient strings, preserving its diagnostic, status and normal send path.
The extracted production entry point passed 64 cycles with missing,
explicit and configured proxy settings and both normal return statuses,
without any actual mail transmission; the old allocation order failed the
ownership assertion. The same test also passed UBSan. Hosted full leak
qualification is still required.

CI #42 completed all 382 selected instrumented regressions: 225 passed,
116 failed, 20 partial, 16 skipped and 5 without assertions. The ordinary
object and in-tree ledgers both had 321 passes and no failures or missing
scripts. Allocation reports in the ordinary command-interface tests also
identified option-state ownership on the `rset` and `partition` usage paths.
The early diagnostic branches now free their own option state and, for
`rset`, the separately copied option and alias lists before the existing
usage exit. The actual pre-repository source paths passed 512 inert
ownership checks in ordinary and UBSan modes. No repository operation or
permission behavior is changed. Hosted instrumented qualification remains
required.

CI #43 retained the same 225 complete / 116 failed selected script counts
as CI #42, with 1,581 rather than 1,651 LeakSanitizer process reports.
No mail or partition allocation stack from the earlier fix remained in
those archives; five processes still referenced `rset_main`, including
an owned directory-deduplication hash in an ordinary nested listing.
That hash is now released in the existing command completion path.
Separately, the check command's per-scan delta map is released through an
idempotent helper on both normal completion and the common cleanup path.
The map improvement is source-level ownership hardening, not a claim that
the large check-related report category is solved. Inert actual-source
container controls passed 64 cycles (including empty and repeated
cleanup) in normal and UBSan modes; the original rset release fails the
same assertion. Existing check statuses and validation remain unchanged.

CI #44's exact candidate passed all three ordinary jobs; its four defensive
shards had 226 complete passes, 115 failures, 20 partial, 16 skips and five
without assertions, with no missing scripts. The four archived sanitizer
ledgers contain 1,577 LeakSanitizer process reports (previously 1,581), not
1,577 distinct leaks. Ordinary read-only entry points are one remaining
ownership category: `getdir` now frees its directory listing, `key2path`
closes every database it opened even if a subsequent lookup fails, and
`cmdlog` keeps option state on the stack and releases its compiled search,
pattern, component state, pending log streams and the owning list through
one completion path. Existing output, lookup return values and root checks
remain unchanged. The actual command bodies were compiled with inert local
resource providers; 64 repetitions checked empty and populated directory
listings, lookup hit/miss and lazy cache ownership, standalone and nested
logs, empty and missing streams and an open failure after a first stream.
Each original ownership path failed its corresponding assertion. Ordinary
and UBSan fixtures and the offline build test passed; full hosted native
qualification remains required. Local LeakSanitizer cannot run under the
executor's ptrace restriction, and production configure lacks compatible
system Tcl/Tk development files in this environment. No sanitizer category
or existing test is disabled.

CI #45 passed all three ordinary jobs; the four defensive shards recorded
227 complete passes, 114 failures, 20 partial, 16 skipped and five without
assertions, with no missing scripts. The four archived sanitizer reports
contain 1,542 LeakSanitizer process files, down from 1,577. None retained the
`getdir_main`, `key2path_main` or `cmdlog_main` frames from the preceding
ownership candidate. The next group covers resources needed by ordinary CLI
preflight and listing: `helptopics` and `helpsearch` allocate their index
maps only after the help file has opened; `comps` releases its argument
arrays before its own existing usage diagnostics, and its Citool listing
releases the current-component name even if not returned by the listing.
The history-based `merge` preparation releases the filename after SCCS
initialization, the opened history before the existing no-merge/tip
usage exit, and temporary include/exclude strings when resolving the base.
The underlying validation, child status, merge methods and output are not
changed. Actual entry bodies passed 64 cycles with inert local ownership
providers, ordinary help and component output, failed file/stream opens,
plain single-tip history and successful merge preparation in all three
methods. Each of the original source variants failed its ownership check.
These are local normal and UBSan controls, not evidence that the whole
instrumented suite is clean. Hosted native qualification remains required;
no sanitizer check is disabled.

CI #46 completed its object and GUI jobs, but its in-tree and four
defensive jobs stopped before the selected CLI suites. The new extracted
`merge_main` fixture exposed an ignored `freopen` result under the hosted
compiler's fortified `-Werror=unused-result` rule. No defensive scripts were
executed in that run, so there is no new comparative leak count. The
four-file merge form now checks that its requested separate output can
actually be opened, reports the path and error on stderr, and returns the
already documented error status 2 without invoking merge processing. The
history-based stdout form and successful output redirection retain their
original behavior. The same fixture now opens real separate local output
files for all three inert merge dispatch paths, checks the exact output
and original downstream status, and verifies a missing destination parent
returns 2 without dispatch. The original source reproduced the exact
fortified build error locally; the corrected strict optimized build with
`_FORTIFY_SOURCE=2` and its UBSan variant passed. No warning or sanitizer
check was suppressed.

## Clean source bootstrap without an installed BitKeeper

The normal GNU make build from a materialized Git checkout or linked Git
worktree does not require an installed `bk`. Source-layout decisions use
markers at that source root, not an ancestor: a `.git` directory or file
wins even when a separate `.bk` or `BitKeeper/etc` directory is present.
This prevents unrelated legacy checkout commands or metadata queries
from being run while building Git sources. The existing source epoch and
version-file generation remain the plain/Git path.

The tracked `src/libc/system.h` is a dependency timestamp target, not a
new header generator. `bk get -qS` is only necessary for a genuinely
missing working file in a BitKeeper-only checkout, using an available
real installed `bk` (or `INSTALLED_BK`). For a materialized nonempty
header, it is never called. If the header is missing and cannot be
restored through the historical checkout mechanism, the build prints a
clear materialized-source error and does not create an empty file. On
native Windows, a nonempty materialized header is required. Legacy
repository version metadata and manual checkout still use the real BK
path, but the in-tree version recipe orders any needed executable and
runtime message data after the link. Object builds still require materialized
Git or plain release sources; a Git checkout with other root markers is
accepted there and does not execute legacy commands.

`sh scripts/test-source-bootstrap.sh` exercises the actual fslayer and C
string generators, header byte preservation, both Git marker forms,
materialized BK-only layout, missing-source failure and version generation
with no `bk` on PATH. With the optional absolute newly built executable,
it also creates a private ordinary BK-only repository and verifies the
historical missing-header checkout and real ChangeSet metadata. The
existing Linux/FreeBSD GUI qualification invokes that real binary fixture;
no fake `bk`, global install, or network access is required by the test.
The historical tags, release maintenance and vendored SCCS-only targets
are not dependencies of the default GNU make build.

Local validation of this repair used a real Git linked worktree with an
additional `.bk` directory, no installed `bk`, and the repository's
checksum-verified libtommath 1.3.0, libtomcrypt 1.18.2 and LZ4 1.11.1
archives because host development packages were unavailable. The actual
source CLI and version linked/generated successfully, the no-legacy
manual checkout target passed, and the separated object version target
completed without an object-tree executable. The actual BK-only fixture
passed with the newly built CLI. The full offline build suite and native
Windows configuration/version fixtures passed. Actual FreeBSD default
build and full documentation/GUI generation still require hosted CI.

The preceding local dependency receipt is for the qualified master
bootstrap fix. On the integrated line the native libcrypto provider and
its digest header remain required; the actual bootstrap fixture also
copies that header. The merge retains the already qualified canonical
Tcl version parser, archived metadata preservation, transactional version
publication and all strict defensive gates, while adding exact source-root
Git precedence and excluding ancestor Git history from plain-source
metadata. The integrated ordinary in-tree lane runs the real-binary
legacy checkout fixture after its link and runtime data preparation.

On the merged integrated candidate the original qualified version metadata
suite passed 50 checks, including Git marker precedence and no ancestor
Git timestamp; the actual native-libcrypto CLI linked without Tcl/Tk/X11
or the legacy crypto libraries. In a real Git checkout with another `.bk`
marker, no installed bk, the actual in-tree header generator, CLI/version,
manual get and newly built BK-only fixture passed. The separate object
version target also produced canonical epoch 123 from `000123`, before
an object executable existed. These are local results; hosted strict and
GUI qualification is still mandatory.
