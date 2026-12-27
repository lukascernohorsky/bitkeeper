#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Functions for local binary-package artifact metadata. No installation.
bk_debian_fresh_output()
{
    for file in "$1"/*.deb "$1"/*.ddeb "$1"/*.changes "$1"/*.buildinfo; do
        if test -e "$file" || test -L "$file"; then
            echo "Move previous Debian output aside: $file" >&2
            return 1
        fi
    done
}
bk_debian_regular()
{
    test -f "$1" && test -s "$1" && test ! -L "$1"
}
bk_debian_binary_output()
{
    # dpkg filenames omit the epoch, but the control Version retains it.
    directory=$1
    version=$2
    architecture=$3
    checker=$4
    case "$architecture" in ''|*[!a-z0-9-]*) return 1;; esac
    dpkg --validate-version "$version" >/dev/null 2>&1 || return 1
    suffix="${version#*:}_$architecture"
    primary="$directory/bitkeeper_$suffix.deb"
    debug="$directory/bitkeeper-dbgsym_$suffix.deb"
    debug_ddeb="$directory/bitkeeper-dbgsym_$suffix.ddeb"
    debug_artifact=
    bk_debian_regular "$primary" || return 1
    for file in "$directory"/*.deb "$directory"/*.ddeb; do
        # Ubuntu debhelper emits debug symbols as .ddeb; Debian uses .deb.
        # Only the unexpanded optional glob may be absent.
        if [ "$file" = "$directory/*.ddeb" ] && [ ! -e "$file" ] && [ ! -L "$file" ]; then continue; fi
        bk_debian_regular "$file" || return 1
        case "$file" in
            "$primary") package=bitkeeper;;
            "$debug"|"$debug_ddeb")
                [ -z "$debug_artifact" ] || { echo "Duplicate Debian debug binary: $file" >&2; return 1; }
                package=bitkeeper-dbgsym
                debug_artifact=$file
                ;;
            *) echo "Unexpected Debian binary: $file" >&2; return 1;;
        esac
        actual=$(dpkg-deb --field "$file" Package) || return 1
        test "$actual" = "$package" || return 1
        actual=$(dpkg-deb --field "$file" Version) || return 1
        test "$actual" = "$version" || return 1
        actual=$(dpkg-deb --field "$file" Architecture) || return 1
        test "$actual" = "$architecture" || return 1
        dpkg-deb --contents "$file" >/dev/null || return 1
    done
    # The binary build produces one corresponding unsigned .changes and
    # .buildinfo. Verify their actual SHA256 inventories, not just filenames.
    for extension in changes buildinfo; do
        expected="$directory/bitkeeper_$suffix.$extension"
        bk_debian_regular "$expected" || return 1
        for file in "$directory"/*."$extension"; do
            test "$file" = "$expected" || return 1
        done
    done
    set -- "${primary##*/}"
    if [ -n "$debug_artifact" ]; then set -- "$@" "${debug_artifact##*/}"; fi
    perl "$checker" "$directory" "$version" "$architecture" \
        "bitkeeper_$suffix.changes" "bitkeeper_$suffix.buildinfo" "$@" || return 1
    printf '%s\n' "$primary"
}
