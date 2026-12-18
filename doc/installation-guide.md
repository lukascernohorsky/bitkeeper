# Installing and building BitKeeper

This guide describes the stable source snapshot. See [build portability](build-portability.md) for historical CI evidence and limitations. A documented command is not a certification of every OS release.

## Obtain the source

```sh
git clone --branch master https://github.com/lukascernohorsky/bitkeeper.git
cd bitkeeper
git rev-parse HEAD
```

Record the revision when reporting build failures. Use a clean checkout for packaging.

## FreeBSD

The documented native matrix covers FreeBSD 15.0 and 15.1, with GUI coverage subject to the portability notes. Install build prerequisites as an administrator:

```sh
pkg install git gmake gperf groff ghostscript10 bison flex pkgconf tcl86 tk86 pcre2 libtomcrypt libtommath liblz4
```

As an ordinary user:

```sh
./configure --prefix=/usr/local --libexecdir=/usr/local/libexec/bitkeeper --with-deps=system
gmake -j4
gmake install DESTDIR="$PWD/pkgroot"
sh scripts/smoke-installed.sh "$PWD/pkgroot/usr/local/bin/bk" cli
```

For a managed installation, use a clean checkout and run `gmake package-pkg`. Inspect the unsigned package in build/packages, then install the selected file with `pkg add /path/to/package.pkg` as administrator. These are local reference packages, not official FreeBSD packages.

## Debian and Ubuntu

Use a distribution providing GNU groff 1.23 or newer. Debian AMD64 and ARM64 have documented CI coverage; Ubuntu is a candidate, not independently certified here.

```sh
sudo apt-get install git build-essential pkg-config gperf groff ghostscript bison flex tcl tk libpcre2-dev libtomcrypt-dev libtommath-dev liblz4-dev zlib1g-dev
./configure --prefix=/usr --libexecdir=/usr/lib/bitkeeper --with-deps=system
make -j4
make install DESTDIR="$PWD/pkgroot"
sh scripts/smoke-installed.sh "$PWD/pkgroot/usr/bin/bk" cli
```

For a local Debian package, also install dpkg-dev and the Build-Depends in [debian/control](../packaging/debian/control), then run `make package-deb` from a clean checkout. Inspect the package in build/packages and install the selected file with `sudo apt install /absolute/path/to/package.deb`.

## Fedora and other Linux distributions

The equivalent Fedora dependency names are gcc, make, pkgconf-pkg-config, gperf, groff, ghostscript, bison, flex, tcl, tk, pcre2-devel, libtomcrypt-devel, libtommath-devel, lz4-devel and zlib-devel. Use the same configure/build/staging sequence as Debian. No RPM recipe or Fedora-specific CI certification is claimed here.

## Windows

Use a native ZIP preview matching AMD64, i686 or ARM64. Extract the entire archive, retaining runtime and gui directories beside bk.exe. No MSYS2 or separate Tcl/Tk installation is required. Install the matching Microsoft Visual C++ v14 Redistributable if absent; see [Windows preview](windows-native-preview.md) for official links and limitations.

```powershell
.\bk.exe version
.\bk.exe helptool
```

Keep the complete directory when moving the portable installation. Native build entry points are PowerShell scripts under scripts/ and the Windows toolchain workflow. Do not use the retired MSYS bootstrap. A graphical installer and clean-desktop first-install certification are not assumed by this guide.

## macOS

macOS is not certified by the documented current CI matrix. For an experimental source build, provide a C compiler, GNU make, GNU groff >= 1.23, gperf, bison, flex, pkg-config, Ghostscript, Tcl/Tk and the five C libraries listed above. Use GNU make (often gmake) and the system dependency configure mode. Do not install into system directories before a successful staged build and smoke test. No signed macOS package is claimed.

## Offline and CLI-only builds

On Unix, fetch pinned archives explicitly while online:

```sh
make fetch-deps
make check-deps
./configure --with-deps=bundled
make -j4
make install DESTDIR="$PWD/pkgroot"
```

Substitute gmake on FreeBSD. Use --disable-gui at configure time for a CLI-only build; native Tcl generators remain necessary. Bundled does not imply a fully static executable or absence of platform runtime dependencies. See [vendor instructions](../vendor/README.md).

## Verify and troubleshoot

Run bk version and, for GUI installations, bk helptool from the installed runtime. Use make config-summary to inspect dependency providers and make test-build for offline build checks. Run make test-regression REGRESSION_JOBS=2 as a non-root user with resolvable hostname and local SSH/network prerequisites. Use gmake on FreeBSD.

If configure fails, check dependency versions and compiler diagnostics rather than forcing incompatible libraries. If a staged executable cannot find data, retain the private runtime and relative compatibility links. Report the revision, OS, architecture, configure arguments and complete failing command.

See [packaging](../packaging/README.md) for package metadata and licensing limitations. The project is Apache-2.0; third-party components have separate terms.
