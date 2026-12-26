#!/bin/sh
# Read-only metadata inspection of an extracted BitKeeper package.
set -eu
[ "$#" -eq 2 ] || { echo "usage: $0 STAGE usr|usr/local" >&2; exit 2; }
stage=$(CDPATH= cd -- "$1" && pwd -P)
[ "$stage" != / ] || exit 2
prefix=$2
case "$prefix" in
    usr) private=lib/bitkeeper;;
    usr/local) private=libexec/bitkeeper;;
    *) exit 2;;
esac
public="$stage/$prefix/bin/bk"
exe="$stage/$prefix/$private/bk"
notice="$stage/$prefix/share/doc/bitkeeper"
# Require a complete minimum installation rather than passing empty trees.
test -f "$exe" && test ! -L "$exe" && test -x "$exe" || exit 1
test -L "$public"
test "$(readlink "$public")" = "../$private/bk"
for name in LICENSE NOTICE; do
    if [ -f "$notice/$name" ] && [ ! -L "$notice/$name" ] && [ -s "$notice/$name" ]; then
        :
    elif [ -f "$notice/$name.gz" ] && [ ! -L "$notice/$name.gz" ] && [ -s "$notice/$name.gz" ]; then
        gzip -t "$notice/$name.gz"
    else
        exit 1
    fi
done
test -s "$stage/$prefix/share/bitkeeper/bkhelp.txt"
work=$(mktemp -d)
trap 'rm -rf "$work"' 0
trap 'exit 1' HUP INT TERM
find "$stage" \( -type f -o -type d \) \( -perm -020 -o -perm -002 \) -print > "$work/writable"
find "$stage" -type f \( -perm -4000 -o -perm -2000 \) -print > "$work/privileged"
find "$stage" ! \( -type f -o -type d -o -type l \) -print > "$work/special"
for check in writable privileged special; do
    if [ -s "$work/$check" ]; then
        printf 'FAIL: unexpected %s entries\n' "$check" >&2
        exit 1
    fi
done
# Count actual traversed metadata and do not follow compatibility links.
find "$stage" -type f -print > "$work/files"
find "$stage" -type d -print > "$work/directories"
find "$stage" -type l -print > "$work/links"
printf 'PASS: staged permissions and minimum layout (%s files, %s directories, %s links)\n' \
    "$(wc -l < "$work/files" | tr -d '[:space:]')" \
    "$(wc -l < "$work/directories" | tr -d '[:space:]')" \
    "$(wc -l < "$work/links" | tr -d '[:space:]')"
