#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' 0
check="$root/check-alpine-gui-profile.sh"
good() {
    printf '%s\n' 'bitkeeper-7.3.3-r0 depends on:' 'tcl>=8.6' 'tk>=8.6' diffutils patch gzip libcrypto3 lz4-libs pcre2 zlib
}
good > "$tmp/good"
sh "$check" "$tmp/good"
reject() {
    if sh "$check" "$1" >/dev/null 2>&1; then
        echo "Unexpected acceptance: $1" >&2
        exit 1
    fi
}
for dep in 'tcl>=8.6' 'tk>=8.6' libcrypto3; do
    grep -Fxv "$dep" "$tmp/good" > "$tmp/missing"
    reject "$tmp/missing"
    cp "$tmp/good" "$tmp/duplicate"
    printf '%s\n' "$dep" >> "$tmp/duplicate"
    reject "$tmp/duplicate"
done
for dep in 'tcl' 'tk' 'tcl>=8.5' 'tk>=8.5' libcrypto4 '!bitkeeper-cli' 'tk>=8.6|tk9' 'tk>=8.6 optional'; do
    cp "$tmp/good" "$tmp/bad"
    printf '%s\n' "$dep" >> "$tmp/bad"
    reject "$tmp/bad"
done
: > "$tmp/empty"
reject "$tmp/empty"
ln -s "$tmp/good" "$tmp/link"
reject "$tmp/link"
reject "$tmp"
reject "$tmp/absent"
echo 'PASS: 18 invalid metadata cases rejected'
