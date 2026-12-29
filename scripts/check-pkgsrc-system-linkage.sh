#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Compile/link exact selected system dependency APIs via production mkconf.
# This is an offline prerequisite, not a BitKeeper build or installed test.
set -eu
export LC_ALL=C
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
sh "$root/scripts/check-freebsd-test-release.sh" --if-freebsd
test "$#" -eq 0 || { echo "usage: $0 (use trusted native PATH and pkg-config search paths)" >&2; exit 2; }
work=$(mktemp -d)
trap 'rm -rf "$work"' 0
trap 'exit 1' HUP INT TERM
fail() { printf '%s\n' "pkgsrc system linkage: $*" >&2; exit 1; }
path_for() {
    command_path=$(command -v "$1") || fail "missing executable $1"
    case "$command_path" in /*) ;; *) fail "non-absolute executable for $1";; esac
    test -f "$command_path" && test -x "$command_path" || fail "not an executable file: $command_path"
    case "$command_path" in *' '*|*"$(printf '\t')"*|*'
'*) fail "unsupported whitespace in executable path for $1";; esac
    printf '%s\n' "$command_path"
}
one_line() {
    case "$1" in *"$(printf '\t')"*|*'
'*) return 1;; esac
}
cc_cmd=$(path_for cc)
pkg_cmd=$(path_for pkg-config)
os=$(uname -s) || fail "cannot identify host OS"
test -n "$os" || fail "empty host OS"
mkdir "$work/src"
# Query the actual selected metadata. An explicit linker flag is required
# so production mkconf does not fall back to a different -l search when
# the selected pkg-config metadata is wrong or incomplete.
metadata() {
    module=$1
    "$pkg_cmd" --exists "$module" || fail "missing pkg-config module $module"
    version=$("$pkg_cmd" --modversion "$module") || fail "cannot read version for $module"
    cf=$("$pkg_cmd" --cflags "$module") || fail "cannot read compiler flags for $module"
    lf=$("$pkg_cmd" --libs "$module") || fail "cannot read linker flags for $module"
    test -n "$version" && one_line "$version" && one_line "$cf" && one_line "$lf" ||
        fail "invalid multiline metadata or version for $module"
    case "$lf" in ''|*[![:space:]]*) ;; *) fail "empty linker flags for $module";; esac
    test -n "$lf" || fail "empty linker flags for $module"
    printf '%s\t%s\t%s\t%s\n' "$module" "$version" "$cf" "$lf" >> "$work/inventory"
}
if [ "$os" = FreeBSD ]; then
    # Match the existing production decision: FreeBSD base OpenSSL
    # may have no libcrypto.pc. mkconf checks its exact 3.x header and
    # native API using -lcrypto. This does not claim pkgsrc ownership.
    crypto_cf=
    crypto_lf=-lcrypto
    printf '%s\t%s\t%s\t%s\n' 'libcrypto' 'base (OpenSSL 3.x header check)' "$crypto_cf" "$crypto_lf" > "$work/inventory"
else
    "$pkg_cmd" --exists 'libcrypto >= 3.0' 'libcrypto < 4' ||
        fail "system OpenSSL 3.x pkg-config module required"
    metadata libcrypto
    crypto_cf=$cf
    crypto_lf=$lf
fi
metadata libpcre2-8
PCRE_CPPFLAGS=$cf PCRE_LDFLAGS=$lf
metadata liblz4
LZ4_CPPFLAGS=$cf LZ4_LDFLAGS=$lf
metadata zlib
ZLIB_CPPFLAGS=$cf ZLIB_LDFLAGS=$lf

# Work in a fresh directory, without conf.mk.local or ../build/config.env.
# No bundled fallback or target execution, and no caller-provided compiler
# override. Use the same strict C17 compiler selected in bootstrap checks.
(
    cd "$work/src"
    unset BK_STATIC BK_SYSTEM_LIBS BK_VERBOSE_BUILD
    export PCRE_CPPFLAGS PCRE_LDFLAGS LZ4_CPPFLAGS LZ4_LDFLAGS ZLIB_CPPFLAGS ZLIB_LDFLAGS
    BK_CONFIGURE=1 BK_BUILD_MISSING=0 DEPS_MODE=system LEGACY_DIGEST_MODE=libcrypto \
        PCRE_MODE=system LZ4_MODE=system ZLIB_MODE=system BK_TARGET_OS="$os" \
        CC="$cc_cmd" LD="$cc_cmd" RANLIB=ranlib PKG_CONFIG="$pkg_cmd" \
        CPPFLAGS= CFLAGS='-std=c17 -Wall -Wextra -Wpedantic -Werror' LDFLAGS= \
        sh "$root/src/mkconf.sh"
) > "$work/config.mk" 2> "$work/config.log" || {
    cat "$work/config.log" >&2
    fail "production system dependency compile/link failed"
}
# The emitted make fragment is data, never sourced or evaluated. Ensure
# the exact selected flags and ownership decisions survived configuration.
check_field() {
    field=$1; expected=$2
    count=$(grep -c "^$field=" "$work/config.mk") || fail "missing configuration field $field"
    test "$count" = 1 && grep -Fx "$field=$expected" "$work/config.mk" >/dev/null ||
        fail "unexpected or duplicate configuration field $field"
}
check_field LEGACY_DIGEST_PROVIDER libcrypto
check_field LEGACY_DIGEST_CPPFLAGS "$crypto_cf"
check_field LEGACY_DIGEST_LDFLAGS "$crypto_lf"
check_field PCRE_SYSTEM 1
check_field PCRE_ORIGIN system
check_field PCRE_CPPFLAGS "$PCRE_CPPFLAGS"
check_field PCRE_LDFLAGS "$PCRE_LDFLAGS"
check_field LZ4_SYSTEM 1
check_field LZ4_ORIGIN system
check_field LZ4_CPPFLAGS "$LZ4_CPPFLAGS"
check_field LZ4_LDFLAGS "$LZ4_LDFLAGS"
check_field ZLIB_SYSTEM 1
check_field ZLIB_ORIGIN system
check_field ZLIB_CPPFLAGS "$ZLIB_CPPFLAGS"
check_field ZLIB_LDFLAGS "$ZLIB_LDFLAGS"
printf '%s\n' "SYSTEM_LINKAGE_HOST=$(uname -srm)" "CC=$cc_cmd" "PKG_CONFIG=$pkg_cmd" 'module	version	cflags	libs'
cat "$work/inventory"
printf '%s\n' 'BK_PKGSRC_SYSTEM_LINKAGE_OK'
