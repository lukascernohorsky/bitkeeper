/* SPDX-License-Identifier: Apache-2.0 */
/* Check the ABI of the actual external Tcl LibTomMath DLL. */
#include <stdint.h>
#include <stdio.h>
#include "tommath.h"

_Static_assert(MP_DIGIT_BIT == BK_EXPECTED_DIGIT_BITS, "wrong digit ABI");

int main(void)
{
    mp_int a;
    if (mp_init(&a) != MP_OKAY) return 1;
    mp_set_u64(&a, (UINT64_C(1) << BK_EXPECTED_DIGIT_BITS) + 7);
    int ok = a.used == 2 && a.alloc >= 2 &&
        a.dp[0] == 7 && a.dp[1] == 1;
    mp_clear(&a);
    if (!ok) return 2;
    puts("BK_WINDOWS_TCL_TOMMATH_ABI_OK");
    return 0;
}
