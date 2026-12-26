/* SPDX-License-Identifier: Apache-2.0 */
#include "legacy_digest.h"
#include "digestfmt.h"
#include <errno.h>
#include <stdlib.h>
#include <limits.h>
#ifdef _WIN32
#include <windows.h>
#include <bcrypt.h>
#include <io.h>
#else
#include <openssl/evp.h>
#include <unistd.h>
#endif

struct bk_digest_ctx {
#ifdef _WIN32
    BCRYPT_ALG_HANDLE alg;
    BCRYPT_HASH_HANDLE hash;
#else
    EVP_MD_CTX *hash;
#endif
    unsigned int length;
};

void
bk_digest_free(bk_digest_ctx *ctx)
{
    if (!ctx) return;
#ifdef _WIN32
    if (ctx->hash) BCryptDestroyHash(ctx->hash);
    if (ctx->alg) BCryptCloseAlgorithmProvider(ctx->alg, 0);
#else
    EVP_MD_CTX_free(ctx->hash);
#endif
    free(ctx);
}

bk_digest_ctx *
bk_digest_start(enum bk_legacy_digest_kind kind)
{
    bk_digest_ctx *ctx;
    if (kind != BK_LEGACY_CONTENT_MD5 && kind != BK_LEGACY_CONTENT_SHA1)
        return NULL;
    ctx = calloc(1, sizeof(*ctx));
    if (!ctx) return NULL;
    ctx->length = kind == BK_LEGACY_CONTENT_MD5 ? 16u : 20u;
#ifdef _WIN32
    if (BCryptOpenAlgorithmProvider(&ctx->alg,
            kind == BK_LEGACY_CONTENT_MD5 ? BCRYPT_MD5_ALGORITHM :
            BCRYPT_SHA1_ALGORITHM, NULL, 0) < 0 ||
        BCryptCreateHash(ctx->alg, &ctx->hash, NULL, 0, NULL, 0, 0) < 0) {
#else
    ctx->hash = EVP_MD_CTX_new();
    if (!ctx->hash || EVP_DigestInit_ex(ctx->hash,
            kind == BK_LEGACY_CONTENT_MD5 ? EVP_md5() : EVP_sha1(), NULL) != 1) {
#endif
        bk_digest_free(ctx);
        return NULL;
    }
    return ctx;
}

int
bk_digest_update(bk_digest_ctx *ctx, const void *data, size_t len)
{
    if (!ctx || (!data && len)) return 0;
#ifdef _WIN32
    const unsigned char *p = data;
    while (len) {
        ULONG chunk = len > ULONG_MAX ? ULONG_MAX : (ULONG)len;
        if (BCryptHashData(ctx->hash, (PUCHAR)p, chunk, 0) < 0) return 0;
        len -= chunk;
        p += chunk;
    }
    return 1;
#else
    return !len || EVP_DigestUpdate(ctx->hash, data, len) == 1;
#endif
}

int
bk_digest_final(bk_digest_ctx *ctx, unsigned char *out, unsigned int *len)
{
    if (!ctx || !out || !len) return 0;
#ifdef _WIN32
    *len = ctx->length;
    return BCryptFinishHash(ctx->hash, out, *len, 0) >= 0;
#else
    return EVP_DigestFinal_ex(ctx->hash, out, len) == 1 && *len == ctx->length;
#endif
}

static int
digest_finish(bk_digest_ctx *ctx, enum bk_legacy_digest_kind kind,
    int hex, char *out, size_t outlen)
{
    unsigned char raw[20];
    unsigned int len = 0;
    unsigned int expected = kind == BK_LEGACY_CONTENT_MD5 ? 16u : 20u;

    if (bk_digest_final(ctx, raw, &len) != 1 || len != expected)
        return -1;
    return bk_digest_format(raw, len, hex, out, outlen);
}

int
bk_legacy_content_digest_bytes(enum bk_legacy_digest_kind kind,
    const void *data, size_t len, int hex, char *out, size_t outlen)
{
    bk_digest_ctx *ctx;
    int rc = -1;

    if (!out || !outlen) return -1;
    out[0] = '\0';
    if (!data && len) return -1;
    ctx = bk_digest_start(kind);
    if (!ctx) return -1;
    if (!len || bk_digest_update(ctx, data, len) == 1)
        rc = digest_finish(ctx, kind, hex, out, outlen);
    bk_digest_free(ctx);
    return rc;
}

int
bk_legacy_content_digest_fd(enum bk_legacy_digest_kind kind,
    int fd, int hex, char *out, size_t outlen)
{
    unsigned char buf[8192];
    bk_digest_ctx *ctx;
    int n;
    int rc = -1;

    if (!out || !outlen) return -1;
    out[0] = '\0';
    ctx = bk_digest_start(kind);
    if (!ctx) return -1;
    for (;;) {
#ifdef _WIN32
        n = _read(fd, buf, sizeof(buf));
#else
        n = (int)read(fd, buf, sizeof(buf));
#endif
        if (n < 0 && errno == EINTR) continue;
        if (n < 0) break;
        if (!n) {
            rc = digest_finish(ctx, kind, hex, out, outlen);
            break;
        }
        if (bk_digest_update(ctx, buf, (size_t)n) != 1) break;
    }
    bk_digest_free(ctx);
    return rc;
}
