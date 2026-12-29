#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Inspect actual .PKGINFO text without executing package contents.
set -eu
[ "$#" -eq 1 ] || { echo "usage: $0 PKGINFO" >&2; exit 2; }
info=$1
[ -f "$info" ] && [ -s "$info" ] && [ ! -L "$info" ] || exit 1
LC_ALL=C awk '
    /^pkgname = / {names++; if ($0!="pkgname = bitkeeper") bad=1}
    /^arch = / {arches++; if ($0!="arch = x86_64") bad=1}
    $0=="depend = tcl>=8.6" {tcl++}
    $0=="depend = tk>=8.6" {tk++}
    $0=="depend = openssl-3" {crypto++}
    END {exit bad || names!=1 || arches!=1 || tcl!=1 || tk!=1 || crypto!=1}
' "$info" || { echo 'Invalid default GUI Arch package metadata' >&2; exit 1; }
echo 'PASS: default GUI Arch package identity and mandatory Tcl/Tk/OpenSSL 3 dependencies'
