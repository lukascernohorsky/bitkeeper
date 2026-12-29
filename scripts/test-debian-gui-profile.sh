#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Real inert .deb metadata fixtures, no package installation or execution.
set -eu
export LC_ALL=C
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' 0
trap 'exit 1' HUP INT TERM
mkdir -p "$work/tree/DEBIAN"
count=0
build() {
    printf 'Package: %s\nVersion: %s\nArchitecture: %s\nMaintainer: Test <test@example.invalid>\nDescription: inert GUI profile fixture\n' "$1" "$2" "$3" > "$work/tree/DEBIAN/control"
    [ -z "$4" ] || printf 'Depends: %s\n' "$4" >> "$work/tree/DEBIAN/control"
    dpkg-deb --build --root-owner-group "$work/tree" "$work/profile.deb" >/dev/null
}
pass() {
    sh "$root/scripts/check-debian-gui-profile.sh" "$work/profile.deb" amd64 >/dev/null
    count=$((count+1))
}
reject() {
    if sh "$root/scripts/check-debian-gui-profile.sh" "$work/profile.deb" amd64 > "$work/log" 2>&1; then
        echo "Unexpected acceptance of inert GUI profile" >&2
        exit 1
    fi
    count=$((count+1))
}
for deps in 'tcl, tk' 'tk (>= 8.6), libc6, tcl (>= 8.6)' 'tcl:any, tk:any'; do
    build bitkeeper 7.3.3 amd64 "$deps"; pass
done
for deps in '' 'tcl' 'tk' 'tcl, tk9.0' 'tcl, libtk8.6' 'tclx, tk' \
    'tcl | other, tk' 'tcl, tk | other' 'tcl, other | tk'; do
    build bitkeeper 7.3.3 amd64 "$deps"; reject
done
build bitkeeper 7.3.3+nogui amd64 'tcl, tk'; reject
build other 7.3.3 amd64 'tcl, tk'; reject
build bitkeeper 7.3.3 arm64 'tcl, tk'; reject
mv "$work/profile.deb" "$work/real.deb"
ln -s "$work/real.deb" "$work/profile.deb"; reject
rm "$work/profile.deb"; reject
printf 'PASS: %s real inert GUI-package profile cases\n' "$count"
