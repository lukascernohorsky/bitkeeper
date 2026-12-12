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

## License

BitKeeper is now distributed under the
[Apache 2.0](http://www.apache.org/licenses/LICENSE-2.0)
license. It is free to use and free to modify.
There are some open source components and they have their own licenses.

## Getting Started

Information on using BitKeeper can be found of the
[www.bitkeeper.org](https://www.bitkeeper.org) website or using the
built in [manpages](https://www.bitkeeper.org/man/). Try running
`bk helptool` for a GUI help browser.

### System Requirements

The BitKeeper source tree is highly portable and compiles on most platforms.
This includes:

* Linux (x86, PPC, Arm & MIPS)
* FreeBSD
* Windows
* Solaris

and used to include IRIX, AIX, HP-UX, etc.  Any Posix-like system is a
pretty easy port.

### Getting Sources for Bitkeeper

### Building BitKeeper

BitKeeper builds with a C compiler, GNU make, GNU bison, lex, and Tcl 8.6
or later. The build uses GNU groff 1.23 or later for the manual pages and GNU gperf for
the command tables. On Debian, install these packages:

```sh
sudo apt-get install build-essential pkg-config gperf groff bison flex tcl tk \
    libpcre2-dev libtomcrypt-dev libtommath-dev liblz4-dev zlib1g-dev
```

On Fedora, use `gcc make pkgconf-pkg-config gperf groff bison flex tcl tk
pcre2-devel libtomcrypt-devel libtommath-devel lz4-devel zlib-devel`.

On FreeBSD, use `gmake gperf groff bison flex pkgconf tcl86 tk86 pcre2
libtomcrypt libtommath liblz4`. Run `gmake` on BSD systems. The build,
installer and tests use POSIX `sh`. On Unix, `BK_SHELL` can select an
alternate POSIX-compatible runtime shell.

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

Standalone or offline builds use explicit upstream archives:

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

The new frontend supports native Unix builds. From a Git checkout,
`./configure --builddir=/path/to/empty/build --with-deps=system` creates and
configures a separate committed source snapshot; run GNU make there.
Uncommitted edits are excluded. This does not modify the source checkout. Full VPATH
builds, broad cross-platform cross-compilation, native runtime lookup without compatibility links and Windows
packaging still require follow-up work. Reconfigure after changing toolchain
flags or dependency modes, and use `make clean` before rebuilding if changing
the toolchain. The legacy `make -C src` build remains available.

Building on Windows requires msys and is more involved. See the thread
on the
[forum](https://users.bitkeeper.org/t/howto-building-bitkeeper-on-windows/78)
about Windows builds.

## Testing BitKeeper

An extensive regression suite is found in `src/t` and can be run using
the doit script in that directory. Run it from a non-root account and
give the test machine a resolvable, fully qualified hostname. The test
harness can run in parallel using multiple cores:

	cd src
	make p
	cd t
	./doit -j12

Look [here](https://users.bitkeeper.org/t/running-regressions-on-a-clean-linux-machine/74)
for help with getting regressions to pass cleanly.

## Contributing to BitKeeper

See our [community](https://www.bitkeeper.org/community.html) page for
information on how to contact us with questions or contribute
improvements.

For experimental Linux GNU cross builds using system target libraries, see
[the portability notes](doc/build-portability.md). The cross toolchain is
independent of native Tcl code generators. Bundled cross builds are not
supported yet.
