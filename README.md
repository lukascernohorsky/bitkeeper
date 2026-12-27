# BitKeeper Distributed Source Control System

**Welcome to BitKeeper!**

BitKeeper is the original distributed source control system.  Well,
sort of.  Larry wrote a semi-distributed source-control system back at
Sun (productized as Teamware) and Rick had a research system of sorts,
but for better or worse, BitKeeper was the first widely used distributed
source-control system.

The BitKeeper history needs to be written up but the short version
is that it happened because Larry wanted to help Linux not turn into
a bunch of splintered factions like 386BSD, FreeBSD, NetBSD, OpenBSD,
DragonFlyBSD, etc.  He saw that the problem was one of tooling. He built
a team and built BitKeeper so the kernel guys would have a reasonable
tool and no need to split up the team (the problem was that Linus refused
to use any source management system: "they all suck!" which wasn't bad
for him but really sucked for the downstream people who had to merge
everything by hand each time Linus released).

It took a couple years. Then the PowerPC people led by Cort Dougan took
a chance on early BK. A couple years later Linus moved to it and most of
the developers followed.  They stayed in it for three more years before
moving to Git because BitKeeper wasn't open source.

## Start here

| I want to… | Read or run |
| --- | --- |
| Install BitKeeper or build a local package | [Platform installation guide](doc/installation-guide.md), [distribution recipes](packaging/README.md) |
| Read the full Czech documentation | [DOC-01–DOC-80 index](doc/cs/README.md) |
| Learn how to work with repositories | [User guide](doc/user-guide.md), [server administration](doc/server-administration.md), [nested repositories](doc/nested-repositories.md), [backup and recovery](doc/backup-recovery.md) |
| Try a native Windows build without the legacy MSYS installer | [Native Setup and Portable previews](doc/windows-native-preview.md); hosted tests do not certify a clean desktop or production signing |
| Check whether a platform or dependency combination has been tested | [Build portability and CI evidence](doc/build-portability.md) |
| Use an existing installation | Run `bk version`, then `bk help topics` |
| Build or change the source | See [Building BitKeeper](#building-bitkeeper) and the [development guide](doc/development-guide.md) |

The Git clone below fetches **this fork's source code**. It is not a BitKeeper
repository and does not replace [`bk clone`](man/man1/bk-clone.1) for existing
BitKeeper history. A project's BitKeeper clones exchange changesets, not just
copies of current files; see [`bk changes`](man/man1/bk-changes.1) and
[`bk pull`](man/man1/bk-pull.1).

This repository distinguishes historical ports, platforms validated in CI, and
work in development. A build or preview linked from this README is not by
itself a release or a supported distribution package.

## License

The BitKeeper project is distributed under the [Apache License 2.0](LICENSE).
Preserve the project [NOTICE](NOTICE) and the separate notices and license texts
for third-party components. See the [dependency license inventory](vendor/LICENSES.md)
for recorded evidence and unresolved distribution review; the project-level
license does not describe every file or artifact.

## Getting Started

Use the in-tree [manual pages](man/man1) or `bk help <topic>` for command
reference. Try `bk helptool` for a GUI help browser. See the
[documentation map](doc/documentation-status.md) for current build and packaging
references, historical material and retired installation paths. Original
BitKeeper websites and forum URLs are historical references; their availability
or applicability to this fork is not guaranteed.

### System Requirements

The source tree has historically supported Linux, FreeBSD, Windows, Solaris
and other Unix systems. Current build CI covers Linux AMD64 and ARM64,
FreeBSD 15.2-RELEASE (new test baseline, qualification pending), and Tcl/Tk 8.6 and 9.1 configurations. Other platforms
and older legacy build targets are not validated by this CI matrix. See
[the portability notes](doc/build-portability.md) for precise coverage.

### Getting Sources for BitKeeper

```sh
git clone --branch master https://github.com/lukascernohorsky/bitkeeper.git
cd bitkeeper
```

See the [platform installation guide](doc/installation-guide.md) for native builds, local packages, Windows Setup/Portable previews and platform support boundaries.

### Building BitKeeper

BitKeeper builds with a C compiler, GNU make, GNU bison, lex, and Tcl 8.6
or later. The build uses GNU groff 1.23 or later for the manual pages and GNU gperf for
the command tables. For Debian 13 and newer (validate each release), install these packages:

```sh
sudo apt update
sudo apt-get install build-essential pkgconf file perl gperf groff ghostscript bison flex tcl tk \
    libpcre2-dev libssl-dev liblz4-dev zlib1g-dev
```

On Fedora, use `gcc make pkgconf-pkg-config gperf groff ghostscript bison flex tcl tk
pcre2-devel openssl-devel lz4-devel zlib-devel`.

On FreeBSD, use `gmake gperf groff ghostscript10 bison flex pkgconf tcl86 tk86 pcre2
liblz4`. Run `gmake` on BSD systems. The build,
installer and tests use POSIX `sh`. On Unix, `BK_SHELL` can select an
alternate POSIX-compatible runtime shell.

The top-level POSIX-shell configure script selects libraries by compiling and
linking API probes. The default `auto` mode selects compatible system
dependencies first; missing dependencies can be built from verified local
archives. `system` forbids fallback, and `bundled` selects the pinned private
versions (including Tcl/Tk 9.1.0). Tcl/Tk 8.6 or later is supported by design; compatibility with new
upstream releases must be tested.

```sh
./configure --with-deps=system
make -j4
make install DESTDIR="$PWD/pkgroot"
```

Use `gmake` on FreeBSD. `DESTDIR` stages files for inspection; it is not a live system installation. For a CLI-only package use `--disable-gui`. Direct installation over an old GUI or private Tk layout is rejected for a CLI-only build; use a clean `DESTDIR`/prefix or an explicit package-manager migration instead. The installer does not delete old assets. It also checks the existing canonical relative data-path descriptor and known destination type conflicts before copying; changing `--datadir` requires an explicit migration. These checks are not a full rollback guarantee for later I/O failures.

Unix builds require system OpenSSL 3.x libcrypto, including with bundled
dependencies. Windows uses the system CNG library. BitKeeper no longer links
LibTomCrypt or LibTomMath. Tcl's own arithmetic runtime remains separate.
See the [installation guide](doc/installation-guide.md#cryptography-and-repository-compatibility)
for the provider check and migration notes.

The package controls its directories:

```sh
./configure --prefix=/usr --libexecdir=/usr/lib/bitkeeper --with-deps=system
make -j4
make install DESTDIR="$PWD/pkgroot"
```

The public command is a relative symlink to the private runtime. GUI, web,
help and dspec data are installed under `--datadir` (default
`PREFIX/share/bitkeeper`). Relative compatibility links preserve existing
BK_BIN lookups, including when a staging tree is relocated. Public manual
pages and reference documentation have independently configurable paths. The top-level install target does not
invoke the historical `bk _install` or require an installed BitKeeper.

Standalone builds use explicit upstream archives. Private Tk 9.1 on X11 needs X11/Xft and HarfBuzz development headers; see the platform installation guide for packages. Fetch archives while online, then configure, build and stage offline:

```sh
make fetch-deps
make check-deps
./configure --with-deps=bundled
make -j4
make install DESTDIR="$PWD/pkgroot"
```

Network access is only requested by `fetch-deps`. See [vendor/README.md](vendor/README.md)
and [packaging/README.md](packaging/README.md). `make config-summary` reports
which providers were selected. `make test-build` tests archive verification
and staging without requiring external downloads. `make dist-core` exports
the committed source; `make dist-full` adds verified upstream archives.

### Independent object builds

Use the object-directory frontend to build directly from original Git or
release sources without writing generated files into the source directory:

```sh
./configure --objectdir=/tmp/bk-objects --with-deps=system
make -C /tmp/bk-objects -j4
make -C /tmp/bk-objects install DESTDIR=/tmp/bk-stage
```

The object directory must be empty and outside the source tree, with an
existing parent directory. System and bundled dependencies are supported;
fetch private archives before making the source tree read-only. Independent
builds have separate dependency work trees. Use `gmake` on BSD.

Alternatively, `--builddir=/path/to/empty/build` creates and configures a
separate committed source snapshot from Git; uncommitted edits are excluded.
Unlike `--objectdir`, this copies the source files. Use fresh build directories
when changing toolchains or dependency modes. The legacy `make -C src` build
remains available. `--disable-compat-links` is an opt-in relocatable runtime
layout; legacy third-party scripts and installer targets are not fully audited.

### Cross compilation and packaging

The validated cross-build workflows use native Tcl generators and compile
target binaries without executing them during the build. Linux AMD64 to ARM64
supports system and private C libraries and private Tcl/Tk. Linux to FreeBSD
15.2 AMD64 is the new CI target and uses Clang/LLD, an explicit FreeBSD sysroot, private C libraries and
system target Tcl/Tk. The previous FreeBSD artifact was smoke-tested on 15.0 (CLI) and
15.1 (GUI); these historical results do not qualify the new 15.2 target. See
[the portability notes](doc/build-portability.md) for configuration examples.

Run `make package-deb` on Debian or `gmake package-pkg` on FreeBSD to produce
unsigned local binary packages from a clean committed source archive. Use `make package-deb-source` for unsigned Debian testing sources. The [distribution recipes](packaging/README.md) also cover Arch, Ubuntu LTS, RPM, Alpine and Gentoo testing artifacts. These are not official distribution packages. The [support matrix](doc/cs/DOC-55-SUPPORT-MATRIX.md) records the verified checkpoint and limitations.

For native Windows builds, use the PowerShell entry points in `scripts/`
and the Windows toolchain workflow. The legacy MSYS bootstrap and installer
are retired. See [the Windows Setup and Portable preview instructions](doc/windows-native-preview.md).

## Testing BitKeeper

An extensive regression suite is found in `src/t`. Run it from a non-root
account on a machine with a resolvable, fully qualified hostname and the
necessary local SSH and networking test prerequisites. The configured
frontend supports both in-tree and object-tree regression runs:

```sh
make test-regression REGRESSION_JOBS=2
# Or, after configuring an independent object directory:
make -C /tmp/bk-objects test-regression REGRESSION_JOBS=2
```

On FreeBSD, use gmake and a running kernel and installed userland at
15.2-RELEASE or a newer RELEASE. The configured test frontends and
native package recipe verify the actual host before test-related build
or installation steps. Failure to query either FreeBSD version rejects
qualification. For the historical harness, check the host first:

	sh scripts/check-freebsd-test-release.sh --if-freebsd

The historical harness can then be run directly:

	cd src
	make p
	cd t
	./doit -j12

For historical CI scope and regression prerequisites, see the
[build portability notes](doc/build-portability.md). The old forum discussion
`users.bitkeeper.org/t/running-regressions-on-a-clean-linux-machine/74` is a
historical reference, not a current CI specification.

### Continuity with BitKeeper 7.3.3

The [7.3.3 source README](https://github.com/lukascernohorsky/bitkeeper/blob/0524ffb3f6f15ae8d3922b28da581f334475fe61/README.md)
is the historical reference. The distributed clone/changeset model and the
local manual entry points are preserved in this overview. The clone source and
the clone/pull manuals are unchanged between that baseline and `a53249c9`;
the pull source differs, so this is not a claim of runtime or wire-level
equivalence. The project license and notice are unchanged. Git-based source
acquisition and the modern build/package paths describe this fork's current
workflow, not changes to BitKeeper repository semantics.

## Contributing to BitKeeper

See the [development guide](doc/development-guide.md) for build architecture, dependency policy, cross compilation, regression testing and CI review.

Use the current repository's [issues](https://github.com/lukascernohorsky/bitkeeper/issues)
and [pull requests](https://github.com/lukascernohorsky/bitkeeper/pulls) for
questions, failures and proposed improvements. Include the revision, operating
system, architecture, build configuration and relevant logs. The original
community page is a historical reference.

