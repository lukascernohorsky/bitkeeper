/*
 * Development-only compatibility reference for src/newroot.c.
 * Build explicitly against the existing LibTomMath, never a runtime
 * dependency of the replacement implementation.
 */
#include <ctype.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <tommath.h>

int
main(int argc, char **argv)
{
    char *p;
    char out[256];
    mp_int a, b;
    int rc = 1;

    if (argc != 4)
        return 2;
    if (mp_init(&a) != MP_OKAY)
        return 1;
    if (mp_init(&b) != MP_OKAY) {
        mp_clear(&a);
        return 1;
    }
    if (mp_read_radix(&a, argv[1], 16) != MP_OKAY ||
        mp_read_radix(&b, argv[2], 16) != MP_OKAY ||
        mp_xor(&a, &b, &a) != MP_OKAY ||
        mp_to_radix(&a, out, sizeof(out), NULL, 36) != MP_OKAY)
        goto done;
    for (p = out; *p; ++p)
        *p = (char)tolower((unsigned char)*p);
    if (strcmp(out, argv[3]) != 0) {
        fprintf(stderr, "Expected %s, got %s\n", argv[3], out);
        goto done;
    }
    rc = 0;
done:
    mp_clear(&b);
    mp_clear(&a);
    return rc;
}
