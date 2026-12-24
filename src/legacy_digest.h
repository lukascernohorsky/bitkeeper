/* SPDX-License-Identifier: Apache-2.0 */
#ifndef BK_LEGACY_DIGEST_H
#define BK_LEGACY_DIGEST_H
#include <stddef.h>

enum bk_legacy_digest_kind {
    BK_LEGACY_CONTENT_MD5,
    BK_LEGACY_CONTENT_SHA1
};

/* Historical content fingerprints only; not new authentication,
 * signatures, random generation or password hashing. Return 0 on success.
 * fd is consumed from its current position and remains owned by the caller.
 */
int bk_legacy_content_digest_bytes(enum bk_legacy_digest_kind kind,
    const void *data, size_t len, int hex, char *out, size_t outlen);
int bk_legacy_content_digest_fd(enum bk_legacy_digest_kind kind,
    int fd, int hex, char *out, size_t outlen);
#endif
