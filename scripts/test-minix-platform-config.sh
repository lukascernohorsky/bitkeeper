#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Compile/link-only host model using the actual system dependency probes.
# Requires a host C compiler and system OpenSSL 3, PCRE2, LZ4 and zlib.
# No target or BitKeeper executable is run. Native MINIX remains separate.
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' 0
trap 'exit 1' HUP INT TERM
mkdir "$work/src"
for os in Minix MINIX minix Linux; do
    (cd "$work/src"; BK_CONFIGURE=1 DEPS_MODE=system LEGACY_DIGEST_MODE=libcrypto \
        PCRE_MODE=system LZ4_MODE=system ZLIB_MODE=system BK_TARGET_OS="$os" \
        sh "$root/src/mkconf.sh") > "$work/$os.mk" 2> "$work/$os.err" || {
            cat "$work/$os.err" >&2; exit 1;
        }
    for line in LEGACY_DIGEST_PROVIDER=libcrypto PCRE_ORIGIN=system LZ4_ORIGIN=system ZLIB_ORIGIN=system; do
        grep -Fx "$line" "$work/$os.mk" >/dev/null
    done
    # The actual emitted compiler command, not a modeled compiler response.
    flags=$(sed -n 's/^CC=//p' "$work/$os.mk")
    count=$(printf '%s\n' "$flags" | awk '{n=0; for(i=1;i<=NF;i++) if($i=="-DNOPROC") n++; print n}')
    case "$os" in Linux) test "$count" = 0;; *) test "$count" = 1;; esac
    printf '%s\n' "PASS: host-model $os actual dependency compile/link, NOPROC=$count"
done
