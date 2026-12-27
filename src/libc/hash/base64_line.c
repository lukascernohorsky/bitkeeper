/* SPDX-License-Identifier: Apache-2.0 */
#include "../../digestfmt.h"
#include <string.h>
#include <limits.h>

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

int
bk_base64_decode_formatted_line(const char *text, size_t len, unsigned char *out,
    size_t outlen)
{
    char canonical[BK_BASE64_CLI_LINE_SIZE];
    unsigned char decoded[BK_BASE64_CLI_LINE_SIZE / 4 * 3];
    size_t i, n = 0, used = 0;
    int count;

    if (!text || !out) return -1;
    if (len && text[len-1] == '\n') {
        --len;
        if (len && text[len-1] == '\r') --len;
    }
    for (i = 0; i < len; ++i) {
        /* Ordinary text transfers may retain ASCII carriage returns or
         * page/vertical formatting in a logical input line. These were
         * ignored by the former provider. Do not ignore other characters. */
        if (text[i] == ' ' || text[i] == '\t' || text[i] == '\r' ||
            text[i] == '\v' || text[i] == '\f') continue;
        if (n == sizeof(canonical) - 1) return -1;
        canonical[n++] = text[i];
    }
    /* Historical ordinary unpadded input can have two or three final
     * symbols. Add only the omitted terminal padding, leaving canonical
     * bit validation to the existing decoder. Other legacy layouts
     * (including partial or embedded padding) use bk_base64_legacy. */
    if (n % 4) {
        if (n % 4 == 1 || memchr(canonical, '=', n)) return -1;
        while (n % 4) canonical[n++] = '=';
    }
    /* Reuse the canonical 64-column decoder on complete groups. Only
     * the final group of the full line may contain padding. */
    for (i = 0; i < n; ) {
        size_t width = n - i;
        if (width > BK_BASE64_LINE_SIZE - 1) width = BK_BASE64_LINE_SIZE - 1;
        if (i + width < n && memchr(canonical + i, '=', width)) return -1;
        count = bk_base64_decode_line(canonical + i, width,
            decoded + used, sizeof(decoded) - used);
        if (count < 0) return -1;
        used += (size_t)count;
        i += width;
    }
    if (used > outlen) return -1;
    memcpy(out, decoded, used);
    return (int)used;
}

/* Match the 1.18.2 relaxed reader: ignore separators and padding,
 * accept incomplete final groups of two or three symbols. */
int
bk_base64_legacy(const char *text, size_t len, unsigned char *out, size_t capacity)
{
    size_t i, n = 0;
    unsigned bits = 0, pending = 0;
    if (!text || !out) return -1;
    for (i = 0; i < len; ++i) {
        int digit = base64_value((unsigned char)text[i]);
        if (digit < 0) continue;
        pending = (pending << 6) | (unsigned)digit;
        bits += 6;
        if (bits >= 8) {
            if (n == capacity || n == INT_MAX) return -1;
            bits -= 8;
            out[n++] = (unsigned char)(pending >> bits);
        }
    }
    return bits == 6 ? -1 : (int)n;
}
