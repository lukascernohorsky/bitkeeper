/* Exercise the exact production growth logic, without allocating GiB. */
#include "../src/libc/system.h"
static int observe;
static size_t observed;
static unsigned calls;
static char marker;
static void *fixture_realloc(void *old, size_t size)
{
    ++calls;
    observed = size;
    if (observe) return (&marker);
    return (realloc(old, size));
}
#define realloc fixture_realloc
#include "../src/libc/utils/data.c"
#undef realloc

int main(void)
{
    static const struct {u32 request, capacity;} cases[] = {
        {0, 0}, {1, 64}, {63,64}, {64,64}, {65,128}, {127,128},
        {128,128}, {129,256}, {1023,1024}, {1024,1024}, {1025,2048},
        {0x3fffffffU,0x40000000U}, {0x40000000U,0x40000000U},
        {0x40000001U,0x80000000U}, {0x7fffffffU,0x80000000U},
        {0x80000000U,0x80000000U}, {0x80000001U,0xc0000000U},
        {0xbfffffffU,0xc0000000U}, {0xc0000000U,0xfff00000U},
        {0xc0000001U,0xfff00000U}, {0xffefffffU,0xfff00000U}
    };
    unsigned i;
    DATA data = {0};
    observe = 1;
    for (i=0;i<sizeof(cases)/sizeof(cases[0]);++i) {
        DATA d = {0};
        unsigned before = calls;
        data_resize(&d, cases[i].request);
        if (d.size != cases[i].capacity || d.len ||
            calls-before != (cases[i].request != 0)) return 1;
        if (cases[i].request && (observed != d.size || d.buf != &marker)) return 2;
        before = calls;
        data_resize(&d, cases[i].request);
        if (calls != before || d.size != cases[i].capacity) return 3;
    }
    observe = 0;
    /* Real ordinary append across the 64-byte growth boundary. */
    char first[63]; char second[] = "abc";
    data_append(&data, NULL, 0);
    if (data.len || data.size != 64 || !data.buf || data.buf[0]) return 6;
    memset(first, 'x', sizeof(first));
    data_append(&data, first, sizeof(first));
    if (data.len != 63 || data.size != 64 || data.buf[63]) return 4;
    data_append(&data, second, 3);
    if (data.len != 66 || data.size != 128 || data.buf[66] ||
        memcmp(data.buf, first, sizeof(first)) || memcmp(data.buf+63,second,3)) return 5;
    data_append(&data, NULL, 0);
    if (data.len != 66 || data.size != 128 || data.buf[66] ||
        memcmp(data.buf, first, sizeof(first)) || memcmp(data.buf+63,second,3)) return 7;
    free(data.buf);
    return 0;
}
