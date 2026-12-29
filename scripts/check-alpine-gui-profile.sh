#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Validate dependency metadata from apk info -R for the locally built APK.
set -eu
[ "$#" -eq 1 ] || exit 2
[ -f "$1" ] && [ -s "$1" ] && [ ! -L "$1" ] || exit 1
awk '
    / depends on:$/ { next }
    /^[[:space:]]*$/ { next }
    NF != 1 { bad=1; next }
    {
        if ($1=="tcl>=8.6") tcl++
        else if ($1 ~ /^tcl([<=>!]|$)/) bad=1
        if ($1=="tk>=8.6") tk++
        else if ($1 ~ /^tk([<=>!]|$)/) bad=1
        if ($1=="libcrypto3") crypto++
        else if ($1 ~ /^libcrypto[0-9]/) bad=1
        if ($1 ~ /^!/ || $1 ~ /[|]/) bad=1
    }
    END { if (tcl!=1 || tk!=1 || crypto!=1 || bad) exit 1 }
' "$1"
echo 'PASS: installed Alpine GUI Tcl/Tk >= 8.6 and OpenSSL 3 dependencies'
