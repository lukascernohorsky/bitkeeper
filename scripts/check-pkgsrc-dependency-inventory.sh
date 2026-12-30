#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Read local pkg_install and pkg-config metadata, not build outputs.
# A complete inventory is evidence for review, not a license or native-build verdict.
set -eu
selected=
case "$#" in
    0) ;;
    2) [ "$1" = --selected-files ] && [ -f "$2" ] && [ ! -L "$2" ] || exit 2; selected=$2;;
    *) echo "usage: $0 [--selected-files name-path-origin.tsv]" >&2; exit 2;;
esac
export LC_ALL=C
# Query the local installed database only; never search a remote package path.
unset PKG_PATH
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
sh "$root/scripts/check-freebsd-test-release.sh" --if-freebsd >&2
fail() { printf '%s\n' "pkgsrc dependency inventory: $*" >&2; exit 2; }
one_line() {
    [ -n "$1" ] || return 1
    case "$1" in *'
'*|*"$(printf '\t')"*) return 1;; esac
    printf '%s\n' "$1" | grep -Eq '^[[:print:]]+$'
}
absolute_file() {
    one_line "$1" || return 1
    case "$1" in /*) [ -f "$1" ];; *) return 1;; esac
}
path_for() {
    p=$(command -v "$1") || return 1
    absolute_file "$p" && [ -x "$p" ] || return 1
    printf '%s\n' "$p"
}
# Take a validated, ordered snapshot of explicitly selected real file paths.
# These are additional evidence, not an inferred link or complete PLIST.
if [ -n "$selected" ]; then
    work=$(mktemp -d) || fail "cannot prepare selected-file inventory"
    trap 'rm -rf "$work"' 0
    trap 'exit 1' HUP INT TERM
    if ! awk -F '\t' '
        NF!=3 || $1 !~ /^[A-Za-z0-9][A-Za-z0-9_.-]*$/ ||
        $2 !~ /^\/[A-Za-z0-9_+./~-]+$/ || $2 ~ /\/\.?\.?(\/|$)/ ||
        $3 !~ /^[A-Za-z0-9_+-]+\/[A-Za-z0-9_.+-]+$/ ||
        $3 ~ /\/\.?\.?$/ || seen[$1]++ || paths[$2]++ {bad=1; next}
        {print; n++}
        END {if(bad || !n) exit 1}' "$selected" > "$work/selected.tsv"; then
        fail "invalid selected-file inventory"
    fi
fi
pkg_info=$(path_for pkg_info) || fail "actual pkg_info executable is unavailable"
pkg_config=$(path_for pkg-config) || fail "actual pkg-config executable is unavailable"
pkgtools_version=$("$pkg_info" -V) || fail "pkg_info -V failed"
one_line "$pkgtools_version" || fail "invalid pkg_info version"
host=$(uname -srm) || fail "cannot identify host"
one_line "$host" || fail "invalid host identity"
# All eight fields are always populated. '-' means unmeasured, not base system.
printf 'host\t%s\npkg_info\t%s\t%s\n' "$host" "$pkg_info" "$pkgtools_version"
printf 'role\tname\tpath\tmodule_version\tpackage\torigin\tdeclared_license\tstatus\n'
bad=0
emit() { printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$@"; }
record() {
    kind=$1; name=$2; observed=$3; version=$4; expected_origin=$5
    owner=-; origin=-; license=-; status=OK
    if ! absolute_file "$observed"; then
        emit "$kind" "$name" - "$version" "$owner" "$origin" "$license" MISSING_PATH
        bad=1; return 0
    fi
    if result=$("$pkg_info" -Fe "$observed" 2>/dev/null) &&
        one_line "$result" &&
        printf '%s\n' "$result" | grep -Eq '^[A-Za-z0-9][A-Za-z0-9+_.-]*-[0-9][A-Za-z0-9+_.-]*$'; then
        owner=$result
        # A registered file alone does not establish that its owner is still installed.
        if ! present=$("$pkg_info" -e "$owner" 2>/dev/null) || [ "$present" != "$owner" ]; then
            status=OWNER_NOT_INSTALLED
        elif result=$("$pkg_info" -Q PKGPATH "$owner" 2>/dev/null) &&
            one_line "$result" &&
            printf '%s\n' "$result" | grep -Eq '^[A-Za-z0-9_+-]+/[A-Za-z0-9_.+-]+$'; then
            origin=$result
            if [ "$expected_origin" != - ] && [ "$origin" != "$expected_origin" ]; then
                status=ORIGIN_MISMATCH
            fi
            if result=$("$pkg_info" -Q LICENSE "$owner" 2>/dev/null) && one_line "$result"; then
                license=$result
            elif [ "$status" = OK ]; then
                status=LICENSE_UNRECORDED
            fi
        else
            status=ORIGIN_UNRECORDED
        fi
    else
        # A file unregistered in this local DB is not proven to be a base tool.
        status=OWNER_UNVERIFIED
    fi
    [ "$status" = OK ] || bad=1
    emit "$kind" "$name" "$observed" "$version" "$owner" "$origin" "$license" "$status"
}
command_record() {
    tool=$1; wanted=$2; kind=$3
    if observed=$(path_for "$tool"); then
        record "$kind" "$tool" "$observed" - "$wanted"
    else
        emit "$kind" "$tool" - - - - - MISSING_PATH
        bad=1
    fi
}
# These command names are used by the current CLI and build recipe.
command_record diff devel/diffutils runtime
command_record patch devel/patch runtime
command_record gzip - runtime
command_record tar - runtime
command_record tclsh lang/tcl runtime
command_record gmake devel/gmake build
command_record pkg-config - build
command_record gperf devel/gperf build
command_record bison devel/bison build
command_record flex devel/flex build
command_record groff textproc/groff build
# Perl is provisional in the current recipe; report its actual availability.
command_record perl lang/perl5 provisional-build
module_record() {
    module=$1; wanted=$2
    if ! version=$("$pkg_config" --modversion "$module" 2>/dev/null) || ! one_line "$version"; then
        emit library-metadata "$module" - - - - - MODULE_UNAVAILABLE
        bad=1; return 0
    fi
    if ! directory=$("$pkg_config" --variable=pcfiledir "$module" 2>/dev/null) || ! one_line "$directory"; then
        emit library-metadata "$module" - "$version" - - - PCFILE_UNAVAILABLE
        bad=1; return 0
    fi
    case "$directory" in /*) ;; *) emit library-metadata "$module" - "$version" - - - PCFILE_UNAVAILABLE; bad=1; return 0;; esac
    # pcfiledir must identify the actual selected module's metadata file.
    if ! absolute_file "$directory/$module.pc"; then
        emit library-metadata "$module" - "$version" - - - PCFILE_UNAVAILABLE
        bad=1; return 0
    fi
    if [ "$module" = libcrypto ]; then
        if ! "$pkg_config" --atleast-version=3.0 "$module"; then
            emit library-metadata "$module" "$directory/$module.pc" "$version" - - - MODULE_VERSION_TOO_OLD
            bad=1; return 0
        fi
        if "$pkg_config" --atleast-version=4.0 "$module"; then
            emit library-metadata "$module" "$directory/$module.pc" "$version" - - - MODULE_VERSION_UNSUPPORTED
            bad=1; return 0
        else
            [ "$?" -eq 1 ] || fail "cannot compare libcrypto version"
        fi
    fi
    record library-metadata "$module" "$directory/$module.pc" "$version" "$wanted"
}
module_record libcrypto security/openssl
module_record libpcre2-8 devel/pcre2
module_record liblz4 archivers/lz4
module_record zlib devel/zlib
if [ -n "$selected" ]; then
    tab=$(printf '\t')
    while IFS="$tab" read -r selected_name selected_path selected_origin; do
        # A registered symlink alone does not establish ownership of its target.
        if [ -L "$selected_path" ]; then
            emit selected-file "$selected_name" "$selected_path" - - - - SELECTED_LINK_UNVERIFIED
            bad=1
        else
            record selected-file "$selected_name" "$selected_path" - "$selected_origin"
        fi
    done < "$work/selected.tsv"
fi
if [ "$bad" -ne 0 ]; then
    echo 'BK_PKGSRC_DEPENDENCY_INVENTORY_REVIEW_REQUIRED'
    exit 1
fi
[ -z "$selected" ] || echo 'BK_PKGSRC_SELECTED_FILES_COMPLETE'
echo 'BK_PKGSRC_DEPENDENCY_METADATA_COMPLETE'
