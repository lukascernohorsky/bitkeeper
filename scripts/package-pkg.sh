#!/bin/sh
# Create a local unsigned FreeBSD binary package from a clean source archive.
set -eu
umask 022
export LC_ALL=C TZ=UTC
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
cd "$root"
sh scripts/check-freebsd-test-release.sh --native-host
. ./scripts/snapshot-version.sh
. ./scripts/freebsd-package-profile.sh
version=${PACKAGE_VERSION:-$base_version.g$stamp.$rev}
maintainer=${PACKAGE_MAINTAINER:-maintainer@example.invalid}
tclpkg=${TCL_PACKAGE:-tcl86}
profile=${PACKAGE_PROFILE-gui}
case "$profile" in
    gui) tkpkg=${TK_PACKAGE:-tk86};;
    cli)
        [ -z "${TK_PACKAGE:-}${WISH:-}" ] || {
            echo "CLI package cannot select Tk or Wish" >&2; exit 2;
        }
        tkpkg=;;
    *) echo "PACKAGE_PROFILE must be gui or cli" >&2; exit 2;;
esac
bk_freebsd_profile "$tclpkg" "$tkpkg" "$profile"
TCLSH="${TCLSH:-/usr/local/bin/$bk_tclsh}"
kinds=tcl
if [ "$bk_gui" = yes ]; then
    WISH="${WISH:-/usr/local/bin/$bk_wish}"
    kinds="tcl tk"
else
    WISH=
fi
bk_freebsd_interpreters "$TCLSH" "$WISH"
for kind in $kinds; do
    case "$kind" in tcl) interpreter=$TCLSH; dependency=$tclpkg;; tk) interpreter=$WISH; dependency=$tkpkg;; esac
    command_path=$(command -v "$interpreter") || exit 1
    [ -x "$command_path" ] || exit 1
    expected_origin=$(pkg query '%o' "$dependency") || exit 1
    actual_origin=$(pkg which -qo "$command_path") || exit 1
    bk_freebsd_origin "$expected_origin" "$actual_origin"
done
export TCLSH WISH
case "$version:$maintainer" in *[!A-Za-z0-9.+_:@-]*) echo "Invalid package metadata" >&2; exit 2;; esac
mkdir -p build/packages
bk_freebsd_fresh_output build/packages
work=$(mktemp -d "${TMPDIR:-/tmp}/bk-package-pkg.XXXXXX")
trap 'rm -rf "$work"' 0
trap 'exit 1' HUP INT TERM
archive=$(sh scripts/dist.sh core)
test "$archive" = "build/dist/bitkeeper-$rev-core.tar.gz"
cp "$archive" "$work/source.tar.gz"
sh scripts/verify-source-archive.sh "$work/source.tar.gz" "$commit" "$rev" "$epoch"
tar -xzf "$work/source.tar.gz" -C "$work"
tree="$work/bitkeeper-$rev"
SOURCE_DATE_EPOCH=${SOURCE_DATE_EPOCH:-$(cat "$tree/.bk-source-epoch")}
case "$SOURCE_DATE_EPOCH" in ''|*[!0-9]*) echo "Invalid SOURCE_DATE_EPOCH" >&2; exit 2;; esac
export SOURCE_DATE_EPOCH
stage="$work/stage"
meta="$work/meta"
mkdir -p "$stage" "$meta"
(
    cd "$tree"
    export GIT_CEILING_DIRECTORIES="$work"
    if git rev-parse --is-inside-work-tree >/dev/null 2>&1; then exit 1; fi
    CFLAGS="${CFLAGS:--O2 -g} -ffile-prefix-map=$tree=/usr/src/bitkeeper"
    export CFLAGS
    if [ "$bk_gui" = yes ]; then
        ./configure --prefix=/usr/local --with-deps=system --with-tcl=system --with-tk=system
    else
        ./configure --prefix=/usr/local --disable-gui --with-deps=system --with-tcl=system
    fi
    bk_freebsd_config build/config.mk
    grep -qx LEGACY_DIGEST_PROVIDER=libcrypto src/conf.mk
    gmake -j"${JOBS:-2}"
    gmake test-build
    gmake install DESTDIR="$stage"
)
bk_freebsd_stage "$stage" "$root/scripts/check-package-runtime-profile.sh" || { echo "Staged runtime does not match package profile" >&2; exit 1; }
mkdir -p "$stage/usr/local/share/licenses/bitkeeper"
cp "$tree/LICENSE" "$tree/NOTICE" "$stage/usr/local/share/licenses/bitkeeper/"
# pkg create consumes an explicit manifest and plist; use the installed
# package database for the exact dependency names, origins and versions.
{
    printf 'name: "bitkeeper"\nversion: "%s"\norigin: "devel/bitkeeper"\n' "$version"
    if [ "$bk_gui" = yes ]; then
        description="BitKeeper development snapshot with command-line and Tcl/Tk graphical tools."
    else
        description="BitKeeper development snapshot with command-line tools and system Tcl."
    fi
    printf 'comment: "Distributed source control system"\ndesc: "%s"\n' "$description"
    printf 'maintainer: "%s"\nwww: "https://github.com/lukascernohorsky/bitkeeper"\nprefix: "/usr/local"\n' "$maintainer"
    printf 'categories: ["devel"]\nlicenses: ["APACHE20"]\nlicenselogic: "single"\ndeps: {\n'
    for dep in pcre2 liblz4 "$tclpkg" ${tkpkg:+"$tkpkg"}; do
        record=$(pkg query '%n %o %v' "$dep") || exit 1
        set -- $record
        [ "$#" -eq 3 ] && [ "$1" = "$dep" ] || exit 1
        printf '  "%s": { origin: "%s", version: "%s" },\n' "$1" "$2" "$3"
    done
    printf '}\n'
} > "$meta/+MANIFEST"
{
    printf '@owner root\n@group wheel\n'
    (cd "$stage/usr/local" && find . \( -type f -o -type l \) -print | sed 's|^\./||' | LC_ALL=C sort)
} > "$work/plist"
pkg create -t "$SOURCE_DATE_EPOCH" -T 1 -m "$meta" -p "$work/plist" -r "$stage" -o "$root/build/packages"
package=$(bk_freebsd_single_output "$root/build/packages")
case "${package##*/}" in "bitkeeper-$version.pkg") ;; *) echo "Unexpected package filename: $package" >&2; exit 1;; esac
pkg query -F "$package" '%dn' > "$work/deps"
bk_freebsd_deps "$work/deps"
printf '%s\n' "FreeBSD package output: $package"
