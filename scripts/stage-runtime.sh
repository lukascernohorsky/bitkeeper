#!/bin/sh
# Copy only selected Tcl/Tk interpreters, script libraries and notices.
set -eu
[ "$#" -eq 2 ] || exit 2
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
dest=$1 gui=$2
runtime="${BK_BUILD_ROOT:-$root}/build/runtime"
tclver=$(awk -F '|' '$1=="tcl" {print $2}' "$root/vendor/sources.lock")
tkver=$(awk -F '|' '$1=="tk" {print $2}' "$root/vendor/sources.lock")
tclseries=${tclver%.*}
tkseries=${tkver%.*}
mkdir -p "$dest/bin" "$dest/lib" "$dest/licenses"
cp "$runtime/bin/bk-tclsh" "$runtime/bin/tclsh$tclseries" "$dest/bin/"
cp -R -P "$runtime/lib/tcl$tclseries" "$dest/lib/"
# Tcl installs its standard .tm modules separately from init.tcl.
# Retain the versioned directory so the relocated interpreter can find them.
cp -R -P "$runtime/lib/tcl${tclseries%%.*}" "$dest/lib/"
cp -R -P "$runtime/licenses/tcl" "$dest/licenses/"
if [ "$gui" = yes ]; then
    cp "$runtime/bin/bk-wish" "$runtime/bin/wish$tkseries" "$dest/bin/"
    cp -R -P "$runtime/lib/tk$tkseries" "$dest/lib/"
    cp -R -P "$runtime/licenses/tk" "$dest/licenses/"
fi
