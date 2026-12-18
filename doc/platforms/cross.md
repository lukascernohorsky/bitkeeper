# Cross-compiling BitKeeper on Linux

Use a fresh checkout on Debian 13 AMD64 for each target. Run package
installation as root and the build as a regular user. These procedures
produce staging trees. Keep the symlinks intact and test on the target
before deployment. For system installation use the [native packages](../installation.md).

## Linux ARM64

The [Linux workflow](../../.github/workflows/cross-linux.yml) also covers
private libraries. This example uses system libraries. Enabling arm64
changes APT configuration, so use a dedicated build environment.

```sh
dpkg --add-architecture arm64
apt-get update
apt-get install build-essential gcc-aarch64-linux-gnu binutils-aarch64-linux-gnu \
    pkgconf gperf groff ghostscript bison flex tcl git file perl \
    libc6:arm64 libc6-dev-arm64-cross libtommath-dev:arm64 \
    libtomcrypt-dev:arm64 libpcre2-dev:arm64 liblz4-dev:arm64 zlib1g-dev:arm64
```

In a new shell at the checkout root, select the target metadata and keep
the host interpreter for code generation.

```sh
export PKG_CONFIG_LIBDIR=/usr/lib/aarch64-linux-gnu/pkgconfig:/usr/share/pkgconfig
export BUILD_TCLSH=/usr/bin/tclsh TARGET_TCLSH=tclsh8.6 TARGET_WISH=wish8.6
./configure --build="$(cc -dumpmachine)" --host=aarch64-linux-gnu \
    --with-deps=system --with-tcl=system --with-tk=system \
    --prefix=/usr --libexecdir=/usr/lib/bitkeeper
make config-summary
make -j2 native-tools
make -j2
make install DESTDIR="$PWD/build/stage"
aarch64-linux-gnu-readelf -h build/stage/usr/lib/bitkeeper/bk | grep AArch64
tar -czf build/linux-arm64.tar.gz -C build/stage .
```

On the ARM64 target install matching runtime libraries, Tcl and Tk 8.6.
Extract the archive into an empty directory and run `./usr/bin/bk version`
and `./usr/bin/bk help bk` there.

## FreeBSD 15.0 AMD64

This is an experimental Clang/LLD cross build. Use the
[FreeBSD workflow](../../.github/workflows/cross-freebsd.yml) from this
checkout. Its sysroot step verifies the pinned base archive, extracts the
required headers and libraries and rewrites absolute symlinks.

```sh
apt-get update
apt-get install build-essential clang lld llvm pkgconf gperf groff ghostscript \
    bison flex tcl git curl xz-utils ca-certificates file perl python3
```

As a regular user, use a fresh shell at the checkout root without the
ARM64 exports. Prepare the sysroot in a subshell. Stop if verification
or extraction fails.

```sh
(
set -eu
mkdir -p build/freebsd-sysroot
curl --fail --location --proto '=https' --proto-redir '=https' \
  -o build/base.txz https://download.freebsd.org/releases/amd64/amd64/15.0-RELEASE/base.txz
# Pinned from freebsd-ports misc/freebsd-release-manifests.
printf '%s  %s\n' ac0c933cc02ee8af4da793f551e4a9a15cdcf0e67851290b1e8c19dd6d30bba8 build/base.txz | sha256sum -c -
tar -xJf build/base.txz --no-same-owner --no-same-permissions \
  -C build/freebsd-sysroot ./usr/include ./usr/lib ./lib ./libexec ./usr/libdata
rm build/base.txz
# Absolute target symlinks must never lead back into the Linux host.
python3 - <<'PY'
import os
from pathlib import Path
root = Path("build/freebsd-sysroot").resolve()
for p in root.rglob("*"):
    if p.is_symlink():
        dest = os.readlink(p)
        if dest.startswith("/"):
            p.unlink()
            p.symlink_to(os.path.relpath(root / dest.lstrip("/"), p.parent))
PY
)
```

Build against the verified sysroot and inspect the resulting executable.

```sh
export BUILD_TCLSH=/usr/bin/tclsh TARGET_TCLSH=tclsh8.6 TARGET_WISH=wish8.6
make fetch-deps COMPONENTS="libtommath libtomcrypt pcre2 lz4 zlib"
obj=$(mktemp -d)
./configure --objectdir="$obj" --host=x86_64-unknown-freebsd15.0 \
    --with-sysroot="$PWD/build/freebsd-sysroot" --with-deps=bundled \
    --with-tcl=system --with-tk=system --prefix=/usr/local --disable-compat-links
make -C "$obj" config-summary
make -C "$obj" -j2 native-tools
make -C "$obj" -j2
make -C "$obj" install DESTDIR="$obj/stage"
readelf -h "$obj/stage/usr/local/libexec/bitkeeper/bk" | grep FreeBSD
tar -czf build/freebsd-cross-stage.tar.gz -C "$obj/stage" .
```

On FreeBSD, install `tcl86 tk86` and extract into an empty directory.
Run `./usr/local/bin/bk version` and `./usr/local/bin/bk help bk`.
The workflow also tests the GUI on FreeBSD 15.1. Use the
[FreeBSD guide](freebsd.md) to build a managed package on FreeBSD.
