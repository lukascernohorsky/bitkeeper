#!/bin/sh
# A private archive is only reusable with the toolchain that built it.
set -eu
cc=${CC:-cc}
printf '%s\n' "cc=$cc" "target=$($cc -dumpmachine)" "ar=${AR:-ar}" \
    "ranlib=${RANLIB:-ranlib}" "cflags=${CFLAGS:-}" "cppflags=${CPPFLAGS:-}" \
    "ldflags=${LDFLAGS:-}" "build=${BK_DEP_BUILD:-}" "host=${BK_DEP_HOST:-}"
$cc --version
