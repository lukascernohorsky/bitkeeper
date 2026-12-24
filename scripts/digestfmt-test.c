/* SPDX-License-Identifier: Apache-2.0 */
#include "digestfmt.h"
#include <stdio.h>
#include <string.h>

static int
nibble(char c)
{
    if (c >= '0' && c <= '9') return c - '0';
    if (c >= 'a' && c <= 'f') return c - 'a' + 10;
    return -1;
}

#define CHECK(c) do { if (!(c)) { fprintf(stderr, "line %d: %s\n", __LINE__, #c); return 1; } } while (0)
int
main(int argc, char **argv)
{
    unsigned char digest[20] = {0};
    char out[BK_DIGEST_TEXT_SIZE];
    size_t i, len;

    if (argc == 2 && !strcmp(argv[1], "--interface")) {
        CHECK(!bk_digest_format(digest, 16, 1, out, 33));
        CHECK(strlen(out) == 32);
        CHECK(bk_digest_format(digest, 16, 1, out, 32) == -1 && !out[0]);
        CHECK(!bk_digest_format(digest, 20, 1, out, 41));
        CHECK(strlen(out) == 40);
        CHECK(bk_digest_format(digest, 20, 1, out, 40) == -1 && !out[0]);
        CHECK(!bk_digest_format(digest, 16, 0, out, 23));
        CHECK(strlen(out) == 22);
        CHECK(bk_digest_format(digest, 16, 0, out, 22) == -1 && !out[0]);
        CHECK(!bk_digest_format(digest, 20, 0, out, 28));
        CHECK(strlen(out) == 27);
        CHECK(bk_digest_format(digest, 20, 0, out, 27) == -1 && !out[0]);
        CHECK(bk_digest_format(digest, 17, 0, out, sizeof(out)) == -1 && !out[0]);
        CHECK(bk_digest_format(NULL, 16, 0, out, sizeof(out)) == -1 && !out[0]);
        CHECK(bk_digest_format(digest, 16, 0, NULL, 0) == -1);
        CHECK(bk_digest_format(digest, 16, 0, out, 0) == -1);
        return 0;
    }
    CHECK(argc == 3);
    CHECK(!strcmp(argv[1], "hex") || !strcmp(argv[1], "bk64"));
    len = strlen(argv[2]);
    CHECK(len == 32 || len == 40);
    len /= 2;
    for (i = 0; i < len; ++i) {
        int a = nibble(argv[2][2*i]), b = nibble(argv[2][2*i+1]);
        CHECK(a >= 0 && b >= 0);
        digest[i] = (unsigned char)((a << 4) | b);
    }
    CHECK(!bk_digest_format(digest, len, !strcmp(argv[1], "hex"), out, sizeof(out)));
    puts(out);
    return 0;
}
