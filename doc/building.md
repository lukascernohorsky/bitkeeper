# Building BitKeeper from source

Start with the instructions for [FreeBSD](platforms/freebsd.md#build-locally),
[Debian](platforms/debian.md#build-from-a-checkout),
[Windows](platforms/windows.md#build-the-x64-cli-and-gui-from-source),
[other Unix systems](platforms/other-unix.md) or
[cross compilation](platforms/cross.md).

Run the Unix examples from the checkout root in a POSIX shell. Use GNU
make (`gmake` on FreeBSD). A command with `DESTDIR` writes a staging tree.
For a system installation, follow the [package instructions](installation.md).

## Dependency selection

The top-level POSIX-shell configure script selects libraries by compiling and
linking API probes. The default `auto` mode selects compatible system
dependencies first; missing dependencies can be built from verified local
archives. `system` forbids fallback, and `bundled` selects the pinned private
versions. Tcl/Tk 8.6 or later is supported by design; compatibility with new
upstream releases must be tested.

```sh
./configure --with-deps=system
make -j4
make install DESTDIR="$PWD/pkgroot"
```

Use `gmake` on FreeBSD. For a CLI-only package use `--disable-gui`.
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

Standalone builds use explicit upstream archives. Fetch them while online,
then configure, build and install offline:

```sh
make fetch-deps
make check-deps
./configure --with-deps=bundled
make -j4
make install DESTDIR="$PWD/pkgroot"
```

Network access is only requested by `fetch-deps`. See [vendor/README.md](../vendor/README.md)
and [packaging/README.md](../packaging/README.md). `make config-summary` reports
which providers were selected. `make test-build` tests archive verification
and staging without requiring external downloads. `make dist-core` exports
the committed source; `make dist-full` adds verified upstream archives.

## Independent object builds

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

## Cross compilation and packaging

The validated cross-build workflows use native Tcl generators and compile
target binaries without executing them during the build. Linux AMD64 to ARM64
supports system and private C libraries and private Tcl/Tk. Linux to FreeBSD
15.0 AMD64 uses Clang/LLD, an explicit FreeBSD sysroot, private C libraries and
system target Tcl/Tk. The FreeBSD artifact is smoke-tested on 15.0 (CLI) and
15.1 (GUI); other target combinations are not implied. See
[the portability notes](build-portability.md) for configuration examples.

Run `make package-deb` on Debian or `gmake package-pkg` on FreeBSD to produce
unsigned local binary packages from a clean committed source archive. See
[packaging/README.md](../packaging/README.md) for prerequisites and release
metadata limitations. These are not official distribution packages.

For native Windows builds, use the PowerShell entry points in `scripts/`
and the Windows toolchain workflow. The legacy MSYS bootstrap and installer
are retired. See [the Windows ZIP preview instructions](windows-native-preview.md).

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

The [regression workflow](../.github/workflows/regressions.yml) records the
test account, SSH setup and platform packages. Run the tests on the target
system after a cross build. For a quick check of a staged installation, use
the [staging example](installation.md#test-without-installing).
