#!/bin/sh
# Release archives from the committed Git tree, not dirty build output.
set -eu
umask 022
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
cd "$root"
mode=$1
case "$mode" in core|full) ;; *) exit 2;; esac
commit=$(git rev-parse HEAD)
revision=$(git rev-parse --short=12 "$commit")
name="bitkeeper-$revision"
mkdir -p build/dist
tmp=$(mktemp -d "$root/build/dist/.dist.XXXXXX")
lock=
trap 'if [ -n "$lock" ]; then rmdir "$lock"; fi; rm -rf "$tmp"' 0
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
    # Copy from exactly the selected cache, verify the private copies
    # rather than a different cache or bytes observed before copying.
    cache=${BK_VENDOR_ARCHIVES:-$root/vendor/archives}
    case "$cache" in /*) ;; *) echo "vendor paths must be absolute" >&2; exit 2;; esac
    mkdir -p "$tmp/archives"
    set -- "$@" --prefix="$name/vendor/archives/"
    while IFS='|' read -r component version archive digest url; do
        case "$component" in ''|\#*) continue;; esac
        case "$archive" in ''|*[!A-Za-z0-9._-]*|*..*) echo "Invalid archive basename" >&2; exit 1;; esac
        cp "$cache/$archive" "$tmp/archives/"
        chmod 0644 "$tmp/archives/$archive"
        set -- "$@" --add-file="$tmp/archives/$archive"
    done < "$tmp/committed.lock"
    BK_VENDOR_ARCHIVES="$tmp/archives" sh scripts/vendor.sh check >&2
fi
git -c tar.umask=0022 archive "$@" --prefix="$name/" "$commit" > "$tmp/core.tar"
gzip -n -c "$tmp/core.tar" > "$tmp/$name-$mode.tar.gz"
archive="$tmp/$name-$mode.tar.gz"
out="build/dist/$name-$mode.tar.gz"
epoch=$(git show -s --format=%ct "$commit")
sh scripts/verify-source-archive.sh "$archive" "$commit" "$revision" "$epoch"
# Cooperating publishers share a short-lived lock for the exact output.
# Never move into a directory named like an archive or replace an
# existing incompatible artifact. Reusing an identical snapshot is OK.
if ! mkdir "$out.lock"; then
    echo "Snapshot publication is busy: $out" >&2
    exit 1
fi
lock="$out.lock"
if [ -e "$out" ] || [ -L "$out" ]; then
    if ! [ -f "$out" ] || [ -L "$out" ] || ! cmp -s "$archive" "$out"; then
        echo "Existing snapshot differs or is not a regular file: $out" >&2
        exit 1
    fi
else
    # Both files are under build/dist, on the same filesystem.
    ln "$archive" "$out"
    [ -f "$out" ] && [ ! -L "$out" ] && cmp -s "$archive" "$out"
fi
printf '%s\n' "$out"
