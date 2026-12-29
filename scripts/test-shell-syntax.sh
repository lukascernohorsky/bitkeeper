#!/bin/sh
# Normal local fixture files only; no code in these files is executed.
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
checker="$root/scripts/check-shell-syntax.sh"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' 0
trap 'exit 1' HUP INT TERM
mkdir "$tmp/posix only"
printf '#!/bin/sh\ncase x in x) :;; esac\n' > "$tmp/sh-valid"
printf '#!/bin/sh\nif :; then\n' > "$tmp/sh-invalid"
printf '#!/usr/bin/env bash\nitems=(one two)\n[[ ${#items[@]} -eq 2 ]]\n' > "$tmp/bash-valid"
printf '#!/bin/bash\nitems=(one two\n' > "$tmp/bash-invalid"
printf '#!/usr/bin/env unknown\n:\n' > "$tmp/unsupported"
sh "$checker" "$tmp/sh-valid"
for file in sh-invalid unsupported missing; do
    if sh "$checker" "$tmp/$file" > "$tmp/log" 2>&1; then
        echo "Unexpected acceptance of $file" >&2; exit 1
    fi
done
if command -v bash >/dev/null 2>&1; then
    BK_REQUIRE_BASH_SYNTAX=yes sh "$checker" "$tmp/bash-valid"
    if BK_REQUIRE_BASH_SYNTAX=yes sh "$checker" "$tmp/bash-invalid" > "$tmp/log" 2>&1; then
        echo 'Malformed Bash source accepted' >&2; exit 1
    fi
    # Reproduce the original Debian/Ubuntu failure: POSIX sh is not
    # the parser for a Bash array. This also works when /bin/sh is Bash.
    if command -v dash >/dev/null 2>&1; then
        if dash -n "$tmp/bash-valid" > "$tmp/log" 2>&1; then exit 1; fi
    fi
else
    echo 'Bash-only actual syntax fixture not qualified on this host'
fi
# Model a portable host with only sh available, not a missing mandatory
# Bash test on a host that requested strict Bash qualification.
shcmd=$(command -v sh)
case "$shcmd" in /*) ;; *) echo 'Cannot resolve sh' >&2; exit 1 ;; esac
ln -s "$shcmd" "$tmp/posix only/sh"
PATH="$tmp/posix only" BK_REQUIRE_BASH_SYNTAX=no "$shcmd" "$checker" "$tmp/sh-valid" "$tmp/bash-valid" > "$tmp/log" 2>&1
grep -Fq 'NOT QUALIFIED: Bash-only syntax' "$tmp/log"
if PATH="$tmp/posix only" BK_REQUIRE_BASH_SYNTAX=yes "$shcmd" "$checker" "$tmp/bash-valid" > "$tmp/log" 2>&1; then
    echo 'Required Bash qualification silently omitted' >&2; exit 1
fi
grep -Fq 'Bash is required to qualify syntax' "$tmp/log"
echo 'PASS: correct shell syntax, malformed/unknown source and explicit missing-Bash qualification'
