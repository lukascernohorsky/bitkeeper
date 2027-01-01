/* Exercise actual bk_fread with deterministic ordinary stream refills. */
#include "../src/libc/stdio/fread.c"

static unsigned char input[] = "abcdefgh";
static unsigned char backing[4];
static unsigned offset, refills;

int __srefill(FILE *fp)
{
    size_t n = sizeof(input) - 1 - offset;
    ++refills;
    if (!n) {
        fp->_r = 0;
        fp->_flags |= __SEOF;
        return EOF;
    }
    if (!fp->_bf._base) {
        fp->_bf._base = backing;
        fp->_bf._size = sizeof(backing);
    }
    if (n > (size_t)fp->_bf._size) n = fp->_bf._size;
    memcpy(fp->_bf._base, input+offset, n);
    offset += n;
    fp->_p = fp->_bf._base;
    fp->_r = (int)n;
    return 0;
}

int main(void)
{
    FILE fp = {0};
    struct __sfileext ext = {0};
    char dst[12] = {0};
    _FILEEXT_SETUP(&fp, &ext);
    fp._flags = __SRD;
    if (fread(dst, 0, 7, &fp) || fread(dst, 1, 0, &fp) || refills) return 1;
    if (fread(dst, 1, 2, &fp) != 2 || memcmp(dst, "ab", 2) ||
        refills != 1 || fp._r != 2) return 2;
    if (fread(dst+2, 1, 4, &fp) != 4 || memcmp(dst, "abcdef", 6) ||
        refills != 2 || fp._r != 2) return 3;
    if (fread(dst+6, 2, 2, &fp) != 1 || memcmp(dst, "abcdefgh", 8) ||
        refills != 3 || !(fp._flags & __SEOF)) return 4;
    return 0;
}
