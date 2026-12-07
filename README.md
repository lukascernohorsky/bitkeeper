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

The build discovers the development libraries with `pkg-config` or
compiler probes. It prefers the system libraries. The bundled
LibTomCrypt, LibTomMath, LZ4 and zlib sources provide a fallback.
Set `BK_SYSTEM_LIBS=1` from the first build to require system libraries.
Use `src/conf.mk.local` for library flag overrides and `TCLSH` to select
the build interpreter.

To stage a distribution package from a clean checkout:

```sh
BK_SYSTEM_LIBS=1 make -j8 install DESTDIR="$PWD/pkgroot" BINDIR=/usr/lib/bitkeeper
mkdir -p "$PWD/pkgroot/usr/bin"
ln -s ../lib/bitkeeper/bk "$PWD/pkgroot/usr/bin/bk"
```

Keep the files installed under `BINDIR` together. The `bk` executable
locates its scripts, help and Tcl/Tk applications relative to its
resolved location. Declare the shared libraries and Tcl as runtime
dependencies. GUI packages also need Tk (`wish`).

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
