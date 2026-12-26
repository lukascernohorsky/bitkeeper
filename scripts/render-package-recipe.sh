#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Render the committed Arch/RPM recipe in a private staging directory.
# Arguments: TEMPLATE ARCHIVE BASE COMMIT REV EPOCH STAMP OUTPUT.
set -eu
export LC_ALL=C
test "$#" -eq 8 || exit 2
template=$1 archive=$2 base=$3 commit=$4 rev=$5 epoch=$6 stamp=$7 output=$8
test -f "$template" && test -s "$template" && test -f "$archive" && test -s "$archive"
# The caller uses the committed snapshot values; validate them before sed.
case "$base" in ''|*[!0-9.]*) exit 2;; esac
printf '%s\n' "$base" | grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+$'
case "$commit" in ''|*[!0-9a-f]*) exit 2;; esac
test "${#commit}" -eq 40 || test "${#commit}" -eq 64
case "$rev" in ''|*[!0-9a-f]*) exit 2;; esac
test "${#rev}" -ge 12 && test "${#rev}" -le "${#commit}"
case "$commit" in "$rev"*) ;; *) exit 2;; esac
case "$epoch" in ''|*[!0-9]*) exit 2;; esac
case "$stamp" in ''|*[!0-9]*) exit 2;; esac
test "${#stamp}" -eq 14
digest=$(sha256sum < "$archive") || exit 1
digest=${digest%% *}
case "$digest" in ''|*[!0-9a-f]*) echo 'Invalid recipe SHA-256 checksum output' >&2; exit 1;; esac
test "${#digest}" -eq 64 || { echo 'Invalid recipe SHA-256 checksum length' >&2; exit 1; }
for field in BASE_VERSION COMMIT REV EPOCH STAMP SHA256; do
    grep -Fq "@$field@" "$template" || {
        echo "Missing required recipe placeholder: @$field@" >&2
        exit 1
    }
done
sed -e "s/@BASE_VERSION@/$base/g" -e "s/@COMMIT@/$commit/g" -e "s/@REV@/$rev/g" \
    -e "s/@EPOCH@/$epoch/g" -e "s/@STAMP@/$stamp/g" \
    -e "s/@SHA256@/$digest/g" "$template" > "$output"
test -s "$output"
awk '/@[A-Z][A-Z0-9_]*@/ {bad=1} END {exit bad}' "$output" || {
    echo 'Unresolved recipe placeholder' >&2
    exit 1
}
