#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Compare the explicitly selected local catalogue with its package file.
set -eu
[ "$#" -eq 2 ] || { echo "usage: $0 LOCAL_CONFIG_DIR PACKAGE.pkg" >&2; exit 2; }
config=$1
package=$2
expected=$(pkg query -F "$package" '%v') || {
    echo 'Unable to query local package version' >&2; exit 1;
}
actual=$(pkg -R "$config" rquery -r bk_local '%v' bitkeeper) || {
    echo 'Unable to query selected catalogue version' >&2; exit 1;
}
for version in "$expected" "$actual"; do
    case "$version" in ''|*[!A-Za-z0-9.,+_~-]*) echo 'Invalid or ambiguous package version' >&2; exit 1;; esac
done
test "$expected" = "$actual" || { echo 'Catalogue package version differs' >&2; exit 1; }
