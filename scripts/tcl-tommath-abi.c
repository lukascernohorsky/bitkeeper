/* SPDX-License-Identifier: Apache-2.0 */
/* Check the ABI of the actual external Tcl LibTomMath DLL. */
#include <stdint.h>
#include <stdio.h>
#include <float.h>
#include <math.h>
#include <string.h>
#include "tommath.h"

_Static_assert(MP_DIGIT_BIT == BK_EXPECTED_DIGIT_BITS, "wrong digit ABI");

_Static_assert(sizeof(double) == sizeof(uint64_t), "wrong double size");
_Static_assert(FLT_RADIX == 2 && DBL_MANT_DIG == 53 &&
    DBL_MAX_EXP == 1024 && DBL_MIN_EXP == -1021, "wrong binary64 ABI");

static int check_double(mp_int *a, mp_int *expected, double input, int64_t value)
{
    mp_set_i64(expected, value);
    return mp_set_double(a, input) == MP_OKAY &&
        mp_cmp(a, expected) == MP_EQ;
}

int main(void)
{
    mp_int a;
    if (mp_init(&a) != MP_OKAY) return 1;
    mp_set_u64(&a, (UINT64_C(1) << BK_EXPECTED_DIGIT_BITS) + 7);
    int ok = a.used == 2 && a.alloc >= 2 &&
        a.dp[0] == 7 && a.dp[1] == 1;
    mp_clear(&a);
    if (!ok) return 2;
    /* Confirm representation rather than merely trusting compiler macros. */
    const double one = 1.0, negative_zero = -0.0;
    uint64_t raw;
    memcpy(&raw, &one, sizeof raw);
    if (raw != UINT64_C(0x3ff0000000000000)) return 3;
    memcpy(&raw, &negative_zero, sizeof raw);
    if (raw != UINT64_C(0x8000000000000000)) return 4;
    mp_int expected;
    if (mp_init(&a) != MP_OKAY) return 5;
    if (mp_init(&expected) != MP_OKAY) { mp_clear(&a); return 5; }
    ok = check_double(&a, &expected, 3.75, 3) &&
        check_double(&a, &expected, -3.75, -3) &&
        check_double(&a, &expected, 0.5, 0) &&
        check_double(&a, &expected, -0.5, 0) &&
        check_double(&a, &expected, 0.0, 0) &&
        check_double(&a, &expected, -0.0, 0) &&
        check_double(&a, &expected, 0x1p60, INT64_C(1152921504606846976)) &&
        check_double(&a, &expected, -0x1p60, -INT64_C(1152921504606846976)) &&
        mp_set_double(&a, INFINITY) == MP_VAL &&
        mp_set_double(&a, -INFINITY) == MP_VAL &&
        mp_set_double(&a, NAN) == MP_VAL;
    mp_clear(&expected);
    mp_clear(&a);
    if (!ok) return 6;
    puts("BK_WINDOWS_TCL_TOMMATH_DOUBLE_OK");
    puts("BK_WINDOWS_TCL_TOMMATH_ABI_OK");
    return 0;
}
