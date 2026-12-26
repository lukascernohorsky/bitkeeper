/* SPDX-License-Identifier: Apache-2.0
 * Development-only differential test against the old attach implementation.
 * The reference intentionally ignores radix errors just as newroot.c did.
 */
#include <ctype.h>
#include <stdio.h>
#include <string.h>
#include <tommath.h>
#include "rootid.h"

int
main(void)
{
    static const char *values[] = {
        "", "00", "1", "-1", "-0", "-ABC", "03", "bad-key", "-", "g",
        "35", "2d", "-F", "99\n", "abc\r", "1234567890abcdefabcdefabcdefabcdef",
        "-1234567890abcdefabcdefabcdefabcdef", "-g", "abz", "_", "   ",
        "ABC", "deadbeef", "0x99"
    };
    const size_t count = sizeof(values) / sizeof(values[0]);
    mp_int a, b;
    char expected[256], actual[256], *p;
    size_t i, j;
    int result = 1;

    if (mp_init_multi(&a, &b, NULL) != MP_OKAY) return 1;
    for (i = 0; i < count; ++i) {
        for (j = 0; j < count; ++j) {
            mp_err left = mp_read_radix(&a, values[i], 16);
            mp_err right = mp_read_radix(&b, values[j], 16);
            if ((left != MP_OKAY && left != MP_VAL) ||
                (right != MP_OKAY && right != MP_VAL) ||
                mp_xor(&a, &b, &a) != MP_OKAY ||
                mp_to_radix(&a, expected, sizeof(expected), NULL, 36) != MP_OKAY)
                goto done;
            for (p = expected; *p; ++p) *p = (char)tolower((unsigned char)*p);
            if (bk_rootid_legacy(values[i], values[j], actual, sizeof(actual))
                    != BK_ROOTID_OK || strcmp(expected, actual)) {
                fprintf(stderr, "Legacy root mismatch at %zu,%zu: %s vs %s\n",
                    i, j, expected, actual);
                goto done;
            }
        }
    }
    printf("PASS: %zu legacy root forms compared with LibTomMath\n", count * count);
    result = 0;
done:
    mp_clear_multi(&a, &b, NULL);
    return result;
}
