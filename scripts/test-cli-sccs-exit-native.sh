#!/bin/sh
# Actual local SCCS ownership paths, using inert ordinary object stubs.
set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
trap 'exit 1' HUP INT TERM
awk '/^hasLocalWork\(/ {print "static int";p=1} p{print} p&&/^}/{exit}' src/clean.c > "$work/clean.h"
awk '/^missingDelta\(/ {p=1} p&&/sfile = name2sccs\(rkd->pathname\)/ {q=1} q{print} q&&/assert\(s\);/{exit}' src/check.c > "$work/missing.h"
awk '/^scat_main\(/ {p=1} p&&/sfile = name2sccs\(av\[optind\]\)/ {q=1} q{print} q&&/^}/{exit}' src/scat.c > "$work/scat.h"
awk '/unless \(d = comments_get\(s->gfile, nrev, s, d\)\)/ {p=1} p{print} p&&/^[[:space:]]*}/ {exit}' src/delta.c > "$work/delta-comments.h"
awk '/if \(rc == -4\).*interrupt in comment prompt/ {p=1} p{print} p&&/^[[:space:]]*}/ {exit}' src/delta.c > "$work/delta-prompt.h"
for h in clean missing scat delta-comments delta-prompt; do test -s "$work/$h.h"; done
cat > "$work/test.c" <<'C'
#define _GNU_SOURCE
#include <assert.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#define unless(x) if(!(x))
#define SILENT 1
#define INIT_NOCKSUM 2
#define INIT_MUSTEXIST 4
#define D_CSET 8
#define CLEAN_CHECKONLY 16
typedef struct {int graph, flags;char *gfile;} sccs;
static unsigned live,created,scenario;
static char *prog="scat";
static void *own(size_t n){void *p=calloc(1,n);assert(p);live++;return p;}
static char *text(const char *s){char *p=own(strlen(s)+1);strcpy(p,s);return p;}
static void release(void *p){if(p){assert(live);live--;free(p);}}
static char *name2sccs(char *s){assert(s);return text("SCCS/s.file");}
static sccs *sccs_init(char *s,int flags){assert(s&&flags);if(scenario==1)return NULL;sccs *p=own(sizeof(*p));p->graph=scenario!=3;p->flags=D_CSET;p->gfile="file";created++;return p;}
static sccs *locked_init(char *s,int flags){return sccs_init(s,flags);}
static void sccs_free(sccs *p){if(p){assert(created);created--;release(p);}}
static int sccs_clean(sccs *p,int flags){assert(p&&flags);return scenario==2;}
static int exists(char *s){assert(s);return 0;}
#define HASGRAPH(s) ((s)->graph)
#define FLAGS(s,d) ((void)(d),(s)->flags)
#define sccs_top(s) ((void)(s),1)
static char *sccs_scat(sccs *s,int mode,size_t *len){assert(s&&!mode);*len=3;return text("abc");}
static size_t test_write(const void *p,size_t n,size_t count,FILE *f){assert(f==stdout&&n==1&&count==3&&!memcmp(p,"abc",3));return count;}
static int comments_get(char *g,char *n,sccs *s,int d){assert(g&&n&&s);(void)d;return 0;}
#define free release
#include "clean.h"
static void missing_test(void){
    struct {char *pathname;} data={"file"},*rkd=&data;char *sfile;sccs *s;
#include "missing.h"
    sccs_free(s);
}
#define fwrite test_write
static int scat_test(void){
    char *av[]={"scat","file",NULL};int optind=1,format=0;char *sfile,*buf;size_t len;sccs *s;
#include "scat.h"
#undef fwrite
static int delta_comments(void){
    sccs *s=sccs_init("file",1);char *nrev="1.1";int d=0,errors=0;
    do{
#include "delta-comments.h"
    }while(0);
    return errors;
}
static int delta_prompt(void){
    sccs *s=sccs_init("file",1);int rc=-4,errors=0;(void)s;
    do{
#include "delta-prompt.h"
    }while(0);
    return errors;
}
int main(void){
    for(int i=0;i<64;i++){
        scenario=1;assert(hasLocalWork("file")==-1&&!live&&!created);
        scenario=0;assert(!hasLocalWork("file")&&!live&&!created);
        scenario=2;assert(hasLocalWork("file")==1&&!live&&!created);
        scenario=3;assert(!hasLocalWork("file")&&!live&&!created);
        scenario=0;missing_test();assert(!live&&!created);
        scenario=1;assert(scat_test()==1&&!live&&!created);
        scenario=0;assert(!scat_test()&&!live&&!created);
        assert(delta_comments()==1&&!live&&!created);
        assert(delta_prompt()==4&&!live&&!created);
    }
    puts("PASS: actual SCCS name, output and interrupted delta ownership (64 repetitions)");
}
C
case "${CLI_SCCS_EXIT_SANITIZE:-0}" in
  0) set --;;
  1) set -- -fsanitize=undefined -fno-sanitize-recover=all;;
  2) set -- -fsanitize=address,undefined -fno-sanitize-recover=all -fno-omit-frame-pointer;;
  *) exit 2;;
esac
"${CC:-cc}" -std=gnu99 -O2 -g -D_FORTIFY_SOURCE=2 -Wall -Wextra -Werror -Wno-parentheses "$@" "$work/test.c" -o "$work/test"
if ! "$work/test" 2>"$work/diagnostics"; then cat "$work/diagnostics" >&2; exit 1; fi
