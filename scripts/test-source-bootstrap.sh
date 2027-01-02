#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Actual in-tree header generator, ordinary materialized source layouts,
# and optional real BK-only version/checkout proof with a newly built bk.
set -eu
[ "$#" -le 1 ] || { echo "usage: $0 [absolute-newly-built-bk]" >&2; exit 2; }
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
makecmd=$(command -v "${MAKE:-make}")
tcl=$(command -v "${BUILD_TCLSH:-${TCLSH:-tclsh}}")
cc=$(command -v "${BUILD_CC:-cc}")
host=$(uname -s)
work=$(mktemp -d)
cleanup() {
    if [ "$#" = 1 ] && [ -d "$work/legacy/BitKeeper" ]; then
        (cd "$work/legacy" && "$1" uniq_server --quit) >/dev/null 2>&1 || :
    fi
    cd /
    rm -rf "$work"
}
trap 'cleanup "$@"' EXIT
trap 'exit 1' HUP INT TERM
# Keep only actual host tools visible when a globally installed bk exists.
# No fake executable, command wrapper or PATH shim named bk is created.
nobk=$PATH
if command -v bk >/dev/null 2>&1; then
    nobk=/usr/bin:/bin
    if PATH=$nobk command -v bk >/dev/null 2>&1; then
        mkdir "$work/tools"
        for tool in touch uname sh rm mkdir mv id hostname date as ld; do
            if path=$(command -v "$tool"); then ln -s "$path" "$work/tools/$tool"; fi
        done
        nobk=$work/tools
    fi
fi
if PATH=$nobk command -v bk >/dev/null 2>&1; then
    echo 'Fixture unexpectedly has an installed bk on PATH' >&2; exit 1
fi
materialize() {
    dest=$1
    mkdir -p "$dest/src" "$dest/scripts"
    cp -R "$root/src/libc" "$dest/src/libc"
    # The integrated digest provider supplies a real additional libc
    # header prerequisite; copy it rather than stubbing the dependency.
    cp "$root/src/host.mk" "$root/src/version.sh" "$root/src/digestfmt.h" "$dest/src/"
    cp "$root/configure" "$dest/configure"
    cp "$root/scripts/build-files.tcl" "$root/scripts/gen-version.tcl" "$dest/scripts/"
}
tree=$work/source
materialize "$tree"
cp "$tree/src/libc/system.h" "$work/header"
header() {
    PATH=$nobk "$makecmd" -C "$tree/src/libc" -B system.h \
        BK_HOST_OS="$host" BK_CONFIG_FILE="$tree/absent.mk" \
        BUILD_TCLSH="$tcl" CC="$cc" INSTALLED_BK=
}
version() {
    (cd "$tree/src"; PATH=$nobk SOURCE_DATE_EPOCH=123 BUILD_TCLSH="$tcl" /bin/sh version.sh)
}
mkdir -p "$tree/.bk" "$tree/.git"
header
cmp "$tree/src/libc/system.h" "$work/header"
version > "$work/git-version"
grep -Fx '@TIME' "$work/git-version"; grep -Fx 123 "$work/git-version"
grep -Fx 'reproducible@build' "$work/git-version"
rmdir "$tree/.git"
printf '%s\n' 'gitdir: private fixture' > "$tree/.git"
header
cmp "$tree/src/libc/system.h" "$work/header"
version > "$work/worktree-version"
cmp "$work/git-version" "$work/worktree-version"
# Exercise configure's source-layout check before any dependency probes.
# The output path deliberately has a space (unsupported by the existing
# object-build path contract), so the expected error is path validation.
if /bin/sh "$tree/configure" --objectdir="$work/unsupported path" > "$work/object-path.log" 2>&1; then exit 1; fi
grep -F 'unsupported object/source path' "$work/object-path.log"
(cd "$tree/src" && SOURCE_DATE_EPOCH=123 "$tcl" "$tree/scripts/gen-version.tcl" native-version)
cmp "$work/git-version" "$tree/src/native-version"
# A missing header must not be manufactured as an empty translation unit.
rm "$tree/src/libc/system.h"
if header > "$work/missing.log" 2>&1; then echo 'Missing Git header accepted' >&2; exit 1; fi
grep -F 'Missing materialized libc/system.h' "$work/missing.log"
test ! -e "$tree/src/libc/system.h"
: > "$tree/src/libc/system.h"
if header > "$work/empty.log" 2>&1; then echo 'Empty Git header accepted' >&2; exit 1; fi
grep -F 'Missing materialized libc/system.h' "$work/empty.log"
cp "$work/header" "$tree/src/libc/system.h"
# A BK-only layout with a materialized header still has no installed-bk
# dependency; its version cannot be fabricated as a plain source version.
rm "$tree/.git"; mkdir -p "$tree/BitKeeper/etc"
if /bin/sh "$tree/configure" --objectdir="$work/unsupported path" > "$work/object-legacy.log" 2>&1; then exit 1; fi
grep -F 'object builds require Git or plain release sources' "$work/object-legacy.log"
header
cmp "$tree/src/libc/system.h" "$work/header"
if version > "$work/legacy-version" 2> "$work/legacy-error"; then echo 'Unbuilt legacy version accepted' >&2; exit 1; fi
grep -F 'Legacy source version requires the newly built bk executable.' "$work/legacy-error"
rm "$tree/src/libc/system.h"
if header > "$work/missing-legacy.log" 2>&1; then echo 'Missing BK header accepted without installed bk' >&2; exit 1; fi
grep -F 'Missing materialized libc/system.h' "$work/missing-legacy.log"
test ! -e "$tree/src/libc/system.h"
if [ "$#" = 1 ]; then
    bk=$1; test -x "$bk"
    mkdir "$work/home" "$work/dotbk" "$work/tmp" "$work/uniq"
    export HOME="$work/home" BK_TEST_HOME="$work/home" BK_DOTBK="$work/dotbk" BK_TMP="$work/tmp" TMPDIR="$work/tmp" _BK_UNIQ_DIR="$work/uniq" BK_NONET=YES BK_NEVER_NAG=1 BK_HOST=bkci.example.test
    unset BK_REGRESSION BK_GUI BK_GUI_LEVEL GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE
    (cd "$work" && "$bk" setup -Fcheckout=get legacy)
    tree=$work/legacy
    materialize "$tree"
    (cd "$tree" && "$bk" new -q src/libc/system.h && "$bk" commit -q -y'ordinary tracked header')
    # The real legacy checkout retrieves only a missing tracked header.
    rm "$tree/src/libc/system.h"
    PATH=$nobk "$makecmd" -C "$tree/src/libc" -B system.h \
        BK_HOST_OS="$host" BK_CONFIG_FILE="$tree/absent.mk" \
        BUILD_TCLSH="$tcl" CC="$cc" INSTALLED_BK="$bk"
    cmp "$tree/src/libc/system.h" "$work/header"
    (cd "$tree/src"; BK_VERSION_COMMAND="$bk" SOURCE_DATE_EPOCH=123 BUILD_TCLSH="$tcl" /bin/sh version.sh) > "$work/real-legacy-version"
    actual=$(cd "$tree" && "$bk" changes -r+ -nd:TIME_T:)
    grep -Fx "$actual" "$work/real-legacy-version"
    grep -Fx reproducible@build "$work/real-legacy-version"
    echo 'PASS: actual BK-only missing tracked header and legacy metadata with newly built bk'
fi
echo 'PASS: actual no-installed-bk source bootstrap, Git directory/worktree precedence, nonempty header and version guards'
