#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Inert text fixtures; this does not build, extract or execute a package.
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
check="$root/scripts/check-arch-gui-profile.sh"
work=$(mktemp -d)
trap 'rm -rf "$work"' 0
trap 'exit 1' HUP INT TERM
valid="$work/valid"
cat > "$valid" <<'INFO'
# Generated package metadata
pkgname = bitkeeper
pkgbase = bitkeeper
pkgver = 7.3.3+git20261229.abc123-1
arch = x86_64
depend = glibc
depend = openssl-3
depend = tcl>=8.6
depend = tk>=8.6
depend = diffutils
INFO
sh "$check" "$valid"
reject() {
    if sh "$check" "$1" >/dev/null 2>&1; then
        printf 'Unexpected acceptance: %s\n' "$2" >&2
        exit 1
    fi
    printf 'PASS: rejects %s\n' "$2"
}
for rule in 's/^pkgname = bitkeeper$/pkgname = bitkeeper-cli/' \
    's/^arch = x86_64$/arch = aarch64/' \
    '/^depend = tcl>=8.6$/d' '/^depend = tk>=8.6$/d' \
    's/^depend = tk>=8.6$/optdepend = tk>=8.6/' \
    's/^depend = tk>=8.6$/depend = tk-devel>=8.6/' \
    's/^depend = tk>=8.6$/depend = tk>=8.5/' \
    's/^depend = openssl-3$/depend = openssl/' \
    '/^pkgname = /d' '/^arch = /d'; do
    sed "$rule" "$valid" > "$work/invalid"
    reject "$work/invalid" "$rule"
done
for line in 'pkgname = bitkeeper' 'arch = x86_64' \
    'depend = tcl>=8.6' 'depend = tk>=8.6' 'depend = openssl-3'; do
    cat "$valid" > "$work/invalid"
    printf '%s\n' "$line" >> "$work/invalid"
    reject "$work/invalid" "duplicate $line"
done
: > "$work/empty"
reject "$work/empty" empty
reject "$work/missing" missing
ln -s "$valid" "$work/link"
reject "$work/link" linked
echo 'PASS: native Arch GUI metadata fixtures'
