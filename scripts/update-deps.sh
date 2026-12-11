#!/bin/sh
# Update a single manifest row with explicitly reviewed upstream metadata.
set -eu
[ "$#" -eq 5 ] || { echo "usage: $0 NAME VERSION ARCHIVE SHA256 HTTPS_URL" >&2; exit 2; }
name=$1 version=$2 archive=$3 digest=$4 url=$5
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
lock="$root/vendor/sources.lock"
case "$name" in libtommath|libtomcrypt|pcre2|lz4|zlib|tcl|tk) ;; *) exit 2;; esac
case "$version" in ''|*[!0-9.]*) exit 2;; esac
case "$archive" in ''|*[!A-Za-z0-9._-]*|*..*) exit 2;; esac
case "$digest" in *[!0-9a-f]*) exit 2;; esac
[ "${#digest}" -eq 64 ] || exit 2
case "$url" in https://*) ;; *) exit 2;; esac
case "$url" in *'|'*|*[[:space:]]*) exit 2;; esac
tmp=$(mktemp "$root/vendor/.lock.XXXXXX")
trap 'rm -f "$tmp"' 0
trap 'exit 1' HUP INT TERM
awk -F '|' -v n="$name" -v row="$name|$version|$archive|$digest|$url" '
$1==n {print row; count++; next}
{print}
END {if(count!=1) exit 1}
' "$lock" > "$tmp"
mv "$tmp" "$lock"
echo "Review git diff, fetch and verify the new archive, then rebuild and test."
