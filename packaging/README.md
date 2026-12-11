# Distribution packaging

The package manager owns installation, upgrades, uninstallation and system
dependencies. Always configure with `--with-deps=system` when building a
native package. No vendor archives are required in that mode. Package builders
must not invoke the historical BitKeeper installer.

Debian (GNU make):

```sh
./configure --prefix=/usr --libexecdir=/usr/lib/bitkeeper --with-deps=system
make -j4
make install DESTDIR="$PWD/pkgroot"
sh scripts/smoke-installed.sh "$PWD/pkgroot/usr/bin/bk" cli
```

FreeBSD (GNU make):

```sh
./configure --prefix=/usr/local --libexecdir=/usr/local/libexec/bitkeeper --with-deps=system
gmake -j4
gmake install DESTDIR="$PWD/pkgroot"
sh scripts/smoke-installed.sh "$PWD/pkgroot/usr/local/bin/bk" cli
```

The packaged private tree stays together until the BK_BIN runtime path audit
is complete. The public executable, manuals and reference documents have
independent destinations. Use `--disable-gui` for a Tk-free server build.
Do not declare or install bundled libraries in system mode.

The Debian and FreeBSD directories are reference packaging recipes, not
published or distribution-approved packages. Review maintainer identity,
upstream release metadata, copyright notices, generated file lists and the
distribution's policy before submitting a package. A core source tarball is
suitable as the upstream source; a full tarball is for standalone builds.
