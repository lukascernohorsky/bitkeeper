#!/bin/sh
# Actual allocation/cleanup fragments exercised with inert ordinary objects.
set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
trap 'exit 1' HUP INT TERM
awk '/^freeStuff\(opts \*opts\)/ {print "static void"; emit=1; found++} emit {print} emit && /^}/ {emit=0} END {if(found!=1)exit 1}' src/resolve.c >"$work/free.h"
awk '/FREE\(start_cwd\);/ {emit=1} /start_cwd = strdup\(proj_cwd\(\)\);/ {print; found++; emit=0; next} emit {print} END {if(found!=1)exit 1}' src/patch.c >"$work/cwd.h"
awk '/p = joinLines\(",", revs\);/ {buf=$0} /printf\("%s\\n", p\);/ {print buf;print;found++;emit=1;next} emit {print;emit=0} END {if(found!=1)exit 1}' src/bkd_r2c.c >"$work/print.h"
awk '/unless \(opts->aliases\)/ {emit=1;found++} /opts->nav = unshiftLine/ {emit=0} emit {print} END {if(found!=1)exit 1}' src/resolve.c >"$work/alias.h"
cat >"$work/test.c" <<'C'
#define _GNU_SOURCE
#include <assert.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#define unless(x) if(!(x))
typedef struct {unsigned id;} MDBM;
typedef struct {unsigned alias;} nested;
typedef struct {FILE *log; MDBM *rootDB,*idDB,*goneDB; char **aliases;} opts;
static unsigned dbs, logs, live, printed;
static char *start_cwd;
static MDBM *newdb(void){MDBM *d=malloc(sizeof(*d));assert(d);d->id=42;dbs++;return d;}
static void mdbm_close(MDBM *d){assert(d && d->id==42 && dbs);d->id=0;dbs--;free(d);}
static int fclose_tracked(FILE *p){assert(p!=stderr && logs);logs--;return fclose(p);}
#define fclose fclose_tracked
#include "free.h"
#undef fclose
static char *tracked_strdup(const char *s){char *p=strdup(s);assert(p);live++;return p;}
static void tracked_free(void *p){if(p){assert(live);live--;free(p);}}
static char *proj_cwd(void){return "/ordinary/current";}
static char **addLine(char **v,char *a){assert(!v);v=calloc(2,sizeof(*v));assert(v);live++;v[0]=a;return v;}
static void freeLines(char **v,void (*freep)(void *)){if(v){for(unsigned i=0;v[i];i++)if(freep)freep(v[i]);tracked_free(v);}}
static void nested_aliases(nested *n,int rev,char ***a,char *cwd,int pending){assert(n && !rev && *a && cwd && pending==1);n->alias=1;}
static char *joinLines(const char *sep,char **v){assert(!strcmp(sep,",")&&v&&v[0]);return tracked_strdup(v[0]);}
static int tracked_printf(const char *fmt,const char *s){assert(!strcmp(fmt,"%s\n")&&!strcmp(s,"1.1"));printed++;return 0;}
#define strdup tracked_strdup
#define free tracked_free
#define FREE(x) do { if(x){free(x);x=0;} } while(0)
#define NESTED_PENDING 1
#define printf tracked_printf
static void cwd_test(void){
    start_cwd=tracked_strdup("/ordinary/original");
#include "cwd.h"
    assert(!strcmp(start_cwd,"/ordinary/current")&&live==1);
    FREE(start_cwd);
}
static void print_test(void){
    char *p, *revs[]={"1.1",0};
#include "print.h"
    assert(!live);
}
static void alias_test(void){
    opts o={0},*opts=&o;nested data={0},*n=&data;
    start_cwd=tracked_strdup("/ordinary/original");
#include "alias.h"
    assert(n->alias&&!opts->aliases&&live==1);
    FREE(start_cwd);
}
int main(void){
    for(unsigned i=0;i<64;i++){
        opts o={0};
        o.rootDB=newdb();o.idDB=newdb();o.goneDB=newdb();
        o.log=tmpfile();assert(o.log);logs++;
        freeStuff(&o);freeStuff(&o);
        assert(!dbs&&!logs&&!o.rootDB&&!o.idDB&&!o.goneDB&&!o.log);
        o.log=stderr;freeStuff(&o);assert(!o.log&&!logs);
        o.idDB=newdb();freeStuff(&o);freeStuff(&o);assert(!dbs);
        cwd_test();print_test();alias_test();assert(!live);
    }
    assert(printed==64);
    puts("PASS: actual resolve cleanup, alias lifetime, patch cwd and revision output ownership");
    return 0;
}
C
case ${RESOLVE_OWNERSHIP_SANITIZE:-0} in
 0) set --;;
 1) set -- -fsanitize=undefined -fno-sanitize-recover=all;;
 2) set -- -fsanitize=address,undefined -fno-sanitize-recover=all;;
 *) exit 2;;
esac
"${CC:-cc}" -std=gnu99 -O2 -Wall -Wextra -Werror "$@" "$work/test.c" -o "$work/test"
"$work/test"
