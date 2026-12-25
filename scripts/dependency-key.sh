#!/bin/sh
# A private archive is only reusable with the toolchain that built it.
set -eu
cc=${CC:-cc}
# Capture separately: printf would otherwise hide the compiler's failure
# when its argument is a command substitution.
target=$($cc -dumpmachine) || { echo "Cannot identify dependency compiler target: $cc" >&2; exit 1; }
[ -n "$target" ] || { echo "Empty dependency compiler target: $cc" >&2; exit 1; }
printf '%s\n' "cc=$cc" "target=$target" "ar=${AR:-ar}" \
    "ranlib=${RANLIB:-ranlib}" "cflags=${CFLAGS:-}" "cppflags=${CPPFLAGS:-}" \
    "ldflags=${LDFLAGS:-}" "build=${BK_DEP_BUILD:-}" "host=${BK_DEP_HOST:-}"
$cc --version
