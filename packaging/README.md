# Distribution packaging

For remote source builds and publication, see the [build services guide](build-services.md) covering OBS, Fedora Copr, Launchpad and self-hosted builders.

The package manager owns installation, upgrades, uninstallation and system dependencies. Use `--with-deps=system` for native packages. The current Alpine recipe, like the other Unix recipes, uses system OpenSSL 3.x libcrypto; it no longer pins standalone LibTomCrypt or LibTomMath archives. Keep the matching Tcl/Tk runtime and its own arithmetic dependency where required. Package builders must not invoke the historical BitKeeper installer.

| Target | Recipe and scope |
| --- | --- |
| Debian 13+ | [Debian](debian/README.md), unsigned local binaries and testing sources via `make package-deb-source` |
| FreeBSD | [FreeBSD](freebsd/README.md), local PKG |
| Ubuntu 24.04/26.04 amd64 | [Ubuntu](ubuntu/README.md), testing DEB |
| Arch x86_64 | [Arch](arch/README.md), testing package; derivatives require separate validation |
| Fedora 44, AlmaLinux 10, openSUSE Leap 16.0 and Tumbleweed x86_64 | [RPM](rpm/README.md), testing SRPM and RPM |
| Alpine 3.23 x86_64 | [Alpine](alpine/README.md), experimental local testing APK |
| Gentoo amd64 | [Gentoo](gentoo/README.md), local overlay and testing binary |

See the [current native Linux package qualification evidence](qualification/README.md) (exact CLI/GUI job revisions and remaining gaps) and the [27 December 2026 native package qualification evidence](release-qualification-2026-12-27.md) (candidate, not stable; exact commits and artifact ZIP digests), the [verified checkpoint and scope](../doc/cs/DOC-55-SUPPORT-MATRIX.md), [Linux package validation](../doc/bitkeeper-linux-ci-package-validation.md) and [snapshot identity](release-manifest.md). No external distribution publication is implied.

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

GUI, web, help and dspec data are physically installed under `--datadir`
(default PREFIX/share/bitkeeper). Relative compatibility links in the private
runtime preserve historical BK_BIN access. Package managers must include these
links in their file lists. The public executable, manuals and reference
documents have independent destinations. Use `--disable-gui` for a Tk-free server build.
Do not declare or install bundled libraries in system mode.

The Debian and FreeBSD directories are reference packaging recipes, not
published or distribution-approved packages. Review maintainer identity,
upstream release metadata, copyright notices, generated file lists and the
distribution's policy before submitting a package. A core source tarball is
suitable as the upstream source; a full tarball is for standalone builds.

**Open release gate: artifact-specific license metadata.** The current RPM,
Arch, Alpine and Gentoo recipe license fields and the local/reference FreeBSD
metadata describe the primary Apache-2.0 project license only. They are not an
approved inventory of the terms of each distributed artifact. The core archive
includes tracked GNU diffutils, GNU patch and WinCtl source under GPL-2.0-or-later
(`src/gnu/diffutils/diff.c`, `src/gnu/patch/patch.c`,
`src/win32/pub/winctl/LICENSE`); the full archive adds third-party sources and
nested terms listed in [the vendor license audit](../vendor/LICENSES.md).
Unix and Windows staging also retains the GNU COPYING notices. Retaining those
notices does not establish that the GNU source is linked into a native binary.
Before publishing, review each source archive/SRPM separately from the actual
binary and installer inventories, including linked dependencies; correct the
respective package license metadata and complete Debian DEP-5. Do not treat
successful build or notice checks as approval to distribute, or change the
project's primary license based on this incomplete inventory.

## Local binary packages

From a clean Git checkout on Debian, install the Build-Depends from
debian/control (as well as dpkg-dev), then run `make package-deb`.
On FreeBSD, install the build dependencies listed in freebsd/Makefile,
then run `gmake package-pkg`. Both targets build from a fresh core archive
and put unsigned packages in build/packages. Move previous Debian .deb, .ddeb,
.changes and .buildinfo outputs aside before a new binary build; the
builder verifies the copied source metadata, binary archive contents and
the exact SHA256 artifact inventories in unsigned changes/buildinfo records.
They do not install anything
into the running system. Set PACKAGE_VERSION and PACKAGE_MAINTAINER to
override the local development snapshot metadata. For system Tcl/Tk 9.x
on FreeBSD use the matching TCLSH, WISH, TCL_PACKAGE and TK_PACKAGE
environment variables. Local packages are not official distribution releases;
copyright inventory, maintainer and policy review are still required.

## Reproducible local binary packages

The package builders use the source snapshot's commit time as
SOURCE_DATE_EPOCH by default (or a caller-provided epoch), a fixed locale and
timezone, and a standard umask. Debian uses dpkg-buildflags file-prefix
mapping and a deterministic changelog date. FreeBSD uses compiler
file-prefix mapping and an explicit pkg create timestamp (-t) with a single
compression thread (-T 1). The
reproducibility workflow compares complete .deb/.ddeb and .pkg files from two
independent build directories, not .buildinfo or .changes metadata. A
matching toolchain, package set and compression software are required.

### Regression evidence input snapshot

The CLI evidence checker records the exact selected test names and
SHA-256 of copied test files, common harness and fixtures at the
beginning of a run. At the end, the source inventory must still match,
and the actual object-tree copy next to its output must independently
match the same receipt. Missing, added or modified inputs, redirected
result files and empty suites cannot count as completed evidence.
Version 2 receipts intentionally require a fresh run; prior-format
receipts cannot qualify a new candidate. The snapshot is local
integrity evidence, not a signature or proof that these inputs
were executed. Partial/skipped/no-assertion logs remain distinct.
The current offline source inventory has 382 CLI test names and
490 copied inputs; the count is derived rather than hard-coded.

The [MINIX pkgsrc preparation](pkgsrc/README.md) records the current CLI system-dependency profile and named source notices; native MINIX PLIST and license review remain required.
