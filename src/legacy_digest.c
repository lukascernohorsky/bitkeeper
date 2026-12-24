/* SPDX-License-Identifier: Apache-2.0 */
#include "legacy_digest.h"
#include "digestfmt.h"
#include <errno.h>
#include <openssl/evp.h>
#include <unistd.h>

static EVP_MD_CTX *
digest_start(enum bk_legacy_digest_kind kind)
{
    const EVP_MD *md;
    EVP_MD_CTX *ctx;

    switch (kind) {
        case BK_LEGACY_CONTENT_MD5: md = EVP_md5(); break;
        case BK_LEGACY_CONTENT_SHA1: md = EVP_sha1(); break;
        default: return NULL;
    }
    ctx = EVP_MD_CTX_new();
    if (!ctx || !md || EVP_DigestInit_ex(ctx, md, NULL) != 1) {
        EVP_MD_CTX_free(ctx);
        return NULL;
    }
    return ctx;
}

static int
digest_finish(EVP_MD_CTX *ctx, enum bk_legacy_digest_kind kind,
    int hex, char *out, size_t outlen)
{
    unsigned char raw[EVP_MAX_MD_SIZE];
    unsigned int len = 0;
    unsigned int expected = kind == BK_LEGACY_CONTENT_MD5 ? 16u : 20u;

    if (EVP_DigestFinal_ex(ctx, raw, &len) != 1 || len != expected)
        return -1;
    return bk_digest_format(raw, len, hex, out, outlen);
}

int
bk_legacy_content_digest_bytes(enum bk_legacy_digest_kind kind,
    const void *data, size_t len, int hex, char *out, size_t outlen)
{
    EVP_MD_CTX *ctx;
    int rc = -1;

    if (!out || !outlen) return -1;
    out[0] = '\0';
    if (!data && len) return -1;
    ctx = digest_start(kind);
    if (!ctx) return -1;
    if (!len || EVP_DigestUpdate(ctx, data, len) == 1)
        rc = digest_finish(ctx, kind, hex, out, outlen);
    EVP_MD_CTX_free(ctx);
    return rc;
}

int
bk_legacy_content_digest_fd(enum bk_legacy_digest_kind kind,
    int fd, int hex, char *out, size_t outlen)
{
    unsigned char buf[8192];
    EVP_MD_CTX *ctx;
    ssize_t n;
    int rc = -1;

    if (!out || !outlen) return -1;
    out[0] = '\0';
    ctx = digest_start(kind);
    if (!ctx) return -1;
    for (;;) {
        n = read(fd, buf, sizeof(buf));
        if (n < 0 && errno == EINTR) continue;
        if (n < 0) break;
        if (!n) {
            rc = digest_finish(ctx, kind, hex, out, outlen);
            break;
        }
        if (EVP_DigestUpdate(ctx, buf, (size_t)n) != 1) break;
    }
    EVP_MD_CTX_free(ctx);
    return rc;
}
