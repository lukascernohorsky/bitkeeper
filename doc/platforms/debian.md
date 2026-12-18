# BitKeeper on Debian 13 (trixie)

The [build workflow](../../.github/workflows/build-deps.yml) exercises
native source builds on AMD64 and ARM64. Its Debian package is AMD64.
Use a local build for another architecture. For an ARM64 target with an
AMD64 build host, see [cross compilation](cross.md).

## Install the AMD64 package

Download the [Debian artifact for 74f05bd8](https://github.com/lukascernohorsky/bitkeeper/actions/runs/50230866043/artifacts/17198076715)
while retained. Extract it into an empty directory. The package is an
unsigned CI build. Inspect its architecture, version and dependencies.

```sh
dpkg --print-architecture
dpkg-deb -I ./bitkeeper_*.deb
```

If the architecture matches, run the following as root in that directory.
The leading `./` tells APT to use the local file.

```sh
apt-get update
apt-get install ./bitkeeper_*.deb
```

## Build from a checkout

Install the tools and [package dependencies](../../packaging/debian/control)
as root. The last two packages provide a virtual X display for GUI tests.

```sh
apt-get update
apt-get install git build-essential dpkg-dev debhelper pkgconf gperf groff \
    ghostscript bison flex tcl tk libtommath-dev libtomcrypt-dev \
    libpcre2-dev liblz4-dev zlib1g-dev file perl xvfb xauth
```

As a regular user, get a clean tree and choose one route below.

```sh
git clone --branch master https://github.com/lukascernohorsky/bitkeeper.git
cd bitkeeper
git rev-parse HEAD
groff --version
```

### Produce a local DEB

```sh
make package-deb
dpkg-deb -I build/packages/bitkeeper_*.deb
```

The [package script](../../scripts/package-deb.sh) builds the committed
snapshot. With one matching package, run
`apt-get install ./build/packages/bitkeeper_*.deb` as root from the checkout.
The accompanying build metadata files are not installation inputs.

### Compile and test your current edits

Run as a regular user. The example uses Debian's layout under a staging root.

```sh
./configure --prefix=/usr --libexecdir=/usr/lib/bitkeeper --with-deps=system
make config-summary
make -j2
make install DESTDIR="$PWD/build/stage"
sh scripts/smoke-installed.sh "$PWD/build/stage/usr/bin/bk" cli
xvfb-run -a sh scripts/smoke-installed.sh "$PWD/build/stage/usr/bin/bk" gui
```

For CLI only, use a fresh tree, add `--disable-gui` and skip the Xvfb step.
If configure cannot link a library, check that its development package
is installed. If help generation fails, check for groff 1.23 or newer.

## Verify or remove the package

```sh
dpkg-query -W bitkeeper
/usr/bin/bk version
/usr/bin/bk help bk
```

Run `apt-get remove bitkeeper` as root to uninstall the managed package.
A staged build stays inside `build/stage` and has no APT entry.

[Installation overview](../installation.md) · [Build options](../building.md)
