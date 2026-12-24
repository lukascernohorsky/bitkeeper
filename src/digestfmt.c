/* SPDX-License-Identifier: Apache-2.0 */
#include "digestfmt.h"

int
bk_digest_format(const unsigned char *digest, size_t len, int hex,
    char *out, size_t outlen)
{
    static const char digits[] = "0123456789abcdef";
    static const char alphabet[] =
        "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_-";
    size_t i, n, need;

    if (!out || !outlen) return -1;
    out[0] = '\0';
    if (!digest || (len != 16 && len != 20)) return -1;
    need = hex ? 2 * len : (len * 8 + 5) / 6;
    if (outlen <= need) return -1;
    n = 0;
    if (hex) {
        for (i = 0; i < len; ++i) {
            out[n++] = digits[digest[i] >> 4];
            out[n++] = digits[digest[i] & 15u];
        }
    } else {
        for (i = 0; i + 2 < len; i += 3) {
            unsigned a = digest[i], b = digest[i+1], c = digest[i+2];
            out[n++] = alphabet[a >> 2];
            out[n++] = alphabet[((a & 3u) << 4) | (b >> 4)];
            out[n++] = alphabet[((b & 15u) << 2) | (c >> 6)];
            out[n++] = alphabet[c & 63u];
        }
        if (i < len) {
            unsigned a = digest[i];
            unsigned b = i+1 < len ? digest[i+1] : 0;
            out[n++] = alphabet[a >> 2];
            out[n++] = alphabet[((a & 3u) << 4) | (b >> 4)];
            if (i+1 < len) out[n++] = alphabet[(b & 15u) << 2];
        }
    }
    out[n] = '\0';
    return 0;
}

int
bk_base64_line(const unsigned char *data, size_t len, char *out, size_t outlen)
{
    static const char alphabet[] =
        "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";
    size_t i, n = 0;

    if (!out || !outlen) return -1;
    out[0] = '\0';
    if ((!data && len) || len > BK_BASE64_LINE_INPUT) return -1;
    if (outlen <= 4 * ((len + 2) / 3)) return -1;
    for (i = 0; i < len; i += 3) {
        unsigned a = data[i];
        unsigned b = i+1 < len ? data[i+1] : 0;
        unsigned c = i+2 < len ? data[i+2] : 0;
        out[n++] = alphabet[a >> 2];
        out[n++] = alphabet[((a & 3u) << 4) | (b >> 4)];
        out[n++] = i+1 < len ? alphabet[((b & 15u) << 2) | (c >> 6)] : '=';
        out[n++] = i+2 < len ? alphabet[c & 63u] : '=';
    }
    out[n] = '\0';
    return (int)n;
}
