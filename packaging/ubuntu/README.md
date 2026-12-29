# Native Debian-family GUI testing builds

The shared [Debian rules](../debian/rules) export native `dpkg-buildflags`,
retain the distribution policy and request `hardening=+bindnow`. The actual
staged CLI ELF must satisfy PIE, interpreter, NX, RELRO, immediate binding
and stack-protector reference checks before packaging. Native Ubuntu testing
is distinct from Debian evidence. Ubuntu's native LTO policy is retained;
the compiler-driver link receives the actual compile-time prefix maps so that
link-generated DWARF does not include different private build directories.
The focused regression uses independent real GCC LTO builds. The exact
Ubuntu 24.04 candidate passed native main/debug package reproducibility in
the [27 December 2026 qualification record](../release-qualification-2026-12-27.md);
that evidence applies to its recorded revision and dependencies, not all
future Ubuntu or architecture variants.

Build separately on Debian 13 and Ubuntu 24.04 and 26.04 amd64 (Ubuntu with Universe enabled).
Use a fresh disposable container for each release. The native GUI workflow reuses the Debian source recipe, including its UNRELEASED metadata.
Keep all three binary outputs in separate directories because they can have identical file names.
The opt-in ref `tests/bitkeeper-debian-gui-*` selects the exact native GUI
qualification without scheduling the full build matrix.

Install the build dependencies in the disposable system.

```sh
sudo apt-get update
sudo apt-get install -y build-essential dpkg-dev debhelper pkgconf gperf groff \
  ghostscript bison flex tcl tk libssl-dev libpcre2-dev \
  liblz4-dev zlib1g-dev git file perl xvfb xauth fonts-dejavu-core
```

As a regular user, run in a reviewed checkout with a fresh output directory.

```sh
set -eu
make package-deb-source
commit=$(git rev-parse HEAD)
sources="$PWD/build/debian-source/$commit"
work=$(mktemp -d)
(
    cd "$work"
    dpkg-source -x "$sources"/bitkeeper_*.dsc bitkeeper
    cd bitkeeper
    test "$(cat .bk-source-revision)" = "$commit"
    dpkg-checkbuilddeps
    BK_NONET=YES dpkg-buildpackage -b -us -uc
)
set -- "$work"/bitkeeper_*.deb
test "$#" -eq 1
dpkg-deb -I "$1"
sh scripts/check-debian-gui-profile.sh "$1" amd64
sudo dpkg -i "$1"
test ! -e /usr/lib/bitkeeper/runtime
test ! -L /usr/lib/bitkeeper/runtime
BK_NONET=YES xvfb-run -a sh scripts/smoke-installed.sh /usr/bin/bk gui /usr/lib/bitkeeper /usr/share/bitkeeper
sudo dpkg -r bitkeeper
test ! -e /usr/bin/bk
test ! -L /usr/bin/bk
```

The GUI profile requires system Tcl and Tk as mandatory dependencies;
17 inert Debian metadata fixture checks guard this selection. The actual
installed smoke also drives the Diff and Check In tools on a private
local repository and verifies the new changeset. No package is published.
Use a machine without an existing BitKeeper installation. The workflow
retains the primary binary package and any matching debug symbol package (`.ddeb` on Ubuntu, or `.deb`), together with their verified
unsigned `.changes` and `.buildinfo` inventories. Keep build logs private.
Review licensing and packaging metadata before any distribution. No upload to a package repository is configured.
