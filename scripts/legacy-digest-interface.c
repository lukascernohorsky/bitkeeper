/* SPDX-License-Identifier: Apache-2.0 */
#define _POSIX_C_SOURCE 200809L
#include "legacy_digest.h"
#include "digestfmt.h"
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

#define CHECK(c) do { if (!(c)) { fprintf(stderr, "line %d: %s\n", __LINE__, #c); return 1; } } while (0)
int
main(void)
{
    char out[BK_DIGEST_TEXT_SIZE];
    char path[] = "legacy-digest-fixture-XXXXXX";
    int fd;

    CHECK(!bk_legacy_content_digest_bytes(BK_LEGACY_CONTENT_MD5,
        NULL, 0, 1, out, sizeof(out)));
    CHECK(!strcmp(out, "d41d8cd98f00b204e9800998ecf8427e"));
    CHECK(!bk_legacy_content_digest_bytes(BK_LEGACY_CONTENT_SHA1,
        "foo", 3, 0, out, sizeof(out)));
    CHECK(!strcmp(out, "C_7Hteo-D9vJXQ3UfzxbwnXaijM"));
    fd = mkstemp(path);
    CHECK(fd >= 0);
    CHECK(!unlink(path));
    CHECK(write(fd, "prefixfoo", 9) == 9);
    CHECK(lseek(fd, 6, SEEK_SET) == 6);
    CHECK(!bk_legacy_content_digest_fd(BK_LEGACY_CONTENT_MD5, fd, 1, out, sizeof(out)));
    CHECK(!strcmp(out, "acbd18db4cc2f85cedef654fccc4a4d8"));
    CHECK(lseek(fd, 0, SEEK_CUR) == 9);
    CHECK(lseek(fd, 6, SEEK_SET) == 6);
    CHECK(!bk_legacy_content_digest_fd(BK_LEGACY_CONTENT_SHA1, fd, 1, out, sizeof(out)));
    CHECK(!strcmp(out, "0beec7b5ea3f0fdbc95d0dd47f3c5bc275da8a33"));
    /* Repeated calls on the same descriptor use the current position.
     * EOF denotes an empty remaining stream, not the whole file. */
    CHECK(lseek(fd, 0, SEEK_CUR) == 9);
    CHECK(!bk_legacy_content_digest_fd(BK_LEGACY_CONTENT_MD5, fd, 1, out, sizeof(out)));
    CHECK(!strcmp(out, "d41d8cd98f00b204e9800998ecf8427e"));
    CHECK(!bk_legacy_content_digest_fd(BK_LEGACY_CONTENT_SHA1, fd, 1, out, sizeof(out)));
    CHECK(!strcmp(out, "da39a3ee5e6b4b0d3255bfef95601890afd80709"));
    CHECK(lseek(fd, 0, SEEK_CUR) == 9);
    CHECK(!close(fd));
    return 0;
}
