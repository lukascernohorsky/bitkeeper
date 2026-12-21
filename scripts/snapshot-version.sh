#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Source from the checkout root. Use the same committed inputs as dist.sh.
commit=$(git rev-parse --verify HEAD) || exit 1
rev=$(git rev-parse --short=12 "$commit") || exit 1
epoch=$(git show -s --format=%ct "$commit") || exit 1
base_version=$(git show "$commit:packaging/VERSION") || exit 1
case "$base_version" in ''|*[!0-9.]*) exit 2;; esac
printf '%s\n' "$base_version" | grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+$' || exit 2
case "$(uname -s)" in
    FreeBSD|Darwin) stamp=$(date -u -r "$epoch" +%Y%m%d%H%M%S);;
    *) stamp=$(date -u -d "@$epoch" +%Y%m%d%H%M%S);;
esac
snapshot="$base_version+git$stamp.$rev"
