# Installing BitKeeper

Use a fresh checkout for each package build. The package targets export
the committed Git tree, so local edits are excluded. Both produce unsigned
packages in `build/packages/`. Keep a single matching package there when
using the wildcards below. Check the filename and version before installing.
If you already have BitKeeper, run `command -v bk` and check which package
owns it before replacing it.

## FreeBSD 15

The package build runs on FreeBSD 15.1. The source build also runs on 15.0.
The [package workflow](../.github/workflows/build-deps.yml) uses the latest
ports package repository. Check package availability if you use quarterly.
The following commands select Tcl/Tk 8.6. Install prerequisites as root.

```sh
pkg install git gmake pkgconf gperf groff ghostscript10 bison flex \
    libtommath libtomcrypt pcre2 liblz4 tcl86 tk86
```

As a regular user, run these commands in a POSIX shell.

```sh
git clone --branch master https://github.com/lukascernohorsky/bitkeeper.git
cd bitkeeper
gmake package-pkg
pkg info -F build/packages/bitkeeper-*.pkg
```

From the same directory as root, install the package you inspected.

```sh
pkg add ./build/packages/bitkeeper-*.pkg
```

As a regular user, run `/usr/local/bin/bk version` and
`sh scripts/smoke-installed.sh /usr/local/bin/bk cli` from the checkout.
To remove this package later, run `pkg delete bitkeeper` as root.

## Debian 13 (trixie)

As root, install the [build dependencies](../packaging/debian/control)
and Git. The manual pages require groff 1.23 or newer.

```sh
apt-get update
apt-get install git build-essential dpkg-dev debhelper pkgconf gperf groff \
    ghostscript bison flex tcl tk libtommath-dev libtomcrypt-dev \
    libpcre2-dev liblz4-dev zlib1g-dev file perl
```

Build and inspect the package as a regular user.

```sh
git clone --branch master https://github.com/lukascernohorsky/bitkeeper.git
cd bitkeeper
make package-deb
dpkg-deb -I build/packages/bitkeeper_*.deb
```

From the same directory as root, install the local file with APT so it can
resolve runtime dependencies.

```sh
apt-get install ./build/packages/bitkeeper_*.deb
```

As a regular user, run `/usr/bin/bk version` and
`sh scripts/smoke-installed.sh /usr/bin/bk cli` from the checkout.
To remove this package later, run `apt-get remove bitkeeper` as root.

## Windows preview

1. Open a successful [Windows toolchain run](https://github.com/lukascernohorsky/bitkeeper/actions/runs/50230866014)
   for the stable snapshot. If the artifacts are still retained, download
   `windows-amd64-gui-preview` for x64, `windows-i686-gui-preview` for x86
   or `windows-aarch64-gui-preview` for ARM64.
2. Extract the complete GUI archive into a new local directory. Keep
   `runtime` and `gui` beside `bk.exe`. This preview includes Tcl/Tk.
   Check the [matching Visual C++ v14 runtime](windows-native-preview.md)
   if the GUI fails to start.
3. Open PowerShell in the folder containing `bk.exe`.

```powershell
.\bk.exe version
.\bk.exe help bk
.\bk.exe helptool
```

The last command opens graphical help. This snapshot runs from the extracted
folder. The newer installer and portable launcher belong to a later build.
To remove the preview, close BitKeeper and remove the extracted files after
moving any repositories or personal files out of that folder.

## Test without installing

Install the native build prerequisites above and enter the checkout root.
Use a fresh checkout and run as a regular user. The example uses Debian's
GNU make. On FreeBSD use `gmake` for both commands and set
`TCLSH=/usr/local/bin/tclsh8.6` before `./configure` if needed.

```sh
./configure --prefix=/usr/local --with-deps=system --disable-gui
make -j2
make install DESTDIR="$PWD/build/stage"
sh scripts/smoke-installed.sh "$PWD/build/stage/usr/local/bin/bk" cli
```

Look for `Installed interpreter smoke test passed.` The command lives under
`build/stage` and does not enter your shell's PATH. Keep the staged tree
together. A CLI-only build still needs Tcl. For a GUI build, omit
`--disable-gui`, use a matching Tk installation and run the smoke test
with `gui` on a working display.

## Other systems

The native package recipes here cover Debian and FreeBSD. For Fedora,
the historical dependency list is `gcc make pkgconf-pkg-config gperf groff
ghostscript bison flex tcl tk pcre2-devel libtomcrypt-devel libtommath-devel
lz4-devel zlib-devel`. Check availability and versions locally.

For macOS, NetBSD, OpenBSD and other Linux distributions, this snapshot
has no verified installation recipe here. Start with a C compiler, a POSIX
shell, GNU make, GNU bison, lex, gperf, groff 1.23+, Ghostscript, pkg-config,
Tcl 8.6+ and development files for LibTomMath, LibTomCrypt, PCRE2, LZ4
and zlib. Use `./configure --help` and the [build guide](building.md)
to check dependencies before attempting a staged installation. Cross
compilation alone does not establish native support.
