#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
trap 'exit 1' HUP INT TERM
# Extract only the existing private bookkeeping helpers and their state.
awk '
  /^static  char    \*\*backup_env = 0;/ {print; found=1}
  /^trigger_putenv\(/ {print "static void"; emit=1}
  /^trigger_restoreEnv\(/ {print "static void"; emit=1}
  emit {print}
  emit && /^}$/ {emit=0; count++}
  END {if(!found || count!=2) exit 1}
' src/trigger.c > "$work/actual.h"
cat > "$work/fixture.c" <<'C'
#define _GNU_SOURCE
#include <stdarg.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <assert.h>

#define unless(x) if (!(x))
#define streq(a,b) (strcmp((a),(b))==0)
#define EACH(a) for(i=1; (a) && (a)[i]; ++i)
static char *aprintf(const char *fmt, ...) {
    va_list ap; char *out=NULL;
    va_start(ap,fmt); int n=vasprintf(&out,fmt,ap); va_end(ap);
    assert(n>=0); return out;
}
static char **addLine(char **list,char *s) {
    size_t i=1;
    while(list && list[i]) ++i;
    char **next=realloc(list,(i+2)*sizeof(*next));
    assert(next); next[0]=NULL; next[i]=s; next[i+1]=NULL;
    return next;
}
static void freeLines(char **list, void (*release)(void *)) {
    if(list) { for(size_t i=1; list[i]; ++i) if(release) release(list[i]); free(list); }
}
static char *get_owned(const char *name) {
    char *v=getenv(name); return v && *v ? v : NULL;
}
static void safe_putenv(const char *fmt, ...) {
    va_list ap; char *s=NULL;
    va_start(ap,fmt); int n=vasprintf(&s,fmt,ap); va_end(ap);
    assert(n>=0);
    char *eq=strchr(s,'='); assert(eq); *eq++=0;
    assert(setenv(s,eq,1)==0); free(s);
}
#define getenv(s) get_owned(s)
#define putenv(s) safe_putenv("%s",s)
#include "actual.h"

int main(void) {
    assert(setenv("BK_OWNERSHIP_FIXTURE_A","one=two",1)==0);
    assert(unsetenv("BK_OWNERSHIP_FIXTURE_B")==0);
    trigger_putenv("BK","OWNERSHIP_FIXTURE_A","one=two");
    assert(!backup_env);
    trigger_putenv("BK","OWNERSHIP_FIXTURE_A","new value");
    trigger_putenv("BK","OWNERSHIP_FIXTURE_B","present");
    assert(streq(getenv("BK_OWNERSHIP_FIXTURE_A"),"new value"));
    assert(streq(getenv("BK_OWNERSHIP_FIXTURE_B"),"present"));
    trigger_restoreEnv();
    assert(!backup_env);
    assert(streq(getenv("BK_OWNERSHIP_FIXTURE_A"),"one=two"));
    assert(!getenv("BK_OWNERSHIP_FIXTURE_B"));
    assert(unsetenv("BK_OWNERSHIP_FIXTURE_A")==0);
    assert(unsetenv("BK_OWNERSHIP_FIXTURE_B")==0);
    puts("PASS: existing trigger environment bookkeeping, ordinary values and restoration");
    return 0;
}
C
case "${TRIGGER_ENV_SANITIZE:-0}" in
  0) set --;;
  1) set -- -fsanitize=undefined -fno-sanitize-recover=all;;
  2) set -- -fsanitize=address,undefined -fno-sanitize-recover=all;;
  *) exit 2;;
esac
"${CC:-cc}" -std=gnu99 -O2 -Wall -Wextra -Werror "$@" "$work/fixture.c" -o "$work/fixture"
"$work/fixture"
