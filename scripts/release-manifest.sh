#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Emit to stdout only after validating every explicitly selected artifact.
set -eu
export LC_ALL=C TZ=UTC
[ "$#" -gt 0 ] || { echo "usage: sh scripts/release-manifest.sh FILE ..." >&2; exit 2; }
. ./scripts/snapshot-version.sh
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' 0
trap 'exit 1' HUP INT TERM
for file do
    name=${file##*/}
    case "$name" in ''|.*|*[!A-Za-z0-9.+_~-]*) exit 2;; esac
    case "$name" in
        bitkeeper*.tar.gz|bitkeeper-*.tgz|bitkeeper*.tar.xz|bitkeeper*.tar.zst|bitkeeper*.pkg|bitkeeper*.rpm|bitkeeper*.deb|bitkeeper*.ddeb|bitkeeper*.changes|bitkeeper*.buildinfo|bitkeeper*.dsc|bitkeeper*.apk|bitkeeper*.gpkg.tar|BitKeeper-Setup-*.exe|BitKeeper-Portable-*.zip) ;;
        *) echo "Unsupported release artifact" >&2; exit 2;;
    esac
    [ -f "$file" ] && [ -s "$file" ] && [ ! -L "$file" ] || exit 2
    if command -v sha256sum >/dev/null 2>&1; then
        hash=$(sha256sum < "$file")
        hash=${hash%% *}
    elif command -v sha256 >/dev/null 2>&1; then
        hash=$(sha256 -q < "$file")
    elif command -v shasum >/dev/null 2>&1; then
        hash=$(shasum -a 256 < "$file")
        hash=${hash%% *}
    else
        echo 'No SHA-256 checksum command available (sha256sum, sha256, shasum)' >&2
        exit 2
    fi
    case "$hash" in ''|*[!0-9a-f]*) echo 'Invalid SHA-256 checksum output' >&2; exit 2;; esac
    test "${#hash}" -eq 64 || { echo 'Invalid SHA-256 checksum length' >&2; exit 2; }
    # Keep wc's status separate from normalization (a pipeline can mask it).
    raw_size=$(wc -c < "$file") || exit "$?"
    size=$(printf '%s\n' "$raw_size" | awk '
        NR!=1 || NF!=1 || $1 !~ /^[1-9][0-9]*$/ {bad=1}
        NR==1 {value=$1}
        END {if(NR!=1 || bad) exit 1; print value}
    ') || { echo 'Invalid artifact byte count' >&2; exit 2; }
    printf '%s\t%s\t%s\n' "$name" "$size" "$hash" >> "$tmp/rows"
done
sort "$tmp/rows" > "$tmp/sorted"
awk -F '\t' 'seen[$1]++ {exit 1}' "$tmp/sorted" || { echo 'Duplicate artifact basename' >&2; exit 2; }
printf 'BK-RELEASE\t1\nrevision\t%s\nepoch\t%s\nversion\t%s\n' "$commit" "$epoch" "$snapshot"
printf 'file\tbytes\tsha256\n'
cat "$tmp/sorted"
