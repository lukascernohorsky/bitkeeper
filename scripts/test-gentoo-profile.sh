#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0
# Execute the actual ebuild functions using inert configure/install fixtures.
# Native Portage dependency resolution/build are qualified separately.
set -euo pipefail
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
mkdir scripts
cp "$root/scripts/check-package-runtime-profile.sh" scripts/
cat > configure <<'CONFIG'
#!/bin/sh
set -eu
printf '%s\n' "$@" > "$PWD/arguments"
test "${TEST_CONFIG_FAIL:-0}" = 0
CONFIG
chmod +x configure
# Real ebuild functions, without fetching or invoking Portage.
WORKDIR=$tmp
source "$root/packaging/gentoo/bitkeeper.ebuild.in"
[[ $IUSE == +tk && $DEPEND == "$RDEPEND" && $RDEPEND == *'tk? ( >=dev-lang/tk-8.6 )'* ]]
[[ $RDEPEND == *'>=dev-lang/tcl-8.6'* ]]
use() { [[ $1 == tk ]] || exit 2; [[ $TEST_USE == yes ]]; }
die() { printf '%s\n' "${*:-failed}" >&2; exit 1; }
emake() {
    [[ $1 == install && $2 == "DESTDIR=${D%/}" ]] || exit 2
    mkdir -p "$D/usr/bin" "$D/usr/libexec/bitkeeper" "$D/usr/share/bitkeeper"
    printf 'inert fixture\n' > "$D/usr/libexec/bitkeeper/bk"
    chmod +x "$D/usr/libexec/bitkeeper/bk"
    ln -s ../libexec/bitkeeper/bk "$D/usr/bin/bk"
    printf 'inert help\n' > "$D/usr/share/bitkeeper/bkhelp.txt"
    if [[ $TEST_STAGE == gui ]]; then
        mkdir -p "$D/usr/share/bitkeeper/gui/lib" "$D/usr/share/bitkeeper/gui/images"
        printf 'inert\n' > "$D/usr/share/bitkeeper/gui/lib/citool"
        printf 'inert\n' > "$D/usr/share/bitkeeper/gui/images/bklogo.gif"
        ln -s ../../share/bitkeeper/gui "$D/usr/libexec/bitkeeper/gui"
    elif [[ $TEST_STAGE == private ]]; then
        mkdir "$D/usr/libexec/bitkeeper/runtime"
    fi
}
expected_default=(--prefix=/usr --libexecdir=/usr/libexec/bitkeeper --with-deps=system)
for TEST_USE in yes no; do
    src_configure
    mapfile -t actual < arguments
    expected=("${expected_default[@]}")
    if [[ $TEST_USE == no ]]; then expected+=(--disable-gui --with-tcl=system); fi
    [[ "${actual[*]}" == "${expected[*]}" && ${#actual[@]} == ${#expected[@]} ]]
    for TEST_STAGE in gui cli private; do
        D="$tmp/stage-$TEST_USE-$TEST_STAGE/"
        if [[ $TEST_USE == yes && $TEST_STAGE == gui || $TEST_USE == no && $TEST_STAGE == cli ]]; then
            (src_install)
        else
            if (src_install); then echo "Unexpected acceptance of $TEST_USE/$TEST_STAGE" >&2; exit 1; fi
        fi
    done
done
export TEST_CONFIG_FAIL=1
if (src_configure); then echo "configure failure lost" >&2; exit 1; fi
echo 'PASS: Gentoo ebuild configure and installed-profile fixtures (2 configurations, 6 stages, 1 configure failure)'

# Actual source/archive rendering in an inert temporary Git checkout.
repo="$tmp/recipe"
mkdir -p "$repo/scripts" "$repo/packaging/gentoo"
for script in package-community.sh dist.sh snapshot-version.sh verify-source-archive.sh package-publish-dir.sh; do
    cp "$root/scripts/$script" "$repo/scripts/"
done
cp "$root/packaging/VERSION" "$repo/packaging/"
cp "$root/packaging/gentoo/bitkeeper.ebuild.in" "$repo/packaging/gentoo/"
cd "$repo"
git init -q
git add scripts packaging
git -c user.name=Fixture -c user.email=fixture@example.invalid commit -qm fixture
commit=$(git rev-parse HEAD)
out=$(sh scripts/package-community.sh gentoo)
[[ $out == "build/gentoo/$commit" ]]
set -- "$out"/overlay/dev-vcs/bitkeeper/*.ebuild
[[ $# == 1 && -s $1 ]]
bash -n "$1"
grep -Fxq 'IUSE="+tk"' "$1"
grep -Fq 'tk? ( >=dev-lang/tk-8.6 )' "$1"
if grep -q '@' "$1"; then exit 1; fi
read -r tag name bytes algo b2 algo2 sha < "$out/overlay/dev-vcs/bitkeeper/Manifest"
[[ $tag == DIST && $algo == BLAKE2B && $algo2 == SHA512 ]]
(
    cd "$out/distfiles"
    [[ $(stat -c %s "$name") == "$bytes" ]]
    printf '%s  %s\n' "$b2" "$name" | b2sum -c -
    printf '%s  %s\n' "$sha" "$name" | sha512sum -c -
)
if sh scripts/package-community.sh gentoo; then echo "Duplicate recipe published" >&2; exit 1; fi
echo 'PASS: actual Gentoo recipe and source archive generation, Manifest and duplicate refusal'
