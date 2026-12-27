/* SPDX-License-Identifier: Apache-2.0 */
/* Test-only system libcrypto reference for existing repository identifiers.
 * The legacy digests are NOT recommended for new security uses.
 */
#include <openssl/evp.h>
#include <stdio.h>
#include <string.h>

static int
standard_base64(void)
{
    unsigned char input[48], encoded[65];
    size_t n;

    while ((n = fread(input, 1, sizeof(input), stdin)) != 0) {
        int len = EVP_EncodeBlock(encoded, input, (int)n);
        if (len != (int)(4 * ((n + 2) / 3)) ||
            fwrite(encoded, 1, (size_t)len, stdout) != (size_t)len ||
            putchar('\n') == EOF)
            return 1;
    }
    return ferror(stdin) || fflush(stdout) == EOF;
}

static int
digest(const EVP_MD *md, int hex)
{
    EVP_MD_CTX *ctx = EVP_MD_CTX_new();
    unsigned char input[8192], raw[EVP_MAX_MD_SIZE];
    unsigned char encoded[4 * ((EVP_MAX_MD_SIZE + 2) / 3) + 1];
    unsigned len = 0;
    size_t n;
    int rc = 1;

    if (!ctx || !md || EVP_DigestInit_ex(ctx, md, NULL) != 1)
        goto done;
    while ((n = fread(input, 1, sizeof(input), stdin)) != 0) {
        if (EVP_DigestUpdate(ctx, input, n) != 1)
            goto done;
    }
    if (ferror(stdin) || EVP_DigestFinal_ex(ctx, raw, &len) != 1)
        goto done;
    if (hex) {
        for (unsigned i = 0; i < len; ++i)
            if (printf("%02x", (unsigned)raw[i]) < 0)
                goto done;
    } else {
        int count = EVP_EncodeBlock(encoded, raw, (int)len);
        if (count != (int)(4 * ((len + 2) / 3)))
            goto done;
        /* BitKeeper's historical alphabet is not standard base64url. */
        for (int i = 0; i < count && encoded[i] != '='; ++i) {
            int c = encoded[i];
            if (c == '/') c = '-';
            else if (c == '+') c = '_';
            if (putchar(c) == EOF)
                goto done;
        }
    }
    if (putchar('\n') != EOF && fflush(stdout) != EOF)
        rc = 0;
done:
    EVP_MD_CTX_free(ctx);
    return rc;
}

int
main(int argc, char **argv)
{
    if (argc == 2 && !strcmp(argv[1], "base64"))
        return standard_base64();
    if (argc != 3 || (strcmp(argv[2], "hex") && strcmp(argv[2], "bk64")))
        return 2;
    if (!strcmp(argv[1], "md5"))
        return digest(EVP_md5(), !strcmp(argv[2], "hex"));
    if (!strcmp(argv[1], "sha1"))
        return digest(EVP_sha1(), !strcmp(argv[2], "hex"));
    return 2;
}
