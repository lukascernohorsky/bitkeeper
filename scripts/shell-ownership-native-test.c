/* Exercise the actual shell selection function without launching any process. */
#include <stdlib.h>
#include <string.h>

extern char *shell(void);
static char explicit_shell[] = "/example/explicit sh";
static char found_shell[] = "/example/path/sh";
static char empty[] = "";
static char *env_value;
static int lookup_enabled, lookups;
char *safe_getenv(char *name)
{
    return strcmp(name, "BK_SHELL") ? NULL : env_value;
}
char *which(char *name)
{
    ++lookups;
    return lookup_enabled && !strcmp(name, "sh") ? strdup(found_shell) : NULL;
}
static int check(char *expected, int expected_lookups)
{
    char *a, *b;
    lookups = 0;
    a = shell();
    b = shell();
    if (!a || !b || strcmp(a, expected) || strcmp(b, expected) ||
        a == b || a == expected || b == expected ||
        lookups != expected_lookups) return 1;
    a[0] = '!';
    if (strcmp(b, expected)) return 2;
    free(a);
    free(b);
    return 0;
}
int main(void)
{
    env_value = explicit_shell;
    lookup_enabled = 1;
    if (check(explicit_shell, 0)) return 1;
    env_value = empty;
    if (check(found_shell, 2)) return 2;
    env_value = NULL;
    if (check(found_shell, 2)) return 3;
    lookup_enabled = 0;
    if (check("/bin/sh", 2)) return 4;
    return 0;
}
