# BitKeeper on FreeBSD 15

Choose one route. Use a package for a managed installation, or stage a
source build to test changes without replacing an installed copy.
The [workflow](../../.github/workflows/build-deps.yml) builds from source
on 15.0 and tests local packages on 15.1 AMD64. It uses latest ports for
the package jobs. Check versions on quarterly before choosing a variant.

## Install a prebuilt package

Download the [Tcl/Tk 8.6 package](https://github.com/lukascernohorsky/bitkeeper/actions/runs/50230866043/artifacts/17196644872)
or [Tcl/Tk 9.1 package](https://github.com/lukascernohorsky/bitkeeper/actions/runs/50230866043/artifacts/17197167234).
These are unsigned CI artifacts for snapshot `74f05bd8`. Sign in to GitHub
and extract one ZIP into an empty directory. If the artifact has expired
or the dependency versions differ, build locally below.

In that directory, check the ABI and dependencies against the host or jail.

```sh
uname -m
pkg info -F ./bitkeeper-*.pkg
pkg info -d -F ./bitkeeper-*.pkg
```

Install any missing dependencies from the same package repository as the
rest of the system. The 8.6 variant uses `tcl86 tk86` and the CI 9.1
variant uses `tcl tk`. Both require `libtommath libtomcrypt pcre2 liblz4`.
As root, install the one package you inspected.

```sh
pkg add ./bitkeeper-*.pkg
```

## Build locally

Install prerequisites as root. The base system supplies Clang and zlib.
In a jail, check that the compiler, system headers and linker are present.

```sh
pkg install git gmake pkgconf gperf groff ghostscript10 bison flex \
    libtommath libtomcrypt pcre2 liblz4 tcl86 tk86
```

Run the rest as a regular user in `/bin/sh`. Use a fresh checkout.

```sh
git clone --branch master https://github.com/lukascernohorsky/bitkeeper.git
cd bitkeeper
git rev-parse HEAD
export TCLSH=/usr/local/bin/tclsh8.6 WISH=/usr/local/bin/wish8.6
export TCL_PACKAGE=tcl86 TK_PACKAGE=tk86
```

For 9.1, install `tcl tk` instead of `tcl86 tk86` above, verify that both
9.1 executables exist, and replace the four settings before building.

```sh
export TCLSH=/usr/local/bin/tclsh9.1 WISH=/usr/local/bin/wish9.1
export TCL_PACKAGE=tcl TK_PACKAGE=tk
test -x "$TCLSH" && test -x "$WISH"
```

### Produce a local package

```sh
gmake package-pkg
pkg info -F build/packages/bitkeeper-*.pkg
```

The [builder](../../scripts/package-pkg.sh) exports the committed source.
Uncommitted edits are excluded. As root in the checkout, run
`pkg add ./build/packages/bitkeeper-*.pkg` with exactly one matching file.

### Stage a source build

This route includes working tree edits. Start from the checkout root.
For a headless build, unset WISH and add `--disable-gui` to configure.
Tcl is required even for CLI builds.

```sh
./configure --prefix=/usr/local --with-deps=system
gmake config-summary
gmake -j2
gmake install DESTDIR="$PWD/build/stage"
sh scripts/smoke-installed.sh "$PWD/build/stage/usr/local/bin/bk" cli
```

Keep the staged tree together. The public executable is a relative symlink.
For a GUI check on an X display, repeat the last command with `gui`.

## Verify or remove a managed installation

```sh
pkg info bitkeeper
/usr/local/bin/bk version
/usr/local/bin/bk help bk
```

If `command -v bk` selects another copy, check PATH and refresh the shell's
command cache. To uninstall the managed package, run `pkg delete bitkeeper`
as root. For a staged build, only the staging directory belongs to this test.

[Installation overview](../installation.md) · [Build options](../building.md)
