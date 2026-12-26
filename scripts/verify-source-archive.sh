#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Verify recorded snapshot identity on the actual local archive being
# packaged. No extraction to disk beyond the two private metadata files.
set -eu
export LC_ALL=C
[ "$#" -eq 4 ] || {
    echo "usage: $0 ARCHIVE COMMIT SHORT_REV EPOCH" >&2; exit 2
}
archive=$1; commit=$2; rev=$3; epoch=$4
case "$commit" in ''|*[!0-9a-f]*) exit 2;; esac
case "${#commit}" in 40|64) ;; *) exit 2;; esac
case "$rev" in ''|*[!0-9a-f]*) exit 2;; esac
[ "${#rev}" -ge 12 ] || exit 2
case "$commit" in "$rev"*) ;; *) exit 2;; esac
case "$epoch" in ''|*[!0-9]*) exit 2;; esac
[ -f "$archive" ] && [ -s "$archive" ] && [ ! -L "$archive" ] || exit 2
case "$archive" in /*) ;; *) archive="$PWD/$archive";; esac
work=$(mktemp -d)
trap 'rm -rf "$work"' 0
trap 'exit 1' HUP INT TERM
# Check producer statuses separate from their output (a command
# substitution embedded inside test would hide a failed tar command).
gzip -t "$archive"
tar -tzf "$archive" > "$work/entries"
for field in revision epoch; do
    member="bitkeeper-$rev/.bk-source-$field"
    count=$(awk -v member="$member" '$0==member{n++} END{print n+0}' "$work/entries")
    [ "$count" -eq 1 ] || { echo "Expected exactly one $member" >&2; exit 1; }
    case "$field" in revision) value=$commit;; epoch) value=$epoch;; esac
    printf '%s\n' "$value" > "$work/expected"
    tar -xOzf "$archive" "$member" > "$work/actual"
    cmp -s "$work/expected" "$work/actual" || { echo "Snapshot metadata differs: $member" >&2; exit 1; }
done
