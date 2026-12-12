#!/bin/sh
# Release archives from the committed Git tree, not dirty build output.
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
cd "$root"
mode=$1
case "$mode" in core|full) ;; *) exit 2;; esac
revision=$(git rev-parse --short=12 HEAD)
name="bitkeeper-$revision"
mkdir -p build/dist
tmp=$(mktemp -d "$root/build/dist/.dist.XXXXXX")
trap 'rm -rf "$tmp"' 0
trap 'exit 1' HUP INT TERM
commit=$(git rev-parse HEAD)
git archive --format=tar --prefix="$name/" "$commit" > "$tmp/core.tar"
mkdir -p "$tmp/tree/$name"
printf '%s\n' "$commit" > "$tmp/tree/$name/.bk-source-revision"
git show -s --format=%ct "$commit" > "$tmp/tree/$name/.bk-source-epoch"
tar -rf "$tmp/core.tar" -C "$tmp/tree" "$name/.bk-source-revision" "$name/.bk-source-epoch"
if [ "$mode" = full ]; then
    # The full source release contains the original, verified upstream archives.
    # No compiled objects or prebuilt libraries are included.
    git show "$commit:vendor/sources.lock" > "$tmp/committed.lock"
    cmp -s "$tmp/committed.lock" vendor/sources.lock || { echo "Commit the manifest before creating a full release." >&2; exit 1; }
    sh scripts/vendor.sh check
    mkdir -p "$tmp/tree/$name/vendor/archives"
    while IFS='|' read -r component version archive digest url; do
        case "$component" in ''|\#*) continue;; esac
        cp "vendor/archives/$archive" "$tmp/tree/$name/vendor/archives/"
    done < vendor/sources.lock
    tar -rf "$tmp/core.tar" -C "$tmp/tree" "$name/vendor/archives"
fi
gzip -n -c "$tmp/core.tar" > "$tmp/$name-$mode.tar.gz"
mv "$tmp/$name-$mode.tar.gz" "build/dist/$name-$mode.tar.gz"
printf '%s\n' "build/dist/$name-$mode.tar.gz"
