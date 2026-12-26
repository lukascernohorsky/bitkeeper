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
    unsigned char digest[BK_BASE64_LINE_INPUT] = {0};
    char out[BK_BASE64_LINE_SIZE];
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
        CHECK(bk_base64_line(NULL, 0, out, sizeof(out)) == 0 && !out[0]);
        CHECK(bk_base64_line((const unsigned char *)"f", 1, out, 5) == 4);
        CHECK(!strcmp(out, "Zg=="));
        CHECK(bk_base64_line((const unsigned char *)"fo", 2, out, 5) == 4);
        CHECK(!strcmp(out, "Zm8="));
        CHECK(bk_base64_line((const unsigned char *)"foo", 3, out, 5) == 4);
        CHECK(!strcmp(out, "Zm9v"));
        CHECK(bk_base64_line(digest, 48, out, 65) == 64 && strlen(out) == 64);
        CHECK(bk_base64_line(digest, 48, out, 64) == -1 && !out[0]);
        CHECK(bk_base64_decode_line("Zg==", 4, digest, sizeof(digest)) == 1 && digest[0] == 'f');
        CHECK(bk_base64_decode_line("Zm8=", 4, digest, sizeof(digest)) == 2 && !memcmp(digest, "fo", 2));
        CHECK(bk_base64_decode_line("Zm9v", 4, digest, sizeof(digest)) == 3 && !memcmp(digest, "foo", 3));
        CHECK(bk_base64_legacy("Z=m!9v", 6, digest, sizeof(digest)) == 3 &&
            !memcmp(digest, "foo", 3));
        CHECK(bk_base64_legacy("Zg=", 3, digest, sizeof(digest)) == 1 && digest[0] == 'f');
        CHECK(bk_base64_legacy("Z", 1, digest, sizeof(digest)) == -1);
        CHECK(bk_base64_legacy("Zm9v", 4, digest, 2) == -1);
        CHECK(bk_base64_decode_formatted_line(" Z m 9 v \n", 10, digest, sizeof(digest)) == 3 && !memcmp(digest, "foo", 3));
        CHECK(bk_base64_decode_formatted_line("\tZ\tm9\tv\r\n", 9, digest, sizeof(digest)) == 3 && !memcmp(digest, "foo", 3));
        CHECK(bk_base64_decode_formatted_line(" \t\r\n", 4, digest, sizeof(digest)) == 0);
        CHECK(bk_base64_decode_formatted_line("Zm9v", 4, digest, sizeof(digest)) == 3 && !memcmp(digest, "foo", 3));
        CHECK(bk_base64_decode_formatted_line("Zm9v\n", 5, digest, 2) == -1 && !memcmp(digest, "foo", 3));
        CHECK(bk_base64_decode_formatted_line("Zg", 2, digest, sizeof(digest)) == 1 && digest[0] == 'f');
        CHECK(bk_base64_decode_formatted_line("Z m 8\n", 6, digest, sizeof(digest)) == 2 && !memcmp(digest, "fo", 2));
        CHECK(bk_base64_decode_formatted_line("Zm8", 3, digest, 1) == -1 && !memcmp(digest, "fo", 2));
        CHECK(bk_base64_decode_formatted_line("Z\rm9v", 5, digest, sizeof(digest)) == 3 && !memcmp(digest, "foo", 3));
        CHECK(bk_base64_decode_formatted_line("Zm9v\r", 5, digest, sizeof(digest)) == 3 && !memcmp(digest, "foo", 3));
        CHECK(bk_base64_decode_formatted_line("Z\vm9v", 5, digest, sizeof(digest)) == 3 && !memcmp(digest, "foo", 3));
        CHECK(bk_base64_decode_formatted_line("Z\fm9v", 5, digest, sizeof(digest)) == 3 && !memcmp(digest, "foo", 3));
        CHECK(bk_base64_decode_formatted_line("Z\r m\v9\fv\t\r\n", 11, digest, sizeof(digest)) == 3 && !memcmp(digest, "foo", 3));
        CHECK(bk_base64_decode_formatted_line("Z\r m\v8\f", 7, digest, sizeof(digest)) == 2 && !memcmp(digest, "fo", 2));
        /* Ordinary wider lines: two full chunks, and a final padded
         * group; also the widest complete line the CLI reads. */
        {
            char wide[BK_BASE64_CLI_LINE_SIZE];
            unsigned char decoded[BK_BASE64_CLI_LINE_SIZE / 4 * 3];
            size_t groups = (sizeof(wide) - 1) / 4;
            for (i = 0; i < groups; ++i) memcpy(wide + 4*i, "Zm9v", 4);
            CHECK(bk_base64_decode_formatted_line(wide, 128, decoded, sizeof(decoded)) == 96);
            for (i = 0; i < 32; ++i) CHECK(!memcmp(decoded + 3*i, "foo", 3));
            memcpy(wide + 128, "Zg==", 4);
            CHECK(bk_base64_decode_formatted_line(wide, 132, decoded, sizeof(decoded)) == 97);
            CHECK(decoded[96] == 'f');
            CHECK(bk_base64_decode_formatted_line(wide, 130, decoded, sizeof(decoded)) == 97);
            CHECK(decoded[96] == 'f');
            memcpy(wide + 128, "Zm9v", 4);
            CHECK(bk_base64_decode_formatted_line(wide, 4*groups, decoded, sizeof(decoded)) == (int)(3*groups));
            for (i = 0; i < groups; ++i) CHECK(!memcmp(decoded + 3*i, "foo", 3));
            CHECK(bk_base64_decode_formatted_line(wide, 4*groups, decoded, 3*groups-1) == -1);
            for (i = 0; i < groups; ++i) CHECK(!memcmp(decoded + 3*i, "foo", 3));
            memcpy(wide + 4*groups, "Zm8", 3);
            CHECK(bk_base64_decode_formatted_line(wide, 4*groups+3,
                decoded, sizeof(decoded)) == (int)(3*groups+2));
            CHECK(!memcmp(decoded + 3*groups, "fo", 2));
        }
        return 0;
    }
    CHECK(argc == 3);
    if (!strcmp(argv[1], "decode")) {
        int decoded = bk_base64_decode_line(argv[2], strlen(argv[2]), digest, sizeof(digest));
        CHECK(decoded >= 0);
        for (i = 0; i < (size_t)decoded; ++i) printf("%02x", (unsigned)digest[i]);
        putchar('\n');
        return 0;
    }
    CHECK(!strcmp(argv[1], "hex") || !strcmp(argv[1], "bk64") ||
        !strcmp(argv[1], "base64"));
    len = strlen(argv[2]);
    if (!strcmp(argv[1], "base64")) {
        CHECK(len <= 2 * BK_BASE64_LINE_INPUT && !(len % 2));
    } else {
        CHECK(len == 32 || len == 40);
    }
    len /= 2;
    for (i = 0; i < len; ++i) {
        int a = nibble(argv[2][2*i]), b = nibble(argv[2][2*i+1]);
        CHECK(a >= 0 && b >= 0);
        digest[i] = (unsigned char)((a << 4) | b);
    }
    if (!strcmp(argv[1], "base64")) {
        CHECK(bk_base64_line(digest, len, out, sizeof(out)) == (int)(4*((len+2)/3)));
    } else {
        CHECK(!bk_digest_format(digest, len, !strcmp(argv[1], "hex"), out, sizeof(out)));
    }
    puts(out);
    return 0;
}
