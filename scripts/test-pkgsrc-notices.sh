#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Named source notice and production installer path check only.
# An inert file stands in for the staged executable; it is never run.
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' 0
trap 'exit 1' HUP INT TERM
sha256_file() {
    if command -v sha256sum >/dev/null 2>&1; then
        value=$(sha256sum "$1") || return 1
        printf '%s\n' "${value%% *}"
    elif command -v sha256 >/dev/null 2>&1; then sha256 -q "$1"
    elif command -v shasum >/dev/null 2>&1; then
        value=$(shasum -a 256 "$1") || return 1
        printf '%s\n' "${value%% *}"
    else return 1; fi
}
tab=$(printf '\t')
n=0
while IFS="$tab" read -r hash path scope; do
    if [ "$n" = 0 ]; then
        test "$hash" = sha256 && test "$path" = path && test "$scope" = scope
    else
        test -f "$root/$path" && test -s "$root/$path"
        test "$(sha256_file "$root/$path")" = "$hash"
        test -n "$scope"
    fi
    n=$((n+1))
done < "$root/packaging/pkgsrc/source-notices.tsv"
test "$n" = 8
mkdir "$work/image" "$work/stage"
printf 'inert package fixture only; not a runnable program\n' > "$work/image/bk"
chmod 0755 "$work/image/bk"
printf 'inert help data\n' > "$work/image/bkhelp.txt"
sh "$root/scripts/install.sh" "$work/image" "$work/stage" \
    /usr/pkg/bin /usr/pkg/libexec/bitkeeper /usr/pkg/share/bitkeeper \
    /usr/pkg/man /usr/pkg/share/doc/bitkeeper yes
doc="$work/stage/usr/pkg/share/doc/bitkeeper"
cmp "$root/LICENSE" "$doc/LICENSE"
cmp "$root/NOTICE" "$doc/NOTICE"
cmp "$root/src/gnu/diffutils/COPYING" "$doc/licenses/diffutils/COPYING"
cmp "$root/src/gnu/patch/COPYING" "$doc/licenses/patch/COPYING"
test "$(readlink "$work/stage/usr/pkg/bin/bk")" = ../libexec/bitkeeper/bk
test "$(cat "$work/stage/usr/pkg/libexec/bitkeeper/.bk-data-path")" = ../../share/bitkeeper
printf '%s\n' 'PASS: seven named source checksums and four exact installed notices (inert CLI staging, not native PLIST)'
