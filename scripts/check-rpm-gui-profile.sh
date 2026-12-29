#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Validate actual RPM query metadata without executing package contents.
set -eu
[ "$#" -eq 2 ] || { echo "usage: $0 RELEASE REQUIREMENTS" >&2; exit 2; }
release=$1
requires=$2
case "$release" in
    1.nogui*) echo 'CLI-only RPM is not a GUI package' >&2; exit 1;;
    1|1.*) ;;
    *) echo 'Unexpected GUI RPM release' >&2; exit 1;;
esac
[ -f "$requires" ] && [ -s "$requires" ] && [ ! -L "$requires" ] || exit 1
# The spec requires both explicitly. A library capability, optional/rich
# dependency, or a substring of a different package is not sufficient.
for runtime in tcl tk; do
    if ! LC_ALL=C grep -Fxq "$runtime >= 8.6" "$requires"; then
        printf 'Missing mandatory RPM dependency: %s >= 8.6\n' "$runtime" >&2
        exit 1
    fi
done
printf 'PASS: default GUI RPM release and mandatory Tcl/Tk dependencies\n'
