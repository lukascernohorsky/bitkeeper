# Debian 13+ testing packages

Run these commands from a reviewed Git revision on Debian 13 with Git,
GNU Make, GNU coreutils, dpkg-dev, gzip and xz-utils installed. The binary build also
needs the Build-Depends from `packaging/debian/control`.
The shared Debian/Ubuntu rules export actual `dpkg-buildflags` to the
custom configure and add `hardening=+bindnow` while retaining the distribution
flags and reproducible path mapping. Before packaging, the actual staged CLI
ELF must pass PIE, interpreter, NX and RELRO checks and show immediate binding
and a stack protector runtime reference. This gate also runs when the normal
test target is disabled; it does not execute the inspected ELF.
When native `dpkg-buildflags` enable LTO, the rules also carry the actual
compile-time file/debug/macro prefix maps into the compiler-driver link.
LTO creates additional DWARF units at link time; without the maps those
units can embed private build paths and alter the executable and dbgsym
Build IDs. Native builds without LTO retain their existing linker flags.

## Prepare unsigned sources for OBS

```sh
make package-deb-source
commit=$(git rev-parse HEAD)
sources="$PWD/build/debian-source/$commit"
ls -l "$sources"
sha256sum "$sources"/*
```

The target uses the committed core archive and the existing quilt recipe.
It creates a .dsc, an .orig.tar.gz and a .debian.tar.xz. The version
contains the commit time in UTC and the abbreviated Git revision.
The output directory must be new. Move the previous result aside before
rebuilding the same commit. Before publication the script independently
checks the unsigned .dsc format, source, binary name, architecture and
exact snapshot version, and compares the SHA-256 names, byte counts and
digests with exactly the two source archives. Extra files (including
hidden files), missing archives, symlinks and duplicate metadata fail.
It also confirms the uploaded upstream archive is byte-identical to the
committed core archive. The actual dpkg-source extraction must reproduce
the entire source and Debian metadata tree, symlink destinations and
executable-path inventory. Only the exact normal unpatched quilt .pc
housekeeping files are permitted; arbitrary .pc data is not ignored.

For a separate read-only integrity check of a transferred unsigned
source output set, supply the independently expected complete version:

```sh
perl scripts/check-debian-source-metadata.pl "$sources" "<expected-version>"
```

The check uses dpkg-dev's Dpkg::Control and core Perl Digest::SHA with no
new dependencies, prints `BK_DEBIAN_SOURCE_METADATA_OK` on success,
and neither extracts nor installs anything. It establishes local file
agreement, not a publisher signature or a native binary build. The
existing native Debian test step also runs
`sh scripts/test-debian-source-package.sh`: real dpkg-source and
`make package-deb-source` on inert committed sources, reproducible
output, and explicit refusal of incomplete/mismatched metadata or
changed reconstructed contents, links, executable modes and quilt state.

To rebuild from those three files outside the checkout, run as a regular
user in the same shell with the build dependencies installed.

```sh
(
    set -eu
    work=$(mktemp -d)
    cd "$work"
    dpkg-source -x "$sources"/bitkeeper_*.dsc bitkeeper
    cd bitkeeper
    test "$(cat .bk-source-revision)" = "$commit"
    BK_NONET=YES dpkg-buildpackage -b -us -uc
    dpkg-deb -I ../bitkeeper_*.deb
    printf 'Local build directory %s\n' "$work"
)
```

The existing `make package-deb` remains available for a direct binary
build. The binary output directory must contain no previous Debian
`.deb`, `.ddeb`, `.changes` or `.buildinfo` files; move all of them aside before
rebuilding. The builder requires exactly the expected BitKeeper binary
(and permits the corresponding optional debug-symbol package), checks the
actual package name, full version including epoch, host architecture and
readable archive contents, and requires one corresponding nonempty
`.changes` and `.buildinfo`. Both unsigned Deb822 records must report
the same source, full version and architecture. The buildinfo Binary field
lists every binary package; dpkg-genchanges omits the `.ddeb` identity
from its Binary field but still includes the debug artifact in its checksum
ledger. Both views must match the corresponding actual package inventory.
A debug-symbol package may use `.deb` on Debian or `.ddeb` on Ubuntu;
both forms are validated and preserved, but never both for one build.
Their SHA256 entries must identify every expected artifact with its
actual size and digest (including the buildinfo file in changes).
The builder verifies the copied committed core archive before extraction.
The complete binary set is copied into a private directory on the output
filesystem, revalidated there and published with non-overwriting hardlinks
to the existing `build/packages` names. Cooperating builders are serialized
by a temporary `.debian-publish.lock` directory. Ordinary copy, link or
verification failures roll back only this invocation's matching links;
unrelated artifacts remain untouched. The published set is verified again.
A sudden machine failure or SIGKILL is not an atomic multi-file operation:
if the lock or a hidden `.debian-stage.*` directory remains, inspect the
output and move any incomplete set aside before removing stale staging or
lock directories. Do not remove an active builder's lock.
This does not verify signatures or qualify a native build.
The offline fixture check `sh scripts/test-debian-package-output.sh`
uses real tiny Debian packages and metadata from dpkg-genbuildinfo and
dpkg-genchanges, including actual publication and controlled copy/link and
final-verification failures, not BitKeeper or a package installation.
CI also rebuilds the .dsc in a temporary directory on Debian 13.

## Review before transfer

This is an UNRELEASED testing snapshot. It uses the public placeholder
from the committed control file. Complete the copyright inventory and
review the maintainer identity before release. Inspect the archive and
the .dsc before any public upload. Only the .dsc and the two referenced
source archives belong in a fresh OBS testing package checkout. Keep
client settings, logs, signing material, .changes and .buildinfo outside it.
No OBS credentials or signing keys are required for local preparation.
The target performs no upload. A successful local rebuild still requires
separate validation against the configured OBS repositories.

## Optional command-line-only build (Debian and Ubuntu)

GUI support remains the default. To build a local CLI package using the
system Tcl without Tk or a private Tcl/Tk runtime, activate the standard
Debian `nogui` build profile in a clean reviewed checkout:

```sh
DEB_BUILD_PROFILES=nogui make package-deb
```

The local builder adds `+nogui` to its default package revision. An explicit
`PACKAGE_VERSION` must also end in `+nogui`; the GUI profile refuses this
suffix to distinguish the artifacts. The package is still named `bitkeeper`,
so CLI and GUI packages are alternatives, not side-by-side installations.
For a source-package rebuild in a separate clean workspace, use
`dpkg-buildpackage -Pnogui -b -us -uc`; keep the release's versioning and
catalogue policy explicit if publishing different profiles.

The build dependencies omit Tk only for this profile, and the final control
metadata retains Tcl while omitting its Tk dependency. All ELF hardening
checks still apply. The staging check rejects GUI payloads and private
runtimes, including dangling links; the default GUI build must have the
actual GUI assets and relocation link. Before publication,
`make package-deb` additionally inspects the actual assembled CLI .deb:
mandatory system Tcl, no Tk package dependency or recommendation,
expected CLI files and public link, file permissions, no private GUI or
runtime and no direct Tk ELF dependency. To inspect an already built
package without installing or executing it:

```sh
sh scripts/check-debian-cli-profile.sh package.deb amd64
```

The check uses existing dpkg-dev, binutils and build tools. It is not a
claim that every possible transitive dependency is absent. The real dpkg metadata and staged
fixture checks exercise both profiles without executing package contents.
A complete native package build/install/remove is a separate qualification.


### Native Ubuntu 24.04 host qualification

The native CLI workflow uses an ordinary Ubuntu 24.04 GitHub-hosted runner
for that platform, checking the actual OS release. It does not pull an
Ubuntu container or remove preinstalled system packages. The package
build and installed repository smoke run as an ordinary user; sudo is
used for normal apt dependency installation and installation/removal of
the test BitKeeper package only. The Debian 13 and Ubuntu 26.04 container
lanes retain their stricter requirement that Wish is absent on the
entire build host. The Ubuntu 24.04 host lane reports any preinstalled
Wish and qualifies the package's dependencies, actual payload, CLI
operation and uninstall, not a Tk-free host. All lanes share the same
native build / installed repository test entrypoint. A purpose-specific
proof branch with prefix `tests/bitkeeper-debian-nogui-ubuntu24-host-`
runs just the host lane; general native CLI runs retain both container
lanes serially before the host lane. A host-only pass cannot qualify
the unrun container platforms.

The host lane was verified on the #338 code tree in
[native CLI CI #6](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52704070181/job/163110158616).
The actual package build, prepublication checks, installation, local
repository round trip and removal succeeded. See the [exact qualification
evidence](../qualification/README.md) for the checkout, tree and limitations.
