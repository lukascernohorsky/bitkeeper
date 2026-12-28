#!/bin/sh
# Build an unsigned local Debian binary package from a clean committed archive.
set -eu
umask 022
export LC_ALL=C TZ=UTC
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
cd "$root"
command -v dpkg-buildpackage >/dev/null 2>&1 || { echo "Install dpkg-dev and the debian/control build dependencies." >&2; exit 1; }
. ./scripts/snapshot-version.sh
. ./scripts/debian-package-output.sh
# Keep the CLI and default local binary artifacts distinguishable.
profile=gui
set -f
for selected in ${DEB_BUILD_PROFILES:-}; do
    [ "$selected" != nogui ] || profile=cli
done
set +f
if [ "$profile" = cli ]; then
    version=${PACKAGE_VERSION:-$snapshot-1+nogui}
    case "$version" in *+nogui) ;; *) echo "nogui local PACKAGE_VERSION must end in +nogui" >&2; exit 2;; esac
else
    version=${PACKAGE_VERSION:-$snapshot-1}
    case "$version" in *+nogui) echo "GUI local package must not use a +nogui version" >&2; exit 2;; esac
fi
maintainer=${PACKAGE_MAINTAINER:-Local BitKeeper build <maintainer@example.invalid>}
case "$version" in ''|*[!0-9A-Za-z.+:~-]*) echo "Invalid Debian version" >&2; exit 2;; esac
case "$maintainer" in *'
'*) echo "Invalid maintainer" >&2; exit 2;; esac
architecture=$(dpkg-architecture -qDEB_HOST_ARCH)
dpkg --validate-version "$version"
mkdir -p build/packages
bk_debian_fresh_output build/packages
work=$(mktemp -d "${TMPDIR:-/tmp}/bk-package-deb.XXXXXX")
trap 'rm -rf "$work"' 0
trap 'exit 1' HUP INT TERM
git show "$commit:scripts/dist.sh" > "$work/dist.sh"
cmp -s "$work/dist.sh" scripts/dist.sh || {
    echo 'Commit changes to scripts/dist.sh before preparing a snapshot.' >&2
    exit 1
}
archive=$(sh scripts/dist.sh core)
test "$archive" = "build/dist/bitkeeper-$rev-core.tar.gz"
cp "$archive" "$work/core.tar.gz"
sh scripts/verify-source-archive.sh "$work/core.tar.gz" "$commit" "$rev" "$epoch"
tar -xzf "$work/core.tar.gz" -C "$work"
tree="$work/bitkeeper-$rev"
SOURCE_DATE_EPOCH=${SOURCE_DATE_EPOCH:-$(cat "$tree/.bk-source-epoch")}
case "$SOURCE_DATE_EPOCH" in ''|*[!0-9]*) echo "Invalid SOURCE_DATE_EPOCH" >&2; exit 2;; esac
export SOURCE_DATE_EPOCH
cp -R "$tree/packaging/debian" "$tree/debian"
# Binary-only local build; release maintainers provide the real source
# package changelog and fully reviewed machine-readable copyright metadata.
date=$(date -Ru -d "@$SOURCE_DATE_EPOCH")
printf 'bitkeeper (%s) UNRELEASED; urgency=medium\n\n  * Local snapshot %s.\n\n -- %s  %s\n' "$version" "$rev" "$maintainer" "$date" > "$tree/debian/changelog"
awk -v m="$maintainer" '/^Maintainer:/ {$0="Maintainer: " m} {print}' "$tree/debian/control" > "$tree/debian/control.new"
mv "$tree/debian/control.new" "$tree/debian/control"
# Preserve reviewed packaging metadata when present. Until the inventory
# is complete, retain the explicitly labelled local-build fallback.
if [ ! -e "$tree/debian/copyright" ]; then
    {
        printf '%s\n\n' 'Local development package. Upstream license and attribution follow; this is not a reviewed Debian copyright inventory.'
        cat "$tree/LICENSE" "$tree/NOTICE"
    } > "$tree/debian/copyright"
fi
[ -s "$tree/debian/copyright" ] || { echo "Missing or empty Debian copyright metadata" >&2; exit 1; }
(
    cd "$tree"
    export GIT_CEILING_DIRECTORIES="$work"
    if git rev-parse --is-inside-work-tree >/dev/null 2>&1; then exit 1; fi
    dpkg-buildpackage -b -us -uc
)
primary=$(bk_debian_binary_output "$work" "$version" "$architecture" "$root/scripts/check-debian-binary-metadata.pl") || {
    echo "Missing or inconsistent Debian binary output" >&2
    exit 1
}
# Refuse to overwrite earlier artifacts, including debug and metadata.
bk_debian_fresh_output "$root/build/packages"
for f in "$work"/*.deb "$work"/*.ddeb "$work"/*.changes "$work"/*.buildinfo; do
    if [ "$f" = "$work/*.ddeb" ] && [ ! -e "$f" ] && [ ! -L "$f" ]; then continue; fi
    cp "$f" "$root/build/packages/"
done
published=$(bk_debian_binary_output "$root/build/packages" "$version" "$architecture" "$root/scripts/check-debian-binary-metadata.pl")
test "${published##*/}" = "${primary##*/}"
printf '%s\n' "Debian package output: $published"
