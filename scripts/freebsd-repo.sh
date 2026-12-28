#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Create a single-ABI unsigned testing catalogue, without changing pkg settings.
set -eu
umask 022
export LC_ALL=C
[ "$#" -eq 3 ] || [ "$#" -eq 4 ] || { echo "usage: $0 PACKAGE.pkg 8.6|9.1 NEW_DIRECTORY [gui|cli]" >&2; exit 2; }
package=$1
case "$package" in -*) package=./$package;; esac
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
. "$root/scripts/freebsd-package-profile.sh"
case "$2:${4-gui}" in
    8.6:gui) bk_freebsd_profile tcl86 tk86 gui;;
    9.1:gui) bk_freebsd_profile tcl tk gui;;
    8.6:cli) bk_freebsd_profile tcl86 "" cli;;
    9.1:cli) bk_freebsd_profile tcl "" cli;;
    *) exit 2;;
esac
out=$3
[ -f "$package" ] && [ -s "$package" ] && [ ! -L "$package" ] || exit 2
name=${package##*/}
case "$name" in *[!A-Za-z0-9._+~-]*) exit 2;; esac
case "$name" in bitkeeper-*.pkg) ;; *) exit 2;; esac
case "$out" in -*|*/|'') exit 2;; esac
[ ! -e "$out" ] && [ ! -L "$out" ] || { echo "Refusing to overwrite $out" >&2; exit 2; }
# Both cooperating generators serialize publication in the same local build
# directory. Do not copy or index into any pre-existing output.
lock=$out.lock
mkdir "$lock" || { echo "Repository output is busy: $out" >&2; exit 1; }
work=
trap 'if [ -n "$work" ]; then rm -rf "$work"; fi; rmdir "$lock"' 0
trap 'exit 1' HUP INT TERM
[ ! -e "$out" ] && [ ! -L "$out" ] || exit 2
work=$(mktemp -d "$out.tmp.XXXXXX")
mkdir -p "$work/repo/All"
file="$work/repo/All/$name"
cp "$package" "$file"
identity=$(pkg query -F "$file" '%n %o %p') || {
    echo 'Unable to query package identity' >&2; exit 1;
}
test "$identity" = 'bitkeeper devel/bitkeeper /usr/local'
pkg query -F "$file" '%dn' > "$work/deps"
bk_freebsd_deps "$work/deps"
pkg repo "$work/repo"
catalogue()
{
    test -f "$1" && test -s "$1" && test ! -L "$1"
}
catalogue "$work/repo/meta.conf"
catalogue "$work/repo/packagesite.pkg" || catalogue "$work/repo/packagesite.txz"
# Indexing must preserve the privately copied archive.
test -f "$file" && test ! -L "$file" && cmp -s "$package" "$file"
hash=$(sha256 -q "$file") || exit 1
case "$hash" in ''|*[!0-9a-f]*) exit 1;; esac
test "${#hash}" -eq 64
printf '%s  All/%s\n' "$hash" "$name" > "$work/repo/SHA256SUMS"
[ ! -e "$out" ] && [ ! -L "$out" ] || {
    echo "Repository output appeared during generation: $out" >&2; exit 1;
}
mv "$work/repo" "$out"
# Do not credit a skipped or nested move; the exact published path must
# contain the verified package and the generated catalogue.
test ! -e "$work/repo" && test ! -L "$work/repo"
test -d "$out" && test ! -L "$out"
catalogue "$out/meta.conf"
catalogue "$out/packagesite.pkg" || catalogue "$out/packagesite.txz"
catalogue "$out/SHA256SUMS"
test -f "$out/All/$name" && test ! -L "$out/All/$name" && cmp -s "$package" "$out/All/$name"
