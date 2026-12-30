#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Functions for local binary-package artifact metadata. No installation.
bk_debian_fresh_output()
{
    test -d "$1" && test ! -L "$1" || {
        echo "Invalid Debian output directory: $1" >&2
        return 1
    }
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

# Publish a verified binary output set to the existing public directory.
# Linux package builders already require GNU coreutils; ln -T treats the
# destination as an exact path and creates a link only when it is absent.
# The hidden sibling stage is on the same filesystem as the final names.
# A mkdir lock serializes cooperating builders; ordinary failures rollback
# only links to this invocation's private staged inodes. This is not a
# crash-atomic multi-file rename: SIGKILL/power failure can require review.
bk_debian_publish_binary_output()
(
    test "$#" -eq 5 || exit 2
    source_dir=$1
    dest_dir=$2
    wanted_version=$3
    wanted_arch=$4
    metadata_checker=$5
    test -d "$source_dir" && test ! -L "$source_dir" || exit 1
    bk_debian_fresh_output "$dest_dir" || exit 1
    if test "$source_dir" -ef "$dest_dir"; then exit 1; fi
    primary=$(bk_debian_binary_output "$source_dir" "$wanted_version" "$wanted_arch" "$metadata_checker") || exit 1

    lock="$dest_dir/.debian-publish.lock"
    mkdir -- "$lock" || {
        echo "Debian publication already active or requires review: $lock" >&2
        exit 1
    }
    staged=
    committed=no
    cleanup()
    {
        result=$?
        trap - 0 HUP INT TERM
        if test "$committed" = no && test -n "$staged"; then
            # A competing different file is not ours to remove; only a
            # matching regular, non-symlink hardlink can belong to us.
            for f in "$staged"/*; do
                test -f "$f" && test ! -L "$f" || continue
                target="$dest_dir/${f##*/}"
                if test -f "$target" && test ! -L "$target" && test "$target" -ef "$f"; then
                    rm -f -- "$target" || result=1
                fi
            done
        fi
        if test -n "$staged"; then rm -rf -- "$staged" || result=1; fi
        rmdir -- "$lock" || result=1
        exit "$result"
    }
    trap cleanup 0
    trap 'exit 1' HUP INT TERM
    # Another invocation may have completed before we obtained the lock.
    bk_debian_fresh_output "$dest_dir" || exit 1
    staged=$(mktemp -d "$dest_dir/.debian-stage.XXXXXX") || exit 1
    for f in "$source_dir"/*.deb "$source_dir"/*.ddeb "$source_dir"/*.changes "$source_dir"/*.buildinfo; do
        if test "$f" = "$source_dir/*.ddeb" && test ! -e "$f" && test ! -L "$f"; then continue; fi
        bk_debian_regular "$f" || exit 1
        cp -- "$f" "$staged/" || exit 1
    done
    copied=$(bk_debian_binary_output "$staged" "$wanted_version" "$wanted_arch" "$metadata_checker") || exit 1
    test "${copied##*/}" = "${primary##*/}" || exit 1
    bk_debian_fresh_output "$dest_dir" || exit 1
    for f in "$staged"/*; do
        bk_debian_regular "$f" || exit 1
        ln -T -- "$f" "$dest_dir/${f##*/}" || exit 1
    done
    # Check the final names and the actual metadata against the published
    # bytes; unexpected output is a failure, never an apparent success.
    final=$(bk_debian_binary_output "$dest_dir" "$wanted_version" "$wanted_arch" "$metadata_checker") || exit 1
    test "${final##*/}" = "${primary##*/}" || exit 1
    committed=yes
    printf '%s\n' "$final"
)
