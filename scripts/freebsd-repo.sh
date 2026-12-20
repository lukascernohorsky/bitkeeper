#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Create a single-ABI unsigned testing catalogue, without changing pkg settings.
set -eu
umask 022
export LC_ALL=C
[ "$#" -eq 3 ] || { echo "usage: $0 PACKAGE.pkg 8.6|9.1 NEW_DIRECTORY" >&2; exit 2; }
package=$1
case $2 in
    8.6) tcl=tcl86 tk=tk86;;
    9.1) tcl=tcl tk=tk;;
    *) exit 2;;
esac
out=$3
[ -f "$package" ] && [ -s "$package" ] && [ ! -L "$package" ] || exit 2
[ ! -e "$out" ] && [ ! -L "$out" ] || { echo "Refusing to overwrite $out" >&2; exit 2; }
case "${package##*/}" in bitkeeper-*.pkg) ;; *) exit 2;; esac
case "$out" in -*|*/|'') exit 2;; esac
work=$(mktemp -d "$out.tmp.XXXXXX")
trap 'rm -rf "$work"' 0
trap 'exit 1' HUP INT TERM
mkdir -p "$work/repo/All"
file="$work/repo/All/${package##*/}"
cp "$package" "$file"
test "$(pkg query -F "$file" '%n %o %p')" = 'bitkeeper devel/bitkeeper /usr/local'
pkg query -F "$file" '%dn' > "$work/deps"
for dep in libtommath libtomcrypt pcre2 liblz4 "$tcl" "$tk"; do
    grep -Fxq "$dep" "$work/deps" || { echo "Missing dependency: $dep" >&2; exit 1; }
done
pkg repo "$work/repo"
test -s "$work/repo/meta.conf"
test -s "$work/repo/packagesite.pkg" || test -s "$work/repo/packagesite.txz"
(cd "$work/repo" && sha256 -r All/*.pkg > SHA256SUMS)
mv "$work/repo" "$out"
