#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Inert staged-package fixtures; do not execute the placeholder CLI.
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
trap 'exit 1' HUP INT TERM
check="$root/scripts/check-package-runtime-profile.sh"
private="$work/usr/libexec/bitkeeper"
data="$work/usr/share/bitkeeper"
mkdir -p "$private" "$data"
printf '%s\n' 'inert' > "$private/bk"
chmod 755 "$private/bk"
printf '%s\n' 'help' > "$data/bkhelp.txt"
reject() {
    if sh "$check" "$1" "$private" "$data" > /dev/null 2>&1; then
        echo "Unexpected acceptance: $2" >&2
        exit 1
    fi
    printf 'PASS: rejects %s\n' "$2"
}
sh "$check" cli "$private" "$data"
reject gui missing-gui
reject unknown invalid-profile
mkdir "$private/runtime"
reject cli private-runtime
reject gui private-runtime-gui
rmdir "$private/runtime"
ln -s missing "$private/runtime"
reject cli dangling-runtime
rm "$private/runtime"
mkdir "$private/gui"
reject cli private-gui
rmdir "$private/gui"
ln -s missing "$private/gui"
reject cli dangling-private-gui
rm "$private/gui"
mkdir -p "$data/gui/lib" "$data/gui/images"
reject cli gui-data
printf '%s\n' 'citool' > "$data/gui/lib/citool"
printf '%s\n' 'logo' > "$data/gui/images/bklogo.gif"
ln -s ../../share/bitkeeper/gui "$private/gui"
sh "$check" gui "$private" "$data"
mv "$data/gui/images/bklogo.gif" "$work/logo"
reject gui missing-logo
mv "$work/logo" "$data/gui/images/bklogo.gif"
rm "$private/gui"
ln -s "$data/gui" "$private/gui"
reject gui absolute-gui-link
rm "$private/gui"
mkdir "$work/other"
ln -s ../../../other "$private/gui"
reject gui wrong-relative-gui-link
rm "$private/gui"
mv "$data/gui" "$work/gui"
ln -s absent "$data/gui"
reject cli dangling-data-gui
rm "$data/gui"
mv "$private/bk" "$work/bk"
ln -s "$work/bk" "$private/bk"
reject cli symlink-cli
rm "$private/bk"
mv "$work/bk" "$private/bk"
chmod 644 "$private/bk"
reject cli non-executable-cli
chmod 755 "$private/bk"
: > "$data/bkhelp.txt"
reject cli empty-help
printf '%s\n' 'help' > "$data/bkhelp.txt"
sh "$check" cli "$private" "$data"
echo 'PASS: portable package runtime-profile controls'
