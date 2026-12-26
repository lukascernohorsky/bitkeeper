#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Publish a fresh local Linux recipe directory without nesting or replacing
# a competing/stale output. GNU coreutils mv is required by these builders.
set -eu
[ "$#" -eq 2 ] || { echo "usage: $0 SOURCE_DIR DEST_DIR" >&2; exit 2; }
source=$1
dest=$2
[ -d "$source" ] && [ ! -L "$source" ] || { echo 'Invalid staged package directory' >&2; exit 2; }
if [ -e "$dest" ] || [ -L "$dest" ]; then
    echo "Output already exists: $dest" >&2; exit 1
fi
# -T treats DEST as the exact output path even if a directory appears.
# -n refuses to replace it, but GNU mv may return zero for a skipped move.
# Both paths are under the same local build directory; check the result.
mv -nT -- "$source" "$dest"
if [ -e "$source" ] || [ -L "$source" ] || [ ! -d "$dest" ] || [ -L "$dest" ]; then
    echo "Package output was not published: $dest" >&2; exit 1
fi
