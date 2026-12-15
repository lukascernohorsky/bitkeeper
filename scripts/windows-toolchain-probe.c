/* SPDX-License-Identifier: Apache-2.0 */
/* Standalone compiler/linker/runtime probe, not the BitKeeper executable. */
#include <windows.h>
#include <stdio.h>
#include <stdlib.h>

#if !defined(_WIN32)
#error Expected a Windows target
#endif

#if defined(__x86_64__) || defined(__aarch64__)
#if !defined(_WIN64)
#error Expected a 64-bit Windows ABI
#endif
_Static_assert(sizeof(void *) == 8, "expected 64-bit pointers");
#elif defined(__i386__) || defined(__arm__)
#if defined(_WIN64)
#error Expected a 32-bit Windows ABI
#endif
_Static_assert(sizeof(void *) == 4, "expected 32-bit pointers");
#else
#error Unsupported Windows architecture
#endif

_Static_assert(sizeof(int) == 4, "expected 32-bit int");
_Static_assert(sizeof(long) == 4, "expected 32-bit Windows long");
_Static_assert(sizeof(DWORD) == 4, "expected 32-bit DWORD");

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
