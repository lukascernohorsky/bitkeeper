#!/bin/sh
# Native Linux/FreeBSD, explicitly built default and libcrypto CLI variants.
# No downloads, network, installed BitKeeper or optional provider activation.
set -eu
[ "$#" -eq 2 ] || {
    echo "usage: $0 PATH_TO_DEFAULT_BK PATH_TO_LIBCRYPTO_BK" >&2
    exit 2
}
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd -P)
resolve()
{
    dir=$(CDPATH= cd -- "$(dirname -- "$1")" && pwd -P)
    test "$(basename -- "$1")" = bk && test -x "$dir/bk" || return 1
    printf '%s/bk\n' "$dir"
}
reference=$(resolve "$1")
candidate=$(resolve "$2")
test "$reference" != "$candidate"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
trap 'exit 1' HUP INT TERM
# Check the actual binary, not just flags or an independent test reference.
# The frozen reference predates migration. Check the candidate separately.
readelf -d "$reference" > "$work/default.dynamic"
readelf -d "$candidate" > "$work/candidate.dynamic"
test -s "$work/default.dynamic"
test -s "$work/candidate.dynamic"
if grep -E 'NEEDED.*lib(tommath|tomcrypt|ssl)\.so' "$work/candidate.dynamic"; then
    exit 1
else
    test "$?" -eq 1
fi
if grep -E 'NEEDED[)[:space:]].*libcrypto\.so' "$work/default.dynamic"; then exit 1; fi
# FreeBSD's base libcrypto SONAME follows the OS ABI rather than Linux's
# OpenSSL major-version SONAME. The configure probe still requires 3.x.
case "$(uname -s)" in
    Linux) grep -E 'NEEDED[)[:space:]].*libcrypto\.so\.3(]|[[:space:]]|$)' "$work/candidate.dynamic";;
    FreeBSD) grep -E 'NEEDED[)[:space:]].*libcrypto\.so(\.[0-9]+)+(]|[[:space:]]|$)' "$work/candidate.dynamic";;
    *) echo "Unsupported native test host" >&2; exit 2;;
esac
nm "$candidate" > "$work/candidate.symbols"
if grep -E '[[:space:]](mp_init|mp_read_radix|mp_xor|register_hash|yarrow_desc)(@.*)?$' "$work/candidate.symbols"; then exit 1; fi
grep -E ' [Tt] bk_legacy_content_digest_bytes$' "$work/candidate.symbols"
grep -E ' [Tt] bk_legacy_content_digest_fd$' "$work/candidate.symbols"
case "${LEGACY_DIGEST_UBSAN:-0}" in
    0) set --;;
    1) set -- -fsanitize=undefined -fno-sanitize-recover=all;;
    *) echo "LEGACY_DIGEST_UBSAN must be 0 or 1" >&2; exit 2;;
esac
pc=${PKG_CONFIG:-pkg-config}
"${CC:-cc}" -std=c99 -O2 -Wall -Wextra -Werror -pedantic "$@" \
    $("$pc" --cflags libcrypto) -I"$root/src" \
    "$root/src/legacy_digest.c" "$root/src/digestfmt.c" \
    "$root/scripts/legacy-digest-interface.c" $("$pc" --libs libcrypto) -o "$work/interface"
(cd "$work"; ./interface)
sh "$root/scripts/test-legacy-crypto-reference.sh" "$reference"
sh "$root/scripts/test-legacy-crypto-reference.sh" "$candidate"
sh "$root/scripts/test-hashfile-base64-lines.sh" "$reference"
sh "$root/scripts/test-hashfile-base64-lines.sh" "$candidate"
sh "$root/scripts/test-repoid-base64-format.sh" "$reference"
sh "$root/scripts/test-repoid-base64-format.sh" "$candidate"
sh "$root/scripts/test-bam-digest-format.sh" "$reference"
sh "$root/scripts/test-bam-digest-format.sh" "$candidate"
sh "$root/scripts/test-fast-import-blob-sha1.sh" "$reference"
sh "$root/scripts/test-fast-import-blob-sha1.sh" "$candidate"
sh "$root/scripts/test-fanout-digest-format.sh" "$reference"
sh "$root/scripts/test-fanout-digest-format.sh" "$candidate"
sh "$root/scripts/test-revision-key-digest-format.sh" "$reference"
sh "$root/scripts/test-revision-key-digest-format.sh" "$candidate"
sh "$root/scripts/test-provider-repository-roundtrip.sh" "$reference" "$candidate"
printf '%s\n' 'PASS: different linked providers preserve the historical CLI outputs.'
