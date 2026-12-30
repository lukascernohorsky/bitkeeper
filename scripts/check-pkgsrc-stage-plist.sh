#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Compare a trusted staged PREFIX with an independently produced expanded PLIST.
# Read-only structural evidence: no installation, execution, or PLIST generation.
set -eu
export LC_ALL=C
[ "$#" -eq 2 ] || { echo "usage: $0 STAGED-PREFIX EXPANDED-PLIST" >&2; exit 2; }
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
sh "$root/scripts/check-freebsd-test-release.sh" --if-freebsd >&2
fail() { printf '%s\n' "pkgsrc staged PLIST: $*" >&2; exit 1; }
case "$1" in /*) ;; *) fail 'use an absolute staged PREFIX';; esac
[ -d "$1" ] && [ ! -L "$1" ] || fail 'invalid staged PREFIX'
[ -f "$2" ] && [ ! -L "$2" ] || fail 'invalid expanded PLIST'
work=$(mktemp -d)
trap 'rm -rf "$work"' 0
trap 'exit 1' HUP INT TERM
# Accept the deliberately limited, expanded CLI PLIST grammar. Unknown
# directives (including scripts/absolute paths/variables) need manual review.
# Preserve paths exactly; never enter a directory named by the PLIST.
: > "$work/expected.files"
: > "$work/expected.dirs"
if ! awk -v file="$work/expected.files" -v dir="$work/expected.dirs" '
    function valid(p) {return p ~ /^[A-Za-z0-9_+.%~/-]+$/ && p !~ /^\// &&
        p !~ /(^|\/)\.?\.?(\/|$)/ && p !~ /\/$/}
    function parents(p) {while (sub(/\/[^/]+$/, "", p)) dirs[p]=1}
    /^@comment([[:space:]]|$)/ || /^$/ {next}
    /^@pkgdir / {p=substr($0,9); if (!valid(p)||declared_dirs[p]++) bad=1;
        dirs[p]=1; parents(p); next}
    {p=$0; if (!valid(p)||files[p]++) bad=1; parents(p); n++}
    END {for(p in files) {if (p in dirs) bad=1; print p > file}
        for(p in dirs) print p > dir; if(bad||!n)exit 1}
' "$2"; then fail 'invalid, duplicate, or unsupported PLIST entry'; fi
# Use find with argument boundaries (not newline-delimited untrusted paths)
# and reject names outside the same restricted grammar before printing.
# Do not follow symlinks, including symlinks to directories.
if ! (cd "$1" && find . -exec sh -c '
    for path do
        [ "$path" = . ] && continue
        p=${path#./}
        case "$p" in *[!A-Za-z0-9_+.%~/-]*) exit 1;; esac
        if [ -L "$path" ] || [ -f "$path" ]; then
            printf "f\t%s\n" "$p"
        elif [ -d "$path" ]; then
            printf "d\t%s\n" "$p"
        else exit 1; fi
    done
' sh {} +) > "$work/observed"; then fail 'cannot inventory stage or unsupported staged entry'; fi
awk -F '\t' '$1=="f"{print $2}' "$work/observed" > "$work/actual.files"
awk -F '\t' '$1=="d"{print $2}' "$work/observed" > "$work/actual.dirs"
# Exact directories include inferred parents and explicit @pkgdir entries,
# so an omitted empty directory is detected as well as a missing file.
for kind in files dirs; do
    sort "$work/expected.$kind" > "$work/wanted"
    sort "$work/actual.$kind" > "$work/found"
    if ! cmp -s "$work/wanted" "$work/found"; then
        printf '%s\n' "PLIST $kind mismatch (- expected, + staged):" >&2
        diff -u "$work/wanted" "$work/found" >&2 || :
        fail "inventory mismatch: $kind"
    fi
done
# Require the ordinary CLI installation entry points, not just an arbitrary
# empty/minimal package. Other content is checked by the existing smoke tests.
for p in bin/bk libexec/bitkeeper/bk share/doc/bitkeeper/LICENSE \
    share/doc/bitkeeper/NOTICE share/doc/bitkeeper/licenses/diffutils/COPYING \
    share/doc/bitkeeper/licenses/patch/COPYING; do
    grep -Fx "$p" "$work/actual.files" >/dev/null || fail "missing CLI path: $p"
done
printf 'files\t%s\ndirectories\t%s\n' "$(awk 'END{print NR}' "$work/actual.files")" \
    "$(awk 'END{print NR}' "$work/actual.dirs")"
printf '%s\n' BK_PKGSRC_STAGE_PLIST_MATCH
