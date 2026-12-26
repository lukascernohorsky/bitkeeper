/* SPDX-License-Identifier: Apache-2.0 */
#ifndef BK_LEGACY_DIGEST_H
#define BK_LEGACY_DIGEST_H
#include <stddef.h>

enum bk_legacy_digest_kind {
    BK_LEGACY_CONTENT_MD5,
    BK_LEGACY_CONTENT_SHA1
};

/* Streaming contexts are owned by the caller, including after final.
 * update/final return one on success. Final needs 20 bytes of output. */
typedef struct bk_digest_ctx bk_digest_ctx;
bk_digest_ctx *bk_digest_start(enum bk_legacy_digest_kind kind);
int bk_digest_update(bk_digest_ctx *ctx, const void *data, size_t len);
int bk_digest_final(bk_digest_ctx *ctx, unsigned char *out, unsigned int *len);
void bk_digest_free(bk_digest_ctx *ctx);

/* Historical content fingerprints only; not new authentication,
 * signatures, random generation or password hashing. Return 0 on success.
 * fd is consumed from its current position and remains owned by the caller.
 */
int bk_legacy_content_digest_bytes(enum bk_legacy_digest_kind kind,
    const void *data, size_t len, int hex, char *out, size_t outlen);
int bk_legacy_content_digest_fd(enum bk_legacy_digest_kind kind,
    int fd, int hex, char *out, size_t outlen);
#endif
