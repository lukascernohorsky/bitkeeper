#!/bin/sh
# Qualify actual separately built and installed native provider variants.
set -eu
[ "$#" -eq 5 ] || {
    echo 'usage: test-native-object-provider.sh SOURCE DEFAULT_OBJ EVP_OBJ DEFAULT_INSTALLED_BK EVP_INSTALLED_BK' >&2
    exit 2
}
root=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd -P)
source=$1
default=$2
evp=$3
test ! -e "$source/src/conf.mk" && test ! -e "$source/src/bk"
grep -Eq '^LEGACY_DIGEST_PROVIDER[[:space:]]*=[[:space:]]*tomcrypt$' "$default/src/conf.mk"
grep -Eq '^LEGACY_DIGEST_PROVIDER[[:space:]]*=[[:space:]]*libcrypto$' "$evp/src/conf.mk"
test ! -e "$default/src/legacy_digest.o"
test -f "$evp/src/legacy_digest.o"
sh "$root/scripts/smoke-installed.sh" "$4" cli-only
sh "$root/scripts/smoke-installed.sh" "$5" cli-only
sh "$root/scripts/test-legacy-digest-provider.sh" "$default/src/bk" "$evp/src/bk"
sh "$root/scripts/test-rootid-provider-compat.sh" "$default/src/bk" "$evp/src/bk"
test ! -e "$source/src/conf.mk" && test ! -e "$source/src/bk"
echo 'PASS: separate native object directories, installed CLI and cross-provider repository compatibility'
