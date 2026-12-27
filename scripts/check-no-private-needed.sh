#!/bin/sh
# A private/bundled dependency check must not treat a failed reader as
# an empty list of dynamic imports.
set -eu
[ "$#" -eq 2 ] || { echo "usage: $0 READELF EXECUTABLE" >&2; exit 2; }
work=$(mktemp -d)
trap 'rm -rf "$work"' 0
"$1" -d "$2" > "$work/dynamic"
if grep -E 'NEEDED.*(libtommath|libtomcrypt|libpcre2|liblz4|libz\.so)' "$work/dynamic"; then
    exit 1
else
    code=$?
    [ "$code" -eq 1 ] || exit "$code"
fi
