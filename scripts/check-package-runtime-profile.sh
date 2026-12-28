#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Inspect a package staging tree only; never execute its contents.
set -eu
[ "$#" -eq 3 ] || { echo "usage: $0 gui|cli PRIVATE DATA" >&2; exit 2; }
profile=$1
private=$2
data=$3
case "$profile" in gui|cli) ;; *) exit 2;; esac
for directory in "$private" "$data"; do
    [ -d "$directory" ] && [ ! -L "$directory" ] || exit 1
done
[ -f "$private/bk" ] && [ -x "$private/bk" ] && [ ! -L "$private/bk" ] || exit 1
[ -f "$data/bkhelp.txt" ] && [ -s "$data/bkhelp.txt" ] && [ ! -L "$data/bkhelp.txt" ] || exit 1
[ ! -e "$private/runtime" ] && [ ! -L "$private/runtime" ] || exit 1
if [ "$profile" = cli ]; then
    for path in "$private/gui" "$data/gui"; do
        [ ! -e "$path" ] && [ ! -L "$path" ] || exit 1
    done
else
    [ -d "$data/gui" ] && [ ! -L "$data/gui" ] || exit 1
    [ -L "$private/gui" ] || exit 1
    target=$(readlink "$private/gui") || exit 1
    case "$target" in /*|'') exit 1;; esac
    [ "$(CDPATH= cd -P "$private/gui" && pwd -P)" =       "$(CDPATH= cd -P "$data/gui" && pwd -P)" ] || exit 1
    for path in "$data/gui/lib/citool" "$data/gui/images/bklogo.gif"; do
        [ -f "$path" ] && [ -s "$path" ] && [ ! -L "$path" ] || exit 1
    done
fi
printf 'PASS: staged %s package uses system runtime and the expected GUI profile\n' "$profile"
