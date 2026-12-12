#!/bin/sh
# The historical harness requires writable test fixtures beside the binary.
# Copy only test inputs, not the C or Tcl source tree.
set -eu
[ "$#" -eq 2 ] || exit 2
source=$1 obj=$2
src="$obj/src"
test -x "$src/bk"
test -d "$obj/image"
mkdir -p "$src/t" "$src/utils" "$src/contrib"
for entry in "$source/src/t"/*; do
    name=$(basename -- "$entry")
    case "$name" in
        t.*|g.*|i.*|h.*|x.*|strace.*|*.tcl|*.sh|Makefile|VALGRIND|setup|simple-interface.setup|egrep-illumos|test_list.txt|win32)
            cp -R -P "$entry" "$src/t/";;
    esac
done
# Source fixtures may be read-only; the test copy must be writable.
chmod -R u+rwX "$src/t"
sh "$source/src/substvars.sh" "$source/src/t/doit.sh" > "$src/t/doit"
chmod +x "$src/t/doit"
cp "$source/src/t/guitest.tcl" "$src/t/guitest"
cp "$source/src/contrib/git2bk.tcl" "$src/contrib/git2bk.tcl"
# Both links resolve only to the generated install image. No inherited
# BK_DATA is needed, and the original source remains read-only.
if [ -L "$src/lscripts" ]; then
    [ "$(readlink "$src/lscripts")" = ../image/lscripts ] || exit 1
elif [ -e "$src/lscripts" ]; then
    echo "Unexpected existing object-tree lscripts" >&2
    exit 1
else
    ln -s ../image/lscripts "$src/lscripts"
fi
if [ -L "$src/.bk-data-path" ]; then exit 1; fi
printf '%s\n' ../image > "$src/.bk-data-path"
