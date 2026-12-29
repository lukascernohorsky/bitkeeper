#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Exercise real recipe preparation with an inert local Git fixture only.
# No package build, installed BitKeeper, network or signing.
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' 0
trap 'exit 1' HUP INT TERM
repo="$work/repo"
mkdir -p "$repo/scripts" "$repo/packaging/arch" "$repo/packaging/rpm" "$work/bin"
for script in dist.sh verify-source-archive.sh snapshot-version.sh package-arch.sh package-rpm.sh package-publish-dir.sh render-package-recipe.sh; do
    cp "$root/scripts/$script" "$repo/scripts/"
done
cp "$root/packaging/VERSION" "$repo/packaging/"
cp "$root/packaging/arch/PKGBUILD.in" "$repo/packaging/arch/"
cp "$root/packaging/rpm/bitkeeper.spec.in" "$repo/packaging/rpm/"
cd "$repo"
git init -q
commit_fixture() {
    git add scripts packaging
    git -c user.name=Fixture -c user.email=fixture@example.invalid commit -qm fixture
    commit=$(git rev-parse HEAD)
    rev=$(git rev-parse --short=12 HEAD)
}
reject() {
    target=$1
    shift
    if "$@" > "$work/rejected.out" 2> "$work/rejected.err"; then
        echo "Unexpected recipe success: $*" >&2
        exit 1
    fi
    test ! -s "$work/rejected.out"
    test ! -e "build/$target/$commit"
}
commit_fixture
for target in arch rpm; do
    case "$target" in
        arch) recipe="build/arch/$commit/PKGBUILD"; archive="build/arch/$commit/bitkeeper-$rev-core.tar.gz";;
        rpm) recipe="build/rpm/$commit/SPECS/bitkeeper.spec"; archive="build/rpm/$commit/SOURCES/bitkeeper-$rev-core.tar.gz";;
    esac
    sh "scripts/package-$target.sh" > "$work/result"
    test -s "$recipe" && test -s "$archive"
    test "$(cat "$work/result")" = "$(case "$target" in arch) printf %s "build/arch/$commit";; rpm) printf %s "$PWD/build/rpm/$commit";; esac)"
    digest=$(sha256sum < "$archive")
    digest=${digest%% *}
    # Check real output against the previous ordinary template rendering.
    . ./scripts/snapshot-version.sh
    case "$target" in arch) template=packaging/arch/PKGBUILD.in; grep -Fxq "sha256sums=('$digest')" "$recipe";;
        rpm) template=packaging/rpm/bitkeeper.spec.in; grep -Fxq "echo '$digest  %{SOURCE0}' | sha256sum -c -" "$recipe";;
    esac
    sed -e "s/@BASE_VERSION@/$base_version/g" -e "s/@COMMIT@/$commit/g" -e "s/@REV@/$rev/g" \
        -e "s/@EPOCH@/$epoch/g" -e "s/@STAMP@/$stamp/g" -e "s/@SHA256@/$digest/g" "$template" > "$work/expected"
    cmp "$work/expected" "$recipe"
    rm -rf "build/$target/$commit"
    for shape in malformed short empty failed; do
        cat > "$work/bin/sha256sum" <<TOOL
#!/bin/sh
case '$shape' in
    malformed) printf 'not-a-digest  -\\n';;
    short) printf 'abc  -\\n';;
    empty) :;;
    failed) printf '%s  -\\n' '$digest'; exit 7;;
esac
TOOL
        chmod +x "$work/bin/sha256sum"
        reject "$target" env PATH="$work/bin:$PATH" sh "scripts/package-$target.sh"
    done
    echo "PASS $target actual archive/recipe bytes and four rejected checksum outputs"
done
for target in arch rpm; do
    case "$target" in arch) template=packaging/arch/PKGBUILD.in;; rpm) template=packaging/rpm/bitkeeper.spec.in;; esac
    cp "$template" "$work/original"
    printf '\n# @NEW_FIELD@\n' >> "$template"
    commit_fixture
    reject "$target" sh "scripts/package-$target.sh"
    sed 's/@SHA256@/missing-digest/g' "$work/original" > "$template"
    commit_fixture
    reject "$target" sh "scripts/package-$target.sh"
    cp "$work/original" "$template"
    commit_fixture
    echo "PASS $target unknown and missing required recipe placeholder rejected before publication"
done
# The explicit CLI variant must preserve the identical committed source archive
# and select only the CLI profile, never overwrite the existing GUI directory.
gui=$(sh scripts/package-arch.sh)
cli=$(sh scripts/package-arch.sh cli)
test "$gui" = "build/arch/$commit"
test "$cli" = "build/arch-cli/$commit"
cmp "$gui/bitkeeper-$rev-core.tar.gz" "$cli/bitkeeper-$rev-core.tar.gz"
sed 's/^_profile=gui$/_profile=cli/' "$gui/PKGBUILD" > "$work/expected-cli"
cmp "$work/expected-cli" "$cli/PKGBUILD"
bash -eu -c 'source "$1"; test "$pkgname" = bitkeeper; test "$_profile" = gui; printf "%s\n" "${depends[@]}" | grep -Fxq "tk>=8.6"' bash "$gui/PKGBUILD"
bash -eu -c 'source "$1"; test "$pkgname" = bitkeeper-cli; test "$_profile" = cli; test "${conflicts[0]}" = bitkeeper; printf "%s\n" "${depends[@]}" | grep -Fxq "tcl>=8.6"; ! printf "%s\n" "${depends[@]}" | grep -Eq "^(tk|wish)([<>=.]|$)"' bash "$cli/PKGBUILD"
if sh scripts/package-arch.sh cli > "$work/rejected.out" 2>&1; then exit 1; fi
if sh scripts/package-arch.sh other > "$work/rejected.out" 2>&1; then exit 1; fi
if sh scripts/package-arch.sh cli gui > "$work/rejected.out" 2>&1; then exit 1; fi
cmp "$work/expected-cli" "$cli/PKGBUILD"
echo 'PASS Arch CLI distinct profile, same source archive, metadata and duplicate/invalid argument refusal'
