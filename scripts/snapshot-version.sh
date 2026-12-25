#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Source from the checkout root. Use the same committed inputs as dist.sh.
commit=$(git rev-parse --verify HEAD) || exit 1
rev=$(git rev-parse --short=12 "$commit") || exit 1
epoch=$(git show -s --format=%ct "$commit") || exit 1
base_version=$(git show "$commit:packaging/VERSION") || exit 1
case "$base_version" in ''|*[!0-9.]*) exit 2;; esac
printf '%s\n' "$base_version" | grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+$' || exit 2
# Use Git itself to format the committed timestamp, not OS-specific date(1).
stamp=$(TZ=UTC0 LC_ALL=C git show -s --format=%cd --date=format-local:%Y%m%d%H%M%S "$commit") || exit 1
printf '%s\n' "$stamp" | grep -Eq '^[0-9]{14}$' || exit 1
snapshot="$base_version+git$stamp.$rev"
