#!/bin/sh
# Configure an independent native build using a committed Git snapshot.
# Never write into the original checkout or share mutable build products.
set -eu
[ "$#" -ge 2 ] || { echo "usage: $0 SOURCE BUILD-DIRECTORY [configure options]" >&2; exit 2; }
source=$1
dest=$2
shift 2
die() { echo "prepare-build: $*" >&2; exit 1; }
top=$(git -C "$source" rev-parse --show-toplevel 2>/dev/null) ||
    die "separate build directories require a Git checkout; for a release archive extract a new copy"
[ "$top" = "$source" ] || die "source must be the root of a Git checkout"
case "$dest" in /*) ;; *) die "absolute build directory required";; esac
case "$dest" in *[!A-Za-z0-9_./+-]*) die "unsupported build directory: $dest";; esac
[ ! -L "$dest" ] || die "build directory must not be a symlink"
mkdir -p "$dest"
dest=$(CDPATH= cd -- "$dest" && pwd -P)
[ "$dest" != "$source" ] || die "build directory must differ from source"
case "$source/" in "$dest/"*) die "build directory must not contain the source checkout";; esac
[ -z "$(ls -A "$dest")" ] || die "build directory must be empty"
# Pin the exact commit throughout this operation.
revision=$(git -C "$source" rev-parse HEAD)
epoch=$(git -C "$source" show -s --format=%ct "$revision")
archive=$(mktemp "$dest/.snapshot.XXXXXX")
trap 'rm -f "$archive"' 0
trap 'exit 1' HUP INT TERM
git -C "$source" archive --format=tar "$revision" > "$archive"
tar -xf "$archive" -C "$dest"
rm -f "$archive"
printf '%s\n' "$revision" > "$dest/.bk-source-revision"
printf '%s\n' "$epoch" > "$dest/.bk-source-epoch"
# Import only archives listed by the snapshot, never generated libraries.
# Copy instead of symlinking so later fetch-deps cannot mutate the source.
if [ -d "$source/vendor/archives" ]; then
    while IFS='|' read -r name version file digest url; do
        case "$name" in ''|\#*) continue;; esac
        case "$file" in ''|*[!A-Za-z0-9._-]*|*..*) die "invalid archive basename";; esac
        if [ -f "$source/vendor/archives/$file" ]; then
            mkdir -p "$dest/vendor/archives"
            cp "$source/vendor/archives/$file" "$dest/vendor/archives/"
        fi
    done < "$dest/vendor/sources.lock"
fi
# Prevent discovery of a parent Git repository, including builds placed
# under SOURCE/build. Version metadata is supplied by the snapshot.
export GIT_CEILING_DIRECTORIES="$(dirname -- "$dest")"
cd "$dest"
./configure "$@"
printf '\nBuild directory: %s\nSource revision: %s\nRun GNU make in this directory.\n' "$dest" "$revision"
