/* SPDX-License-Identifier: Apache-2.0 */
/* Check actual APIs from three static archives and Windows CNG. */
#include <stdio.h>
#include <string.h>
#define PCRE2_CODE_UNIT_WIDTH 8
#define PCRE2_STATIC
#include <pcre2.h>
#include <windows.h>
#include <bcrypt.h>
#include <lz4.h>
#include <zlib.h>

#define CHECK(c) do { if (!(c)) { \
    fprintf(stderr, "Dependency probe failed at line %d: %s\n", __LINE__, #c); \
    return 1; \
} } while (0)

int main(void)
{
    static const char input[] = "abc";
    static const unsigned char expected_sha[32] = {
        0xba,0x78,0x16,0xbf,0x8f,0x01,0xcf,0xea,
        0x41,0x41,0x40,0xde,0x5d,0xae,0x22,0x23,
        0xb0,0x03,0x61,0xa3,0x96,0x17,0x7a,0x9c,
        0xb4,0x10,0xff,0x61,0xf2,0x00,0x15,0xad
    };
    unsigned char sha[32], zipped[64], unzipped[sizeof input];
    char lz[64], plain[sizeof input];
    BCRYPT_ALG_HANDLE alg = NULL;
    BCRYPT_HASH_HANDLE hash = NULL;
    int err, n;
    PCRE2_SIZE offset;
    pcre2_code *pattern;
    pcre2_match_data *match;
    uLongf zipped_len = sizeof zipped, plain_len = sizeof unzipped;

    CHECK(BCryptOpenAlgorithmProvider(&alg, BCRYPT_SHA256_ALGORITHM, NULL, 0) >= 0);
    CHECK(BCryptCreateHash(alg, &hash, NULL, 0, NULL, 0, 0) >= 0);
    CHECK(BCryptHashData(hash, (PUCHAR)input, 3, 0) >= 0);
    CHECK(BCryptFinishHash(hash, sha, sizeof sha, 0) >= 0);
    CHECK(BCryptDestroyHash(hash) >= 0);
    CHECK(BCryptCloseAlgorithmProvider(alg, 0) >= 0);
    CHECK(memcmp(sha, expected_sha, sizeof sha) == 0);

    pattern = pcre2_compile((PCRE2_SPTR)"^abc$", 5, 0, &err, &offset, NULL);
    CHECK(pattern != NULL);
    match = pcre2_match_data_create_from_pattern(pattern, NULL);
    CHECK(match != NULL);
    CHECK(pcre2_match(pattern, (PCRE2_SPTR)input, 3, 0, 0, match, NULL) == 1);
    pcre2_match_data_free(match);
    pcre2_code_free(pattern);

    n = LZ4_compress_default(input, lz, sizeof input, sizeof lz);
    CHECK(n > 0);
    CHECK(LZ4_decompress_safe(lz, plain, n, sizeof plain) == sizeof input);
    CHECK(memcmp(input, plain, sizeof input) == 0);
    CHECK(compress2(zipped, &zipped_len, (const Bytef *)input,
        sizeof input, Z_BEST_SPEED) == Z_OK);
    CHECK(uncompress(unzipped, &plain_len, zipped, zipped_len) == Z_OK);
    CHECK(plain_len == sizeof input);
    CHECK(memcmp(input, unzipped, sizeof input) == 0);
    puts("BK_WINDOWS_DEPS_OK");
    return 0;
}
