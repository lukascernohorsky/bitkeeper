# Gentoo amd64 local overlay

Use Git, Python 3, Bash, GNU coreutils (including GNU mv) and tar in a reviewed checkout.

```sh
out=$(sh scripts/package-community.sh gentoo)
cd "$out"
```

Copy overlay to /var/db/repos/bitkeeper-local on a disposable Gentoo
builder. Register that local path in /etc/portage/repos.conf/bitkeeper-local.conf
with the following settings. Keep the system gentoo repository available.

```ini
[bitkeeper-local]
location = /var/db/repos/bitkeeper-local
auto-sync = no
```

Copy the generated distfiles archive to the configured DISTDIR. The thin
Manifest records the file size, BLAKE2B and SHA-512. The ebuild deliberately
disables remote fetching. Review the local repository and test it with
the following commands on a builder accepting ~amd64 for this package.

```sh
emerge --pretend --verbose dev-vcs/bitkeeper::bitkeeper-local
FEATURES="test buildpkg" emerge --oneshot dev-vcs/bitkeeper::bitkeeper-local
bk version
bk help bk
emerge --unmerge dev-vcs/bitkeeper
```

## Native CI

The native job mounts an official Gentoo Portage snapshot alongside
the stage3 amd64 OpenRC environment. Dependencies may use binary packages.
BitKeeper itself is built from the generated overlay with tests enabled,
installed from the locally created binary package, exercised as a normal
user and removed. The job checks CLI, Tcl and local repository history.
It exports only the test gpkg and SHA256SUMS. The separate default GUI
qualification is opt-in via `tests/bitkeeper-gentoo-gui-*` or workflow
dispatch. It uses the same reviewed default `+tk` overlay and builds
BitKeeper from source; the CI-only virtual X server and fonts are not
package dependencies. It verifies installed Portage records (local
repository, enabled tk, mandatory Tcl/Tk >= 8.6 and OpenSSL 3),
the system GUI runtime layout, installed Tcl/Tk, actual native Diff and
Check In in an isolated local repository, a CLI repository round trip,
uninstall, and the exported binary package's SHA-256 ledger.
The host-only `sh scripts/test-gentoo-gui-profile.sh` exercises inert
metadata fixtures and is not proof of native installation.

## Optional CLI-only package

The ebuild enables the `tk` USE flag by default. To use the system Tcl
runtime without Tk or BitKeeper GUI assets, set `-tk` for this package
in `/etc/portage/package.use/bitkeeper-local`:

```text
dev-vcs/bitkeeper::bitkeeper-local -tk
```

Build and install in a clean Gentoo environment:

```sh
emerge --pretend --verbose dev-vcs/bitkeeper::bitkeeper-local
FEATURES="test buildpkg" emerge --oneshot dev-vcs/bitkeeper::bitkeeper-local
emerge --oneshot --usepkgonly --binpkg-respect-use=y dev-vcs/bitkeeper::bitkeeper-local
```

The same package name and version are used; Portage records the USE
flags in the binary package metadata. Keep GUI and CLI binary package
outputs separate. The isolated native CLI workflow checks the installed
USE flags, absence of the Tk package and GUI/private runtime, Tcl,
a local repository round trip, and removal. The default GUI recipe
remains unchanged in behavior.
