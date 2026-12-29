# Testing RPM snapshots on x86_64

Build independently on Fedora 44, openSUSE Tumbleweed, openSUSE Leap 16.0 and AlmaLinux 10. Use an isolated
container or VM with a clean build account and no previous BitKeeper install.
The generator uses the committed core archive and spec template. It needs
Git, GNU tar, gzip, GNU coreutils and a writable build directory.

## Dependencies

Use the distribution's normal repositories. The CI package list lives in
`.github/workflows/rpm-packages.yml`. Run the following in Bash as root in
the disposable environment, choosing the matching package manager.

```bash
common=(rpm-build gcc make git gperf bison flex file perl tar gzip
        openssl-devel tcl tk diffutils patch
        'pkgconfig(libpcre2-8)' 'pkgconfig(liblz4)' 'pkgconfig(zlib)'
        util-linux which findutils)
if [ -f /etc/almalinux-release ]; then
    dnf install -y epel-release almalinux-release-devel
    dnf --enablerepo=crb install -y "${common[@]}" shadow-utils pkgconf-pkg-config \
        groff ghostscript redhat-rpm-config perl-core dejavu-sans-fonts
    dnf --enablerepo=crb --enablerepo=devel install -y xorg-x11-server-Xvfb
elif command -v dnf >/dev/null; then
    dnf install -y "${common[@]}" xorg-x11-server-Xvfb shadow-utils pkgconf-pkg-config groff ghostscript \
        redhat-rpm-config perl-core dejavu-sans-fonts
else
    zypper --non-interactive refresh
    zypper --non-interactive install "${common[@]}" xorg-x11-server-Xvfb shadow pkg-config groff-full ghostscript dejavu-fonts binutils
fi
```

On AlmaLinux 10 the disposable build container uses EPEL and CRB.
The almalinux-release-devel package supplies the repository definition.
The additional devel repository is enabled only for installing Xvfb for
the smoke test. Keep that transaction separate from the build dependencies.
Treat the result as specific to AlmaLinux 10. Other Enterprise Linux variants
need separate validation. Preserve the target name in artifact storage,
especially when different distributions produce identical RPM filenames.

The recipe generator requires a successful SHA-256 command and exactly 64
lowercase hexadecimal digits from the copied archive. Missing required or
unresolved template fields stop preparation before publishing the directory.
The offline `scripts/test-package-recipe-outputs.sh` exercises both actual
generators with a small local Git fixture, without building either package.

## Source and binary builds

Run as a regular user from a reviewed Git checkout. Use a short absolute
path without whitespace. Move an existing output aside before repeating
the same revision. The script refuses to overwrite a snapshot.

```bash
set -eu
top=$(sh scripts/package-rpm.sh)
rpmbuild --define "_topdir $top" -bs "$top/SPECS/bitkeeper.spec"
set -- "$top"/SRPMS/bitkeeper-*.src.rpm
test "$#" -eq 1
rebuild=$(mktemp -d)
(cd "$rebuild" && rpmbuild --define "_topdir $rebuild" --rebuild "$1")
arch=$(rpm --eval '%{_target_cpu}')
set -- "$rebuild"/RPMS/"$arch"/bitkeeper-[0-9]*."$arch".rpm
test "$#" -eq 1
rpm -qpi "$1"
rpm -qpR "$1"
rpm -qpl "$1"
```

The build verifies the archive SHA-256, full Git revision and timestamp,
uses system libraries and runs make test-build. On openSUSE, the recipe
retains distribution `optflags` and linker policy and explicitly builds PIE
with stack protection, non-executable stack and immediate binding/RELRO.
The staged CLI ELF must satisfy those properties before the package is accepted.
Review the .src.rpm and
binary package separately. The snapshot package uses the project's
top-level license and preserves the installed third-party notices. Complete
the license inventory before release. Local RPM metadata can contain the
build host or packager name. Inspect it before sharing and keep private
RPM configuration, credentials, signing material and logs out of the sources.

## Disposable installation test

In the same shell on an isolated test system with the required packages
installed and an active X display, run the following from the checkout.
The CI job starts Xvfb instead of requiring a desktop.

```bash
sudo rpm -ivh "$1"
rpm -V bitkeeper
BK_NONET=YES sh scripts/smoke-installed.sh /usr/bin/bk gui
sudo rpm -e bitkeeper
test ! -e /usr/bin/bk
test ! -L /usr/bin/bk
```

The opt-in `tests/bitkeeper-rpm-gui-*` workflow runs the four native
GUI RPM targets, with at most two concurrent jobs. Each target validates
its OS and exact checkout, the mandatory Tcl and Tk dependencies in the
built RPM, the default (not `1.nogui`) release, and the actual installed
GUI/data layout without a private runtime. The smoke test confirms Tcl/Tk
8.6 or newer, Diff and Check In in a local repository, and removal.
`sh scripts/test-rpm-gui-profile.sh` exercises the metadata guard using
inert files; it is not native package evidence.

CI retains the source RPM and binary RPM after a successful test. No
signing or external repository upload is configured. OBS integration is
deferred until the distribution recipes have been tested.

## Optional CLI-only RPM (no Tk dependency)

The default remains the Tcl/Tk GUI package. The RPM build conditional
`gui` can be disabled for a smaller command-line installation using the
system Tcl. Keep the same conditional at both source and binary stages:

```bash
top=$(sh scripts/package-rpm.sh)
rpmbuild --define "_topdir $top" --without gui -bs "$top/SPECS/bitkeeper.spec"
set -- "$top"/SRPMS/bitkeeper-*.src.rpm
test "$#" -eq 1
rebuild=$(mktemp -d)
(cd "$rebuild" && rpmbuild --define "_topdir $rebuild" --without gui --rebuild "$1")
```

The CLI release has a distinct `1.nogui` suffix, but the package name
remains `bitkeeper`; choose one variant, not a side-by-side installation.
The CLI build and runtime metadata omit Tk, retain Tcl and all remaining
system dependencies, and do not require Xvfb or bundled runtime files.
Both variants validate the installed stage before packaging, and preserve
the existing normal build tests and SUSE ELF checks. The CLI variant
rejects GUI files and even dangling GUI/runtime symlinks.

`sh scripts/test-package-runtime-profile.sh` exercises the real stage
checker on inert temporary files; it does not build or execute BitKeeper.
The isolated `tests/bitkeeper-rpm-nogui-*` workflow qualifies one
native target per run: Fedora 44 by default, openSUSE Leap 16.0 with
a `tests/bitkeeper-rpm-nogui-opensuse-leap-*` branch, or AlmaLinux 10 with
a `tests/bitkeeper-rpm-nogui-almalinux-*` branch, or openSUSE Tumbleweed
with a `tests/bitkeeper-rpm-nogui-opensuse-tumbleweed-*` branch. Manual
dispatch selects the exact target. Fedora's CLI build/install/local repository
roundtrip/removal passed [native CI #1](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52402091150).
The Leap job explicitly verifies its OS version and SUSE RPM macros,
requires the real expanded CLI spec to retain the staged ELF hardening
checks, and performs the same actual source/binary rebuild and smoke
checks without Tk. Leap passed [native CI #3](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52427145051).
AlmaLinux verifies release 10 and the actual RHEL RPM macro, enables the
existing EPEL/CRB build dependencies without Tk or Xvfb, and uses the same
source RPM rebuild, installed local repository and uninstall checks.
AlmaLinux passed [native CI #4](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52435421860).
Tumbleweed verifies its OS identity, actual rolling snapshot date in
VERSION_ID and SUSE RPM macros, keeps the same real expanded-spec ELF
hardening checks and CLI install test without Tk. Tumbleweed passed [native CI #5](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52443598791) at VERSION_ID=20261227; a floating image tag does not establish a fixed release. See the [native Linux evidence table](../qualification/README.md) for all tested snapshots.
The local recipe tests by themselves do not establish native RPM
qualification.

For conditional build syntax see the
[RPM conditional builds manual](https://rpm.org/docs/6.0.x/manual/conditionalbuilds.html).
