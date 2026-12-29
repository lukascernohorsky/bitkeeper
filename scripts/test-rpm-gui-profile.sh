#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Inert metadata fixtures; no package payload or RPM executable is run.
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
check="$root/scripts/check-rpm-gui-profile.sh"
work=$(mktemp -d)
trap 'rm -rf "$work"' 0
trap 'exit 1' HUP INT TERM
valid="$work/valid"
printf '%s\n' 'tcl >= 8.6' 'tk >= 8.6' 'libcrypto.so.3()(64bit)' 'diffutils' > "$valid"
for release in 1 1.fc44 1.el10 1.1; do
    sh "$check" "$release" "$valid"
done
reject() {
    if sh "$check" "$1" "$2" >/dev/null 2>&1; then
        printf 'Unexpected acceptance: %s\n' "$3" >&2
        exit 1
    fi
    printf 'PASS: rejects %s\n' "$3"
}
for release in 1.nogui 1.nogui.fc44 2 ''; do
    reject "$release" "$valid" "release-$release"
done
for bad in 'libtk >= 8.6' 'tk-devel >= 8.6' 'tk >= 8.5' 'tk' '(tk or wish)' 'tk >= 8.6-extra'; do
    printf '%s\n' 'tcl >= 8.6' "$bad" > "$work/invalid"
    reject 1 "$work/invalid" "$bad"
done
printf '%s\n' 'tk >= 8.6' > "$work/invalid"
reject 1 "$work/invalid" missing-tcl
: > "$work/empty"
reject 1 "$work/empty" empty
reject 1 "$work/missing" missing
ln -s "$valid" "$work/link"
reject 1 "$work/link" linked
echo 'PASS: native GUI RPM metadata fixtures'
