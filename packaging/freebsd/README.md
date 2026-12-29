# FreeBSD 15.2-RELEASE or later native package and local repository

For test qualification require both running kernel and installed userland
to be FreeBSD 15.2-RELEASE or a later RELEASE. The native package recipe
checks both actual version commands before source preparation or testing.
Build from a reviewed commit in a fresh jail with the dependencies used
by the freebsd-package matrix in .github/workflows/build-deps.yml.
Use separate clean reviewed checkouts and repositories for each ABI and Tcl/Tk pair.
The binary package filename for the same commit is identical across both
Tcl/Tk profiles, so never reuse a checkout with existing BitKeeper packages.
Existing BitKeeper output is refused, not silently overwritten.
The historical Ports Makefile is independent of this binary snapshot path.

```sh
export TCL_PACKAGE=tcl86 TK_PACKAGE=tk86
export TCLSH=/usr/local/bin/tclsh8.6 WISH=/usr/local/bin/wish8.6
gmake package-pkg
set -- build/packages/bitkeeper-*.pkg
test "$#" -eq 1 && test -s "$1" && test -f "$1" && test ! -L "$1" || exit 1
sh scripts/freebsd-repo.sh "$1" 8.6 build/pkg-repo
```

For 9.1 use tcl and tk, tclsh9.1 and wish9.1 and pass 9.1 to the script.
Only the exact supported package pairs are accepted: `tcl86:tk86`
(8.6) and `tcl:tk` (9.1). The configured system commands must match
the selected series and be owned by the corresponding installed package
origin. The script checks the package origin, prefix and exact
dependency list before indexing a copy, rejecting mixed, missing or duplicate
entries. Each query must actually succeed, including the comparison of the
package version with the selected local catalogue. The catalogue generator
checks the copied archive, a successful checksum command and the actual
output directory; it refuses existing or concurrently prepared outputs
from cooperating generators. Record the chosen profile alongside the
package and repository.
For a command-line-only package, keep system Tcl but do not install or
select Tk:

```sh
unset TK_PACKAGE WISH
export PACKAGE_PROFILE=cli TCL_PACKAGE=tcl86
export TCLSH=/usr/local/bin/tclsh8.6
gmake package-pkg
set -- build/packages/bitkeeper-*.pkg
test "$#" -eq 1 && test -s "$1" && test -f "$1" && test ! -L "$1" || exit 1
sh scripts/freebsd-repo.sh "$1" 8.6 build/pkg-repo cli
```

For Tcl 9.1 use `TCL_PACKAGE=tcl` and `TCLSH=/usr/local/bin/tclsh9.1`,
and catalogue series `9.1`. GUI is the backward-compatible default
(`PACKAGE_PROFILE=gui`). CLI packages declare exactly pcre2, liblz4 and
the selected Tcl dependency, reject any Tk/Wish selection and contain
no private runtime or GUI data. Use a separate clean checkout and local
catalogue for each profile; filenames coincide for a given commit.
The CLI native install smoke mode is `cli-only`; no display is needed.
Both Tcl series now have separate GUI and CLI qualification entries in
the FreeBSD 15.2-RELEASE package matrix. GUI retains the original artifact
names; CLI package and local repository artifacts use the `-nogui` suffix.
The CLI runner is prepared without Tk, Wish or Xvfb; it must verify the
actual dependency metadata, installed runtime profile, selected Tcl
series, ordinary local repository creation and revision retrieval, and
package removal. All four entries use the same staged Unix runtime
checker, including the relative GUI link and required image in GUI mode.
The two new CLI job variants are prepared, not yet native-qualified.
Run the offline metadata fixtures with
`sh scripts/test-freebsd-package-profile.sh` and
`sh scripts/test-freebsd-repo-metadata.sh`; the latter uses inert package
bytes and modeled pkg commands, including valid-looking failing outputs.
They do not prove a native
FreeBSD build or installation. Existing repository directories are refused. Distribute
only within a controlled test environment. This repository is unsigned.

In a disposable jail with matching dependencies already installed, run as
root from the checkout. Use a private, trusted checkout path without spaces.

```sh
set -eu
conf=$(mktemp -d)
trap 'rm -rf "$conf"' EXIT
printf 'bk_local: { url: "file://%s/build/pkg-repo", enabled: yes }\n' "$PWD" > "$conf/bk_local.conf"
pkg -R "$conf" update -f -r bk_local
pkg -R "$conf" install -y -r bk_local bitkeeper
pkg check -s bitkeeper
pkg check -d bitkeeper
/usr/local/bin/bk version
pkg delete -y bitkeeper
```

CI runs the interpreter and repository checks as an unprivileged user.
Only GUI qualification uses Xvfb. No permanent repository configuration
is installed on the host.

## FreeBSD reference port

Copy Makefile to a local ports overlay. Set an approved release tag/commit and maintainer, run `make makesum`, then `make stage`, `make makeplist`, `make stage-qa` and `make package`. Review the generated plist and license metadata before distribution. The pinned development snapshot is an example, not a released version.
