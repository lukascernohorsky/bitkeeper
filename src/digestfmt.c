/* SPDX-License-Identifier: Apache-2.0 */
#include "digestfmt.h"
#include <string.h>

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

static int
base64_value(unsigned char c)
{
    if (c >= 'A' && c <= 'Z') return c - 'A';
    if (c >= 'a' && c <= 'z') return c - 'a' + 26;
    if (c >= '0' && c <= '9') return c - '0' + 52;
    if (c == '+') return 62;
    if (c == '/') return 63;
    return -1;
}

int
bk_base64_decode_line(const char *text, size_t len, unsigned char *out,
    size_t outlen)
{
    unsigned char data[BK_BASE64_LINE_INPUT] = {0};
    char canonical[BK_BASE64_LINE_SIZE];
    size_t i, n = 0;

    if (!text || !out || len >= BK_BASE64_LINE_SIZE || len % 4) return -1;
    for (i = 0; i < len; i += 4) {
        int a = base64_value((unsigned char)text[i]);
        int b = base64_value((unsigned char)text[i+1]);
        int c = text[i+2] == '=' ? 0 : base64_value((unsigned char)text[i+2]);
        int d = text[i+3] == '=' ? 0 : base64_value((unsigned char)text[i+3]);
        if (a < 0 || b < 0 || c < 0 || d < 0) return -1;
        data[n++] = (unsigned char)((a << 2) | (b >> 4));
        if (text[i+2] != '=') data[n++] = (unsigned char)((b << 4) | (c >> 2));
        if (text[i+3] != '=') data[n++] = (unsigned char)((c << 6) | d);
    }
    /* Only take the native path when the line is exactly one our encoder
     * could produce. Leave all other inputs to the compatibility path. */
    if (bk_base64_line(data, n, canonical, sizeof(canonical)) != (int)len ||
        memcmp(canonical, text, len) || n > outlen) return -1;
    memcpy(out, data, n);
    return (int)n;
}
