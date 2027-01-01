#!/bin/sh
# Compile the production resolve cleanup fragments against counted,
# local ownership fixtures. The historical tests exercise the real CLI.
set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
trap 'exit 1' HUP INT TERM
awk '/^freeStuff\(opts \*opts\)$/ {p=1;n++;print "static void"} p {print} p && /^}/ {p=0} END {if(n!=1)exit 1}' src/resolve.c > "$work/cleanup.h"
awk '/^[[:space:]]*conflicts = find_files\(opts, 0\);/ {p=1;n++} p&&n==1 {if(/resolve_tags\(opts\);/)exit;print}' src/resolve.c > "$work/conflicts.h"
# Extract the exact error path release, not its unrelated UI behavior.
awk '/^err:[[:space:]]*freeLines\(conflicts, free\);/ {sub(/^err:/,"");print;n++} END{if(n!=1)exit 1}' src/resolve.c > "$work/error.h"
for file in cleanup conflicts error; do test -s "$work/$file.h"; done
cat > "$work/test.c" <<'C'
#include <assert.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
typedef struct {FILE *log;void *rootDB,*idDB,*goneDB;int progress,debug,errors;} opts;
static unsigned owned, closed, lists;
static void *db(void) {void *p=calloc(1,1);assert(p);owned++;return p;}
static void mdbm_close(void *p){assert(p&&owned);free(p);owned--;closed++;}
#include "cleanup.h"
static char **find_files(opts *o,int pfiles) {
    (void)o;(void)pfiles;
    char **v=calloc(3,sizeof(*v));assert(v);
    v[1]=malloc(7);assert(v[1]);memcpy(v[1],"s.file",7);lists++;return v;
}
static void freeLines(char **v,void (*f)(void *)){
    if(v){assert(lists);f(v[1]);free(v);lists--;}
}
static int nLines(char **v){return v?1:0;}
static void progress_adjustMax(int a,int b){(void)a;(void)b;}
static void progress(int a,int b){(void)a;(void)b;}
static int tick,nfiles=1,nticks;
#define EACH(v) for(i=1;(v)&&(v)[i];i++)
#define streq(a,b) (!strcmp((a),(b)))
#define unless(x) if(!(x))
static int fault;
static void conflict(opts *o,char *v){(void)v;o->errors=fault;}
static void conflict_test(int fail){
    opts o={0};opts *opts=&o;char **conflicts=0;int i;
    fault=fail;
#include "conflicts.h"
    /* Successful resolution must drop the first list before the next pass. */
    assert(!conflicts&&!lists);
    goto err; /* also model a later error after successful cleanup */
err:
#include "error.h"
    assert(!lists);
}
int main(void){
    for(int i=0;i<64;i++){
        opts o={tmpfile(),db(),db(),db(),0,0,0};assert(o.log);
        unsigned prev=closed;
        freeStuff(&o);assert(!o.log&&!o.rootDB&&!o.idDB&&!o.goneDB);
        assert(!owned&&closed==prev+3);
        freeStuff(&o);assert(!owned&&closed==prev+3);
        o.log=stderr;o.idDB=db();
        freeStuff(&o);assert(!o.log&&!owned&&closed==prev+4);
        freeStuff(&o);assert(!owned&&closed==prev+4);
        assert(fputs("",stderr)>=0);
        conflict_test(0);conflict_test(1);
    }
    puts("PASS: actual resolve cleanup closes each owned DB once and releases conflict lists on success/error");
}
C
case "${RESOLVE_EXIT_SANITIZE:-0}" in
  0) set --;;
  1) set -- -fsanitize=undefined -fno-sanitize-recover=all;;
  2) set -- -fsanitize=address,undefined -fno-sanitize-recover=all -fno-omit-frame-pointer;;
  *) exit 2;;
esac
"${CC:-cc}" -std=gnu99 -O2 -g -D_FORTIFY_SOURCE=2 -Wall -Wextra -Werror "$@" "$work/test.c" -o "$work/test"
"$work/test"
