#!/bin/sh
# Separate optional architecture-specific extension from the GUI data tree.
set -eu
[ "$#" = 1 ] || exit 2
img=$1
module=$img/gui/lib/nativeui/nativecursor.so
[ -e "$module" ] || [ -L "$module" ] || exit 0
[ -f "$module" ] && [ ! -L "$module" ] || { echo 'Invalid staged native cursor module' >&2; exit 1; }
[ ! -L "$img/nativeui" ] || exit 1
mkdir -p "$img/nativeui"
[ ! -e "$img/nativeui/nativecursor.so" ] && [ ! -L "$img/nativeui/nativecursor.so" ] || exit 1
mv "$module" "$img/nativeui/nativecursor.so"
rmdir "$img/gui/lib/nativeui" 2>/dev/null || :
