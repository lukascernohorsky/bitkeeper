/* SPDX-License-Identifier: Apache-2.0 */
/* Ordinary little-endian heap records and native array bookkeeping. */
#include "../src/sccs.h"
#include "../src/libc/utils/lines.c"

int main(void)
{
    const u32 records[] = {0, 1, 0x11223344U, 0x7fffffffU, 0xffeeddccU};
    unsigned i, offset, c;
    unsigned char buf[16];
    char **lines = 0;
    char value[] = "ordinary";
    for (offset=0; offset<8; ++offset) {
        for (i=0; i<sizeof(records)/sizeof(records[0]); ++i) {
            memset(buf, 0, sizeof(buf));
            for (c=0; c<4; ++c) buf[offset+c] = (unsigned char)(records[i] >> (8*c));
            if (HEAP_U32LOAD(buf+offset) != records[i]) return 1;
        }
    }
    for (c=0; c<32; ++c) {
        u32 word = lineArrayHeader(c, 17);
        if ((word >> LBITS) != c || (word & LMASK) != 17) return 2;
    }
    for (i=0; i<128; ++i) {
        lines = addLine(lines, value);
        if (nLines(lines) != i+1 || lines[i+1] != value) return 3;
    }
    freeLines(lines, 0);
    lines = allocArray(17, sizeof(char *), 0);
    if (nLines(lines) != 17 || (*(u32 *)lines >> LBITS) != 5) return 4;
    free(lines);
    return 0;
}
