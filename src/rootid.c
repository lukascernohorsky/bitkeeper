/*
 * Licensed under the Apache License, Version 2.0.
 */
#include "rootid.h"
#include <stdlib.h>
#include <string.h>

static int
hex_digit(unsigned char c)
{
    if (c >= '0' && c <= '9')
        return c - '0';
    if (c >= 'a' && c <= 'f')
        return c - 'a' + 10;
    if (c >= 'A' && c <= 'F')
        return c - 'A' + 10;
    return -1;
}

enum bk_rootid_status
bk_rootid_xor_base36(const char *a, const char *b, char *out, size_t outlen)
{
    static const char digits[] = "0123456789abcdefghijklmnopqrstuvwxyz";
    size_t alen, blen, n, i, start = 0, used = 0;
    unsigned char small[16];
    unsigned char *value;
    enum bk_rootid_status status = BK_ROOTID_ERROR;
    unsigned remainder, digit;

    if (!out || !outlen)
        return BK_ROOTID_ERROR;
    out[0] = 0;
    if (!a || !b || !*a || !*b)
        return BK_ROOTID_UNSUPPORTED;
    alen = strlen(a);
    blen = strlen(b);
    for (i = 0; i < alen; ++i)
        if (hex_digit((unsigned char)a[i]) < 0)
            return BK_ROOTID_UNSUPPORTED;
    for (i = 0; i < blen; ++i)
        if (hex_digit((unsigned char)b[i]) < 0)
            return BK_ROOTID_UNSUPPORTED;

    /* Validation precedes trimming: historical nonhex input still belongs
     * to the compatibility provider. Ordinary 64-bit identifiers fit a
     * fixed local array, even if a historical representation pads them. */
    while (alen > 1 && *a == '0') {
        ++a;
        --alen;
    }
    while (blen > 1 && *b == '0') {
        ++b;
        --blen;
    }
    /* One base-16 digit per byte; pad on the left independent of word size. */
    n = alen > blen ? alen : blen;
    if (n <= sizeof(small)) {
        value = small;
        memset(value, 0, n);
    } else {
        value = calloc(n, sizeof(*value));
        if (!value)
            return BK_ROOTID_ERROR;
    }
    for (i = 0; i < alen; ++i)
        value[n - alen + i] = (unsigned char)hex_digit((unsigned char)a[i]);
    for (i = 0; i < blen; ++i)
        value[n - blen + i] ^= (unsigned char)hex_digit((unsigned char)b[i]);

    /* Divide the non-negative base-16 number by 36, collecting remainders. */
    do {
        remainder = 0;
        for (i = start; i < n; ++i) {
            digit = remainder * 16u + value[i];
            value[i] = (unsigned char)(digit / 36u);
            remainder = digit % 36u;
        }
        while (start < n && value[start] == 0)
            ++start;
        if (used == outlen - 1)
            goto done;
        out[used++] = digits[remainder];
    } while (start < n);
    for (i = 0; i < used / 2; ++i) {
        char c = out[i];
        out[i] = out[used - 1 - i];
        out[used - 1 - i] = c;
    }
    out[used] = 0;
    status = BK_ROOTID_OK;
done:
    if (value != small)
        free(value);
    if (status != BK_ROOTID_OK)
        out[0] = 0;
    return status;
}
