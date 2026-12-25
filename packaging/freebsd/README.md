# FreeBSD 15.2-RELEASE or later native package and local repository

For test qualification require FreeBSD 15.2-RELEASE or a later RELEASE. Build from a reviewed commit in a fresh jail with the dependencies used
by the freebsd-package matrix in .github/workflows/build-deps.yml.
Keep separate build directories and repositories for each ABI and Tcl/Tk pair.
The historical Ports Makefile is independent of this binary snapshot path.

```sh
export TCL_PACKAGE=tcl86 TK_PACKAGE=tk86
export TCLSH=/usr/local/bin/tclsh8.6 WISH=/usr/local/bin/wish8.6
gmake package-pkg
set -- build/packages/bitkeeper-*.pkg
test "$#" -eq 1 || exit 1
sh scripts/freebsd-repo.sh "$1" 8.6 build/pkg-repo
```

For 9.1 use tcl and tk, tclsh9.1 and wish9.1 and pass 9.1 to the script.
The script checks the package origin, prefix and dependencies before
indexing a copy. Existing repository directories are refused. Distribute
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

CI also runs the CLI, Tk and repository checks as an unprivileged user
under Xvfb. No permanent repository configuration is installed.

## FreeBSD reference port

Copy Makefile to a local ports overlay. Set an approved release tag/commit and maintainer, run `make makesum`, then `make stage`, `make makeplist`, `make stage-qa` and `make package`. Review the generated plist and license metadata before distribution. The pinned development snapshot is an example, not a released version.
