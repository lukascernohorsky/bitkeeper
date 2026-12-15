/* SPDX-License-Identifier: Apache-2.0 */
/* Standalone compiler/linker/runtime probe, not the BitKeeper executable. */
#include <windows.h>
#include <stdio.h>
#include <stdlib.h>

#if !defined(_WIN64) || !defined(__x86_64__)
#error Expected a Windows AMD64 target
#endif

_Static_assert(sizeof(void *) == 8, "expected 64-bit pointers");

int
main(void)
{
    DWORD pid = GetCurrentProcessId();
    char *buf = malloc(64);
    int n;

    if (!buf || !pid) {
        free(buf);
        return 1;
    }
    n = snprintf(buf, 64, "pid=%lu", (unsigned long)pid);
    free(buf);
    if (n <= 0 || n >= 64) return 2;
    if (puts("BK_WINDOWS_PROBE_OK") == EOF) return 3;
    return 0;
}
