# Trying BitKeeper on other Unix systems

These are experimental source builds for snapshot `74f05bd8`. Native
installation has not been verified here. Use a disposable user prefix
and start with the CLI. For tested package routes see
[FreeBSD](freebsd.md) and [Debian](debian.md).

## Prepare the host

Install Git, a C compiler and linker, a POSIX shell, GNU make, GNU bison,
flex, gperf, groff 1.23 or later, Ghostscript, pkg-config, Perl, Tcl 8.6+
and the development files for LibTomMath, LibTomCrypt, PCRE2, LZ4 and zlib.
Use the same architecture for the compiler and libraries.

- **Ubuntu and Debian derivatives** — Start with the [Debian dependency list](debian.md#build-from-a-checkout).
  Check `groff --version` before compiling. Older releases may lack 1.23.
  Use `MAKE=make` and skip Debian packaging.
- **Fedora** — Check the package names with `dnf info` before installing.
  Candidates include `git gcc make pkgconf-pkg-config gperf groff ghostscript
  bison flex perl tcl pcre2-devel libtomcrypt-devel libtommath-devel
  lz4-devel zlib-devel`. Use `MAKE=make`.
- **macOS** — Install the Command Line Tools with `xcode-select --install`
  if needed. Install the remaining tools and libraries using one package
  manager. With Homebrew's GNU make, bison and flex installed, use
  `MAKE=gmake` and put `$(brew --prefix bison)/bin` and
  `$(brew --prefix flex)/bin` first on PATH.
- **NetBSD, OpenBSD and DragonFly BSD** — Install GNU make and use
  `MAKE=gmake`. Check the package prefix for Tcl and library metadata.
  For example, with pkgsrc under `/usr/pkg`, add `/usr/pkg/bin` to PATH
  and `/usr/pkg/lib/pkgconfig` to PKG_CONFIG_PATH.

## Compile and install for one user

Set `MAKE` as above in the same POSIX shell. Choose a new prefix without
spaces. Stop at the first error. No root access is needed for this step.

```sh
git clone --branch master https://github.com/lukascernohorsky/bitkeeper.git
cd bitkeeper
git switch --detach 74f05bd83ff89b6ccce2108f8ba225bad934917a
"${MAKE:?Set MAKE to make or gmake}" --version
bison --version
groff --version
prefix="$HOME/opt/bitkeeper-test"
./configure --prefix="$prefix" --with-deps=system --disable-gui
"$MAKE" config-summary
"$MAKE" -j2
"$MAKE" install
sh scripts/smoke-installed.sh "$prefix/bin/bk" cli
"$prefix/bin/bk" version
"$prefix/bin/bk" help bk
```

If Tcl detection fails, export `TCLSH` with the full path to the installed
interpreter. For a failed library check, inspect the compiler output and
[dependency options](../building.md#dependency-selection). For GUI testing,
install matching Tk, rebuild in a fresh tree with a new prefix, omit
`--disable-gui` and repeat the smoke test with `gui` on a graphical display.

After a successful check, run `export PATH="$prefix/bin:$PATH"` for this
session. To uninstall, close the session and remove only the dedicated
test prefix after checking its contents. Keep repositories elsewhere.
