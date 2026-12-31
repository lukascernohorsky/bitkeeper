#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
trap 'exit 1' HUP INT TERM
awk '
  /^gitProgress\(opts \*op,/ {print "static void"; emit=1}
  emit {print}
  emit && /^}$/ {count++; exit}
  END {if(count!=1) exit 1}
' src/fast-export.c > "$work/actual.h"
cat > "$work/fixture.c" <<'C'
#define _GNU_SOURCE
#include <assert.h>
#include <stdarg.h>
#include <stdio.h>
#include <stdlib.h>
typedef struct {int quiet;} opts;
static size_t live;
static char *aprintf(const char *fmt,...) {
    char *p=NULL;
    va_list ap; va_start(ap,fmt);
    int n=vasprintf(&p,fmt,ap); va_end(ap);
    assert(n>=0 && p); ++live; return p;
}
static void release(void *p) {
    if(p){assert(live); --live; free(p);}
}
#define free release
#include "actual.h"
int main(void) {
    (void)release;
    opts o={0};
    gitProgress(&o,"Files %d",12); assert(!live);
    gitProgress(&o,"Processing %s\n","changes"); assert(!live);
    o.quiet=1; gitProgress(&o,"quiet"); assert(!live);
    o.quiet=0;
    for(int i=0;i<32;++i) {
        gitProgress(&o,"Done %d",i); assert(!live);
    }
    return 0;
}
C
case "${GIT_PROGRESS_SANITIZE:-0}" in
  0) set --;;
  1) set -- -fsanitize=undefined -fno-sanitize-recover=all;;
  2) set -- -fsanitize=address,undefined -fno-sanitize-recover=all;;
  *) exit 2;;
esac
"${CC:-cc}" -std=gnu99 -O2 -Wall -Wextra -Werror "$@" "$work/fixture.c" -o "$work/fixture"
"$work/fixture" > "$work/out"
{
    printf 'progress Files 12\nprogress Processing changes\n\n'
    i=0; while [ "$i" -lt 32 ]; do printf 'progress Done %s\n' "$i"; i=$((i+1)); done
} > "$work/expected"
cmp "$work/expected" "$work/out"
echo 'PASS: production Git export progress retains exact output, releases format ownership, respects quiet'
