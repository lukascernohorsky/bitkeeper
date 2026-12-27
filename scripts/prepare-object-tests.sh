#!/bin/sh
# The historical harness requires writable test fixtures beside the binary.
# Recreate the test-input copy exactly; preserve the previous generated tree.
set -eu
[ "$#" -eq 2 ] || exit 2
source=$(CDPATH= cd -- "$1" && pwd -P)
obj=$(CDPATH= cd -- "$2" && pwd -P)
case "$obj/" in "$source/"*) echo "Object tree must be outside source" >&2; exit 1;; esac
case "$source/" in "$obj/"*) echo "Source tree must be outside object tree" >&2; exit 1;; esac
src="$obj/src"
test -d "$src" && test ! -L "$src"
test -x "$src/bk"
test -d "$obj/image"
target="$src/t"
history="$src/.bk-test-history"
lock="$src/.bk-prepare-tests.lock"
mkdir "$lock" || { echo "Object test preparation is already in progress" >&2; exit 1; }
stage=
cleanup()
{
    if [ -n "$stage" ]; then rm -rf "$stage"; fi
    rmdir "$lock"
}
trap cleanup 0
trap 'exit 1' HUP INT TERM
stage=$(mktemp -d "$src/.bk-test-stage.XXXXXX")
mkdir "$stage/t"
printf 'format=1\nsource=%s\n' "$source" > "$stage/marker"
cp "$stage/marker" "$stage/t/.bk-prepared-tests"
if [ -e "$target" ] || [ -L "$target" ]; then
    if [ ! -d "$target" ] || [ -L "$target" ] || [ ! -f "$target/.bk-prepared-tests" ] ||
        [ -L "$target/.bk-prepared-tests" ] || ! cmp -s "$target/.bk-prepared-tests" "$stage/t/.bk-prepared-tests"; then
        echo "Existing object test tree is unrecognized; preserve it and use a clean object directory" >&2
        exit 1
    fi
fi
# Check existing auxiliary destinations before publishing anything.
for directory in "$src/utils" "$src/contrib" "$history"; do
    if [ -e "$directory" ] || [ -L "$directory" ]; then
        test -d "$directory" && test ! -L "$directory" || exit 1
    fi
done
if [ -L "$src/lscripts" ]; then
    [ "$(readlink "$src/lscripts")" = ../image/lscripts ] || exit 1
elif [ -e "$src/lscripts" ]; then
    echo "Unexpected existing object-tree lscripts" >&2; exit 1
fi
for file in "$src/.bk-data-path" "$src/contrib/git2bk.tcl"; do
    if [ -e "$file" ] || [ -L "$file" ]; then
        test -f "$file" && test ! -L "$file" || exit 1
    fi
done
# Copy from the source only into the private staging tree.
for entry in "$source/src/t"/*; do
    name=$(basename -- "$entry")
    case "$name" in
        t.*|g.*|i.*|h.*|x.*|strace.*|*.tcl|*.sh|Makefile|VALGRIND|setup|simple-interface.setup|egrep-illumos|test_list.txt|win32)
            cp -R -P "$entry" "$stage/t/";;
    esac
done
record_tests()
{
    for entry in "$1"/t.*; do
        test -f "$entry" && test ! -L "$entry" || return 1
        basename -- "$entry"
    done
}
record_tests "$source/src/t" > "$stage/source-tests"
record_tests "$stage/t" > "$stage/staged-tests"
test -s "$stage/source-tests"
LC_ALL=C sort "$stage/source-tests" > "$stage/expected"
LC_ALL=C sort "$stage/staged-tests" > "$stage/actual"
cmp "$stage/expected" "$stage/actual"
chmod -R u+rwX "$stage/t"
sh "$source/src/substvars.sh" "$source/src/t/doit.sh" > "$stage/t/doit"
test -s "$stage/t/doit"
chmod +x "$stage/t/doit"
cp "$source/src/t/guitest.tcl" "$stage/t/guitest"
cp "$source/src/contrib/git2bk.tcl" "$stage/git2bk.tcl"
printf '%s\n' ../image > "$stage/data-path"
mkdir -p "$src/utils" "$src/contrib"
# Move only a previously marked directory to a private history slot.
# The cooperative lock excludes simultaneous preparations, not test runs;
# do not launch concurrent regressions against the same object directory.
backup=
if [ -d "$target" ]; then
    mkdir -p "$history"
    backup=$(mktemp -d "$history/run.XXXXXX")
    mv "$target" "$backup/t"
fi
if [ -e "$target" ] || [ -L "$target" ] || ! mv "$stage/t" "$target"; then
    if [ -n "$backup" ] && [ ! -e "$target" ] && [ ! -L "$target" ]; then
        mv "$backup/t" "$target"
    fi
    echo "Unable to publish fresh object test tree; previous evidence is preserved" >&2
    exit 1
fi
cmp "$target/.bk-prepared-tests" "$stage/marker"
# Both links resolve only to the generated install image. No inherited
# BK_DATA is needed, and the original source remains read-only.
if [ ! -L "$src/lscripts" ]; then
    ln -s ../image/lscripts "$src/lscripts"
fi
mv -f "$stage/git2bk.tcl" "$src/contrib/git2bk.tcl"
mv -f "$stage/data-path" "$src/.bk-data-path"
