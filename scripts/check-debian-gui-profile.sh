#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Inspect a package without installing or executing its contents.
set -eu
export LC_ALL=C
[ "$#" -eq 2 ] || { echo "usage: $0 PACKAGE EXPECTED_ARCH" >&2; exit 2; }
package=$1 arch=$2
test -f "$package" && test ! -L "$package"
test "$(dpkg-deb -f "$package" Package)" = bitkeeper
test "$(dpkg-deb -f "$package" Architecture)" = "$arch"
version=$(dpkg-deb -f "$package" Version)
case "$version" in ''|*+nogui*) echo "Not a GUI package" >&2; exit 1;; esac
deps=$(dpkg-deb -f "$package" Depends)
# Tcl and Tk must each be mandatory, not merely an alternative
# or a substring of a different package name.
printf '%s\n' "$deps" | awk -F, '
    {
        for (i=1;i<=NF;i++) {
            field=$i
            sub(/^[[:space:]]+/,"",field)
            sub(/[[:space:]]+$/,"",field)
            if (field ~ /^tcl(:any|:native)?([[:space:]]*\([^|()]*\))?$/) tcl=1
            if (field ~ /^tk(:any|:native)?([[:space:]]*\([^|()]*\))?$/) tk=1
        }
    }
    END { if (!tcl || !tk) exit 1 }
' || { echo "GUI package must require system Tcl and Tk" >&2; exit 1; }
printf 'PASS: GUI package %s %s requires Tcl and Tk\n' "$version" "$arch"
