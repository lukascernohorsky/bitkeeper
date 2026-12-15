/*
 * SPDX-License-Identifier: Apache-2.0
 * Regression fixture only: never sends mail or opens a network connection.
 */
#include <stdio.h>
#include <string.h>

int
main(int ac, char **av)
{
    FILE *f;
    char line[64];
    int ok;

    if (ac != 4 ||
        strcmp(av[1], "subject with spaces") ||
        strcmp(av[2], "alice@example.invalid,bob@example.invalid")) return 2;
    f = fopen(av[3], "r");
    if (!f) return 3;
    ok = fgets(line, sizeof(line), f) &&
        !strcmp(line, "fixture body\n") && fgetc(f) == EOF && !ferror(f);
    fclose(f);
    if (!ok) return 4;
    puts("native mail fixture OK");
    return 0;
}
