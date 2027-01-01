#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
trap 'exit 1' HUP INT TERM
# Extract the exact production cache and normal name normalization helpers.
awk '
  /^static[[:space:]]+char[[:space:]]+\*s, \*r;/ {emit=1}
  emit && /^char \*$/ {exit}
  emit {print}
' src/port/sccs_getuser.c > "$work/actual.h"
grep -q '^sccs_realuser(void)' "$work/actual.h"
cat > "$work/fixture.c" <<'C'
#define _GNU_SOURCE
#include <assert.h>
#include <pwd.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/types.h>
#define unless(x) if (!(x))
#define private static
#define streq(a,b) (strcmp((a),(b))==0)
#define FREE(x) do { if (x) { free(x); (x)=NULL; } } while (0)
#define UNKNOWN_USER "unknown"
#define ROOT_USER "root"
static const char *label;
static size_t live;
static void *owned_malloc(size_t n) {
    void *p=malloc(n); assert(p); ++live; return p;
}
static char *owned_strdup(const char *v) {
    char *p=strdup(v); assert(p); ++live; return p;
}
static void owned_free(void *p) {
    if(p){ assert(live); --live; free(p); }
}
static uid_t fixture_uid(void) { return 1001; }
static struct passwd *fixture_account(uid_t id) {
    static struct passwd pw; assert(id==1001);
    pw.pw_name="local-reader"; return &pw;
}
static char *fixture_login(void) { return NULL; }
static char *fixture_env(const char *name) {
    return streq(name,"BK_USER") ? (char *)label : NULL;
}
#define malloc owned_malloc
#define strdup owned_strdup
#define free owned_free
#define getuid fixture_uid
#define getpwuid fixture_account
#define getlogin fixture_login
#define getenv fixture_env
char *sccs_realuser(void);
#include "actual.h"
int main(void) {
    for (unsigned i=0;i<32;++i) {
        label="display name";
        assert(streq(sccs_getuser(),"display.name"));
        assert(streq(sccs_realuser(),"local-reader"));
        assert(live==2);
        sccs_resetuser(); assert(live==0);
        label=NULL;
        assert(streq(sccs_getuser(),"local-reader"));
        assert(streq(sccs_realuser(),"local-reader"));
        assert(live==2);
        sccs_resetuser(); assert(live==0);
        sccs_resetuser(); assert(live==0);
    }
    puts("PASS: actual cached display and account names, repeated ownership reset");
    return 0;
}
C
case "${USER_CACHE_SANITIZE:-0}" in
  0) set --;;
  1) set -- -fsanitize=undefined -fno-sanitize-recover=all;;
  2) set -- -fsanitize=address,undefined -fno-sanitize-recover=all;;
  *) exit 2;;
esac
"${CC:-cc}" -std=gnu99 -O2 -Wall -Wextra -Werror -Wno-parentheses "$@" "$work/fixture.c" -o "$work/fixture"
"$work/fixture"
