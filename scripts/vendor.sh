#!/bin/sh
# Explicit acquisition and verification of pinned upstream archives.
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
mode=${1:-check}
case "$mode" in fetch|check|extract) ;; *) echo "usage: $0 fetch|check|extract [component ...]" >&2; exit 2;; esac
shift
cache=${BK_VENDOR_ARCHIVES:-$root/vendor/archives}
sources=${BK_VENDOR_SOURCES:-$root/vendor/sources}
for dir in "$cache" "$sources"; do
    case "$dir" in /*) ;; *) echo "vendor paths must be absolute" >&2; exit 2;; esac
done
die() { echo "vendor: $*" >&2; exit 1; }
hash_file() {
    if command -v sha256sum >/dev/null 2>&1; then
        hash=$(sha256sum < "$1") || return 1
        hash=${hash%% *}
    elif command -v sha256 >/dev/null 2>&1; then
        hash=$(sha256 -q < "$1") || return 1
    elif command -v shasum >/dev/null 2>&1; then
        hash=$(shasum -a 256 < "$1") || return 1
        hash=${hash%% *}
    else
        die "a SHA-256 utility is required"
    fi
    case "$hash" in ''|*[!0-9a-f]*) return 1;; esac
    [ "${#hash}" -eq 64 ] || return 1
    printf '%s\n' "$hash"
}
verify() {
    [ -f "$1" ] && actual=$(hash_file "$1") && [ "$actual" = "$2" ]
}
# Reject misspelled component names before doing any work.
for wanted do
    awk -F '|' -v n="$wanted" '$1 == n { found=1 } END { exit !found }' "$root/vendor/sources.lock" ||
        die "unknown component: $wanted"
done
tmp=
trap 'if [ -n "$tmp" ]; then rm -rf "$tmp"; fi' 0
trap 'exit 1' HUP INT TERM
while IFS='|' read -r name version archive digest url; do
    case "$name" in ''|\#*) continue;; esac
    selected=no
    [ "$#" -ne 0 ] || selected=yes
    for wanted do [ "$wanted" != "$name" ] || selected=yes; done
    [ "$selected" = yes ] || continue
    case "$name:$archive" in *[!A-Za-z0-9._:-]*|*..*) die "invalid manifest path";; esac
    case "$digest" in *[!0-9a-f]*) die "invalid digest for $name";; esac
    [ "${#digest}" -eq 64 ] || die "invalid digest length for $name"
    case "$url" in https://*) ;; *) die "non-HTTPS URL for $name";; esac
    file="$cache/$archive"
    if [ "$mode" = fetch ] && [ ! -f "$file" ]; then
        mkdir -p "$cache"
        tmp=$(mktemp -d "$cache/.fetch.XXXXXX")
        if command -v curl >/dev/null 2>&1; then
            curl --fail --location --retry 3 --retry-delay 2 --connect-timeout 20 --max-time 180 --retry-max-time 240 --proto '=https' --proto-redir '=https' --output "$tmp/archive" "$url"
        elif command -v fetch >/dev/null 2>&1; then
            fetch -o "$tmp/archive" "$url"
        else
            die "curl or FreeBSD fetch is required for downloading"
        fi
        verify "$tmp/archive" "$digest" || die "SHA-256 mismatch: $archive"
        mv "$tmp/archive" "$file"
        rm -rf "$tmp"
        tmp=
    fi
    verify "$file" "$digest" || die "missing or corrupt $archive (remove corrupt archive and run fetch-deps)"
    if [ "$mode" = extract ]; then
        mkdir -p "$sources"
        dest="$sources/$name-$version"
        if [ ! -d "$dest" ]; then
            tmp=$(mktemp -d "$sources/.extract.XXXXXX")
            tar -xf "$file" --strip-components=1 -C "$tmp"
            mv "$tmp" "$dest"
            tmp=
        fi
    fi
    printf '%s %s: verified\n' "$name" "$version"
done < "$root/vendor/sources.lock"
