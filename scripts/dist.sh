#!/bin/sh
# Release archives from the committed Git tree, not dirty build output.
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
cd "$root"
mode=$1
case "$mode" in core|full) ;; *) exit 2;; esac
commit=$(git rev-parse HEAD)
revision=$(git rev-parse --short=12 "$commit")
name="bitkeeper-$revision"
mkdir -p build/dist
tmp=$(mktemp -d "$root/build/dist/.dist.XXXXXX")
trap 'rm -rf "$tmp"' 0
trap 'exit 1' HUP INT TERM
printf '%s\n' "$commit" > "$tmp/.bk-source-revision"
git show -s --format=%ct "$commit" > "$tmp/.bk-source-epoch"
chmod 0644 "$tmp/.bk-source-revision" "$tmp/.bk-source-epoch"
# git archive uses commit mtime and fixed uid/gid for extra files too.
# --prefix applies to each following --add-file, and the final prefix
# applies to tracked files. This avoids nondeterministic tar append headers.
set -- --format=tar --prefix="$name/" \
    --add-file="$tmp/.bk-source-revision" --add-file="$tmp/.bk-source-epoch"
if [ "$mode" = full ]; then
    git show "$commit:vendor/sources.lock" > "$tmp/committed.lock"
    cmp -s "$tmp/committed.lock" vendor/sources.lock || { echo "Commit the manifest before creating a full release." >&2; exit 1; }
    sh scripts/vendor.sh check
    mkdir -p "$tmp/archives"
    set -- "$@" --prefix="$name/vendor/archives/"
    while IFS='|' read -r component version archive digest url; do
        case "$component" in ''|\#*) continue;; esac
        case "$archive" in ''|*[!A-Za-z0-9._-]*|*..*) echo "Invalid archive basename" >&2; exit 1;; esac
        cp "vendor/archives/$archive" "$tmp/archives/"
        chmod 0644 "$tmp/archives/$archive"
        set -- "$@" --add-file="$tmp/archives/$archive"
    done < "$tmp/committed.lock"
fi
git -c tar.umask=0022 archive "$@" --prefix="$name/" "$commit" > "$tmp/core.tar"
gzip -n -c "$tmp/core.tar" > "$tmp/$name-$mode.tar.gz"
mv "$tmp/$name-$mode.tar.gz" "build/dist/$name-$mode.tar.gz"
printf '%s\n' "build/dist/$name-$mode.tar.gz"
