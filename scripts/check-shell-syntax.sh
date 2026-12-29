#!/bin/sh
# Parse each source with the interpreter declared in its shebang.
# Gentoo/Arch recipe tests use Bash by design; the portable build
# does not gain a runtime dependency on Bash.
set -eu
case "${BK_REQUIRE_BASH_SYNTAX:-no}" in
    yes|no) ;;
    *) echo 'BK_REQUIRE_BASH_SYNTAX must be yes or no' >&2; exit 2 ;;
esac
test "$#" -gt 0 || { echo 'No shell sources specified' >&2; exit 2; }
for file do
    test -r "$file" || { echo "Unreadable shell source: $file" >&2; exit 1; }
    IFS= read -r header < "$file" || { echo "Missing shell shebang: $file" >&2; exit 1; }
    case "$header" in
      '#!/bin/sh'|'#!/usr/bin/env sh')
        sh -n "$file" ;;
      '#!/bin/bash'|'#!/usr/bin/env bash')
        if command -v bash >/dev/null 2>&1; then
            bash -n "$file"
        elif [ "${BK_REQUIRE_BASH_SYNTAX:-no}" = yes ]; then
            echo "Bash is required to qualify syntax: $file" >&2
            exit 1
        else
            printf '%s\n' "NOT QUALIFIED: Bash-only syntax (Bash not installed): $file" >&2
        fi ;;
      *) echo "Unsupported shell shebang: $file" >&2; exit 1 ;;
    esac
done
