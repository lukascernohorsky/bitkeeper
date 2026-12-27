#!/bin/sh
# Exercise the real dependency completion path without downloading or compiling.
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' 0
trap 'exit 1' HUP INT TERM
mkdir -p "$tmp/scripts" "$tmp/vendor/sources/lz4-1"
cp "$root/scripts/build-deps.sh" "$tmp/scripts/"
printf '%s\n' 'lz4|1' > "$tmp/vendor/sources.lock"
# Fixture only: acquisition and compilation are deliberately stubbed.
printf '%s\n' 'exit 0' > "$tmp/scripts/vendor.sh"
printf '%s\n' 'echo fixture-toolchain' > "$tmp/scripts/dependency-key.sh"
printf '%s\n' '#!/bin/sh' 'touch lib/liblz4.a lib/lz4.h' > "$tmp/fake-make"
chmod +x "$tmp/fake-make"
unset BK_DEP_HOST BK_BUILD_ROOT
export BK_BUILD_ROOT="$tmp" MAKE="$tmp/fake-make"
src="$tmp/vendor/sources/lz4-1"
prefix="$tmp/build/deps/lz4-1"
for n in lib/LICENSE contrib/djgpp/LICENSE examples/COPYING programs/COPYING tests/data/COPYING; do
    mkdir -p "$src/$(dirname "$n")"
    echo fixture > "$src/$n"
done
run() { sh "$tmp/scripts/build-deps.sh" lz4; }
reject() {
    if run > "$tmp/log" 2>&1; then
        echo "accepted missing or empty license" >&2
        exit 1
    fi
    grep -F 'missing or empty required license: LICENSE' "$tmp/log"
    test ! -e "$prefix/.complete"
    test ! -e "$prefix/.toolchain"
}
reject
touch "$src/LICENSE"
reject
printf '%s\n' 'fixture license' > "$src/LICENSE"
run
test -s "$prefix/.complete"
cmp "$src/LICENSE" "$prefix/licenses/lz4/LICENSE"
rm "$src/LICENSE"
reject
echo 'Dependency license validation: OK'
