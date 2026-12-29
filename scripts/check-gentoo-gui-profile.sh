#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Validate installed Portage metadata; never source package records.
set -eu
[ "$#" -eq 1 ] || exit 2
vdb=$1
[ -d "$vdb" ] && [ ! -L "$vdb" ] || exit 1
for f in USE RDEPEND repository; do
    test -f "$vdb/$f" && test -s "$vdb/$f" && test ! -L "$vdb/$f" || exit 1
done
test "$(cat "$vdb/repository")" = bitkeeper-local
awk '
    { for (i=1; i<=NF; i++) {
        if ($i=="tk") tk++
        if ($i=="-tk") bad=1
    }}
    END { if (tk!=1 || bad) exit 1 }
' "$vdb/USE"
# The reviewed recipe has direct dependencies and one positive USE
# conditional. Reject alternatives, blockers and similarly named atoms.
awk '
    { for (i=1; i<=NF; i++) {
        if ($i==">=dev-lang/tcl-8.6") tcl++
        if ($i==">=dev-lang/tk-8.6") tk++
        if ($i=="dev-libs/openssl:0/3") crypto++
        if ($i=="||" || $i=="^^" || $i=="??" || $i ~ /^!/ ||
            ($i ~ /\?$/ && $i!="tk?")) bad=1
    }}
    END { if (tcl!=1 || tk!=1 || crypto!=1 || bad) exit 1 }
' "$vdb/RDEPEND"
echo 'PASS: installed Gentoo local GUI USE flag and mandatory Tcl/Tk/OpenSSL 3 dependencies'
