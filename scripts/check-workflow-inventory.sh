#!/bin/sh
# Bind the reviewed matrix to the exact workflow and TSV bytes. Offline only.
set -eu
export LC_ALL=C
[ "$#" -eq 2 ] || { echo "usage: $0 SOURCE_ROOT REVIEWED.tsv" >&2; exit 2; }
root=$(CDPATH= cd -- "$1" && pwd)
reviewed=$2
test -d "$root/.github/workflows" && test -s "$reviewed" || exit 2
work=$(mktemp -d)
trap 'rm -rf "$work"' 0
trap 'exit 1' HUP INT TERM
hashfile() {
    if command -v sha256sum >/dev/null 2>&1; then
        hash=$(sha256sum < "$1") || return 1
        hash=${hash%% *}
    else
        hash=$(sha256 -q < "$1") || return 1
    fi
    case "$hash" in *[!0-9a-f]*|'') return 1;; esac
    test "${#hash}" -eq 64 || return 1
    printf '%s\t%s\n' "${1#"$root/"}" "$hash"
}
count=0
for file in "$root"/.github/workflows/*.yml "$root"/.github/workflows/*.yaml; do
    if ! test -e "$file" && ! test -L "$file"; then continue; fi
    test -f "$file" && test ! -L "$file" || exit 1
    case "${file##*/}" in *[!A-Za-z0-9_.-]*) exit 1;; esac
    hashfile "$file" >> "$work/actual"
    count=$((count + 1))
done
test "$count" -gt 0 || exit 1
matrix="$root/packaging/qualification/workflow-matrix.tsv"
test -f "$matrix" && test -s "$matrix" && test ! -L "$matrix" || exit 1
hashfile "$matrix" >> "$work/actual"
sort "$work/actual" > "$work/sorted"
if ! cmp -s "$reviewed" "$work/sorted"; then
    echo 'Workflow definition or matrix changed: review the actual job variants before updating the snapshot.' >&2
    diff -u "$reviewed" "$work/sorted" >&2 || :
    exit 1
fi
printf 'PASS: %s reviewed workflow definitions and matrix match exact SHA256 inventory\n' "$count"
