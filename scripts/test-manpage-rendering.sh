#!/bin/sh
# Exercise the exact help generator and all published command pages with
# escape diagnostics enabled. Never suppress formatter warnings.
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
tcl=${BUILD_TCLSH:-${TCLSH:-tclsh}}
work=$(mktemp -d "${TMPDIR:-/tmp}/bk-manpage-rendering.XXXXXXXX")
trap 'rm -rf "$work"' EXIT HUP INT TERM
cd "$work"
printf '@VERS\nbk-7.3.3\n' > version
export BK_VERSION_FILE="$work/version" HELP_MACRO_FILE=bkver-macro HELP_INCLUDE="$root/man"
if ! "$tcl" "$root/man/man2help/man2help.tcl" -debug "$root/man/bk-macros" bk- \
    "$root"/man/man1/bk-*.1 > pages.stdout 2> pages.stderr; then
    cat pages.stderr >&2
    exit 1
fi
# The debug output identifies the input file when groff emits a warning.
if grep -qi 'warning:' pages.stderr; then
    cat pages.stderr >&2
    exit 1
fi
set -- "$root"/man/man1/bk-*.1
expected=$#
set -- *-1.fmt
test "$#" -eq "$expected"
for page do test -s "$page"; done
cat -- "$@" > helptxt2
if ! "$tcl" "$root/man/man2help/help2sum.tcl" helptxt2 > summaries.stdout 2> summaries.stderr; then
    cat summaries.stderr >&2
    exit 1
fi
test ! -s summaries.stderr || { cat summaries.stderr >&2; exit 1; }
for section in All Overview Common Repository GUI-tools File Nested Admin Compat Utility; do
    test -s "$section.done"
done
# Protect literal shell syntax and regex/documented backslash sequences.
grep -F -- '--begin=<script>' bk-changes-1.fmt >/dev/null
grep -F -- '-@<URL>' bk-alias-1.fmt >/dev/null
grep -F -- 'changes -r<revs> -nd:KEY: >' bk-send-1.fmt >/dev/null
grep -F -- '\<c>' bk-log-1.fmt >/dev/null
printf 'PASS: %s command pages and 10 summaries render without groff warnings\n' "$expected"
