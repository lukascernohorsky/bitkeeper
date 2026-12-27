#!/bin/sh
# Test only inert fixture files. Never execute BitKeeper or a test harness.
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
prepare="$root/scripts/prepare-object-tests.sh"
work=$(mktemp -d)
trap 'rm -rf "$work"' 0
trap 'exit 1' HUP INT TERM
source="$work/source"
obj="$work/object"
mkdir -p "$source/src/t/win32" "$source/src/contrib" "$obj/src" "$obj/image"
printf '%s\n' '#!/bin/sh' 'cat "$1"' > "$source/src/substvars.sh"
printf '%s\n' 'NONEXECUTED HARNESS TEXT' > "$source/src/t/doit.sh"
printf '%s\n' 'GUI fixture' > "$source/src/t/guitest.tcl"
printf '%s\n' 'conversion fixture' > "$source/src/contrib/git2bk.tcl"
printf '%s\n' old > "$source/src/t/t.old"
printf '%s\n' keep > "$source/src/t/t.keep"
printf '%s\n' nested-old > "$source/src/t/win32/old"
# Executable-marked inert text only. A call to it would fail immediately.
printf '%s\n' '#!/bin/sh' 'exit 99' > "$obj/src/bk"
chmod +x "$obj/src/bk"
sh "$prepare" "$source" "$obj"
test -f "$obj/src/t/t.old" && test -f "$obj/src/t/win32/old"
mkdir "$obj/src/t/output"
printf '%s\n' previous-evidence > "$obj/src/t/output/OUT.fixture"
rm "$source/src/t/t.old" "$source/src/t/win32/old"
printf '%s\n' new > "$source/src/t/t.new"
sh "$prepare" "$source" "$obj"
test ! -e "$obj/src/t/t.old" && test ! -e "$obj/src/t/win32/old" && test ! -e "$obj/src/t/output"
cmp "$source/src/t/t.new" "$obj/src/t/t.new"
cmp "$source/src/t/t.keep" "$obj/src/t/t.keep"
find "$obj/src/.bk-test-history" -type f -name OUT.fixture > "$work/history"
test "$(wc -l < "$work/history")" -eq 1
test "$(cat "$(cat "$work/history")")" = previous-evidence
test -f "$(dirname "$(dirname "$(cat "$work/history")")")/t.old"
printf 'PASS: fresh exact test input inventory, nested removals and retained prior evidence\n'
reject()
{
    if sh "$prepare" "$source" "$1" > "$work/rejected" 2>&1; then
        echo "Unexpected acceptance: $2" >&2; exit 1
    fi
}
# Unknown/preexisting tree is never replaced, and link destinations are
# checked before moving the currently prepared inputs.
unknown="$work/unknown"
mkdir -p "$unknown/src/t" "$unknown/image"
cp -p "$obj/src/bk" "$unknown/src/bk"
printf '%s\n' keep-unknown > "$unknown/src/t/local.txt"
reject "$unknown" unknown-tree
test "$(cat "$unknown/src/t/local.txt")" = keep-unknown
test ! -e "$unknown/src/.bk-test-history"
rm "$obj/src/lscripts"
ln -s "$work/foreign" "$obj/src/lscripts"
reject "$obj" wrong-lscripts
test -f "$obj/src/t/t.new"
test "$(readlink "$obj/src/lscripts")" = "$work/foreign"
rm "$obj/src/lscripts"
ln -s ../image/lscripts "$obj/src/lscripts"
printf 'PASS: unrecognized existing tree and wrong runtime link refused before publication\n'
# A failed or empty generator cannot publish its stage over a valid copy.
cp "$source/src/substvars.sh" "$work/prior-subst"
printf '%s\n' '#!/bin/sh' 'printf partial; exit 7' > "$source/src/substvars.sh"
reject "$obj" producer-failure
test -f "$obj/src/t/t.new"
cmp "$source/src/t/doit.sh" "$obj/src/t/doit"
printf '%s\n' '#!/bin/sh' 'exit 0' > "$source/src/substvars.sh"
reject "$obj" empty-producer
cmp "$source/src/t/doit.sh" "$obj/src/t/doit"
cp "$work/prior-subst" "$source/src/substvars.sh"
# A missing source inventory must also leave the current copy and evidence.
rm "$source/src/t/t.keep" "$source/src/t/t.new"
reject "$obj" empty-source-inventory
test -f "$obj/src/t/t.new" && test -f "$obj/src/t/t.keep"
test "$(cat "$(cat "$work/history")")" = previous-evidence
for path in "$obj/src"/.bk-test-stage.* "$obj/src/.bk-prepare-tests.lock"; do
    test ! -e "$path" && test ! -L "$path"
done
printf 'PASS: failed/empty producer and missing input rejected without publication\n'
