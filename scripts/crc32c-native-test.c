/* Exercise the exact production CRC implementation with ordinary data. */
#include "../src/libc/utils/crc32c.c"

private u32
reference_crc32c(u32 crc, const u8 *p, size_t len)
{
    size_t i;
    int bit;
    crc = ~crc;
    for (i = 0; i < len; ++i) {
        crc ^= p[i];
        for (bit = 0; bit < 8; ++bit)
            crc = (crc >> 1) ^ ((crc & 1) ? 0x82f63b78U : 0U);
    }
    return (~crc);
}
int
main(void)
{
    union { u64 align; u8 bytes[288]; } data;
    const u32 seeds[] = {0, 0x89abcdefU, 0xffffffffU};
    size_t i, off, len, seed, split, cases = 0;
    u32 expected;
    for (i = 0; i < sizeof(data.bytes); ++i) data.bytes[i] = (u8)(i*73U+i/3U);
    if (crc32c(0, "123456789", 9) != 0xe3069283U) return (1);
    for (off = 0; off < 16; ++off) {
        for (len = 0; len <= 257; ++len) {
            for (seed = 0; seed < sizeof(seeds)/sizeof(seeds[0]); ++seed) {
                const u8 *p = data.bytes + off;
                expected = reference_crc32c(seeds[seed], p, len);
                split = len/2;
                if (crc32c(seeds[seed], p, len) != expected ||
                    crc32c(crc32c(seeds[seed], p, split), p+split, len-split) != expected) return (2);
#ifdef X86_CRC
                if (software_crc32c(seeds[seed], p, len) != expected) return (3);
                if ((cpuid(1) & (1U<<20)) && hardware_crc32c(seeds[seed], p, len) != expected) return (4);
#endif
                ++cases;
            }
        }
    }
    if (cases != 12384) return (5);
    return (0);
}
