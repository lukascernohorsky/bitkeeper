/* SPDX-License-Identifier: Apache-2.0 */
/* Separate translation unit: use BitKeeper FILE, never CRT FILE. */
#include <errno.h>
#include <stdint.h>
#include <unistd.h>
#include "stdio.h"

_Static_assert(sizeof(fpos_t) == 8, "BitKeeper fpos_t must be 64-bit");

#define CHECK(x) do { if (!(x)) { rc = __LINE__; goto out; } } while (0)

int
bk_test_lfs_stdio(int fd, off_t offset)
{
    FILE *fp;
    fpos_t pos;
    int copy = dup(fd), rc = 0;

    if (copy < 0) return __LINE__;
    fp = fdopen(copy, "r+b");
    if (!fp) { close(copy); return __LINE__; }
    CHECK(fseeko(fp, offset + 8, SEEK_SET) == 0);
    CHECK(ftello(fp) == offset + 8);
    CHECK(fputc('S', fp) == 'S');
    CHECK(fflush(fp) == 0);
    CHECK(fgetpos(fp, &pos) == 0 && pos == offset + 9);
    errno = 0;
    CHECK(ftell(fp) == -1L && errno == EOVERFLOW);
    CHECK(fseeko(fp, offset + 8, SEEK_SET) == 0);
    CHECK(fgetc(fp) == 'S');
    CHECK(fsetpos(fp, &pos) == 0);
    CHECK(ftello(fp) == offset + 9);
    CHECK(fseeko(fp, -1, SEEK_CUR) == 0);
    CHECK(fgetc(fp) == 'S');
    errno = 0;
    CHECK(fseeko(fp, INT64_MAX, SEEK_CUR) == -1 && errno == EOVERFLOW);
out:
    if (fclose(fp) && !rc) rc = __LINE__;
    return rc;
}
