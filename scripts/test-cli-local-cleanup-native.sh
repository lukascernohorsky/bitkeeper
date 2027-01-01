#!/bin/sh
# Actual cleanup paths using inert values only; no repository or network operation.
set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
trap 'exit 1' HUP INT TERM
awk '/^poly_free_cmarks\(/ {print "static void";p=1} p{print} p&&/^}/{exit}' src/poly.c > "$work/poly.h"
awk '/^progress_free\(/ {print "static void";p=1} p{print} p&&/^}/{exit}' src/progress.c > "$work/progress.h"
awk '/^progress_done\(/ {p=1} p&&/unless \(t\) return;/ {q=1} q{print} q&&/progress_active\(\);/{exit}' src/progress.c | sed '/progress_active();/d' > "$work/inherit.h"
awk '/^buildKeys\(/ {p=1} p&&/^finish:/{q=1;next} q{print} q&&/^}/{exit}' src/check.c > "$work/check.h"
awk '/^clone\(Opts \*/ {print "static int";p=1} p{print} p&&/^}/{exit}' src/partition.c | sed 's/^clone(/partition_clone(/' > "$work/clone.h"
awk '/^undo_main\(/ {p=1} p&&/^out:[[:space:]]*freeLines\(checkfiles, free\);/ {q=1;sub(/^out:[[:space:]]*/,"")} q{print} q&&/^}/{exit}' src/undo.c > "$work/undo.h"
for h in poly progress inherit check clone undo; do test -s "$work/$h.h"; done
cat > "$work/test.c" <<'C'
#define _GNU_SOURCE
#include <assert.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#define unless(x) if(!(x))
#define FREE(x) do{if(x){free(x);x=0;}}while(0)
#define T_PERF(x) ((void)0)
static unsigned live,closed,spawn_fail,spawn_calls,config_calls;
static char *prog="partition";
static void *own(size_t n){void *p=calloc(1,n);assert(p);live++;return p;}
static char *dup(const char *s){char *p=own(strlen(s)+1);strcpy(p,s);return p;}
static void release(void *p){if(p){assert(live);live--;free(p);}}
static char **addLine(char **v,char *a){
    size_t n=0;if(v){while(v[n+1])n++;}else live++;
    v=realloc(v,(n+3)*sizeof(*v));assert(v);v[0]=NULL;v[n+1]=a;v[n+2]=NULL;return v;
}
static char **line(const char *s){return addLine(NULL,dup(s));}
static void freeLines(char **v,void (*f)(void *)){if(v){if(f)for(int i=1;v[i];i++)f(v[i]);release(v);}}
static void hash_free(void *p){release(p);}
static void proj_free(void *p){if(p){closed++;release(p);}}
typedef struct {char *pkey,*ekey,*emkey;} cmark;
#define EACHP(v,p) if(v)for(p=(v)+1;p<=(v)+2;p++)
typedef struct {char *name;int inherited;} ticker;
#define free release
#define strdup dup
#include "poly.h"
#include "progress.h"
static void inherited_done(ticker *t){
#include "inherit.h"
    abort();
}
static int check_finish(int e,int early){
    void *pathnames=own(8),*csets_in=early?own(8):NULL,*warned=early?own(8):NULL,*newpoly=own(8);
#include "check.h"
static int spawnvp(int mode,char *cmd,char **v){assert(mode==1&&!strcmp(cmd,"bk")&&!strcmp(v[1],"clone"));spawn_calls++;return spawn_fail;}
static void bk_setConfig(char *k,char *v){assert(!strcmp(k,"partial_check")&&!strcmp(v,"off"));config_calls++;}
static void safe_putenv(const char *fmt,const char *s){assert(!strcmp(fmt,"BK_CONFIG=%s")&&s);config_calls++;}
static char *fixture_getenv(const char *s){assert(!strcmp(s,"BK_CONFIG"));return "local";}
#define getenv fixture_getenv
#define SILENT 1
#define _P_WAIT 1
typedef struct {int flags;} Opts;
#include "clone.h"
#undef getenv
typedef struct {ticker *tick;void *empty;} options;
static int undo_cleanup(int rc,int partial){
    char **checkfiles=line("check"),**comp_list=addLine(NULL,"borrowed"),**nav=line("saved");
    char **filesNrevs=line("file|key"),**csetrevs=addLine(NULL,filesNrevs[1]+5),**sfiles=line("file");
    char *must_have=dup("key");options *opts=own(sizeof *opts);void *proj=own(1);
    opts->empty=own(1);opts->tick=own(sizeof(ticker));opts->tick->name=dup("progress");
    if(partial){freeLines(checkfiles,free);checkfiles=NULL;free(must_have);must_have=NULL;}
#include "undo.h"
int main(void){
    for(int i=0;i<64;i++){
        cmark *list=own(sizeof(*list)*3);
        list[1].pkey=dup("p1");list[1].ekey=dup("e1");list[2].pkey=dup("p2");list[2].emkey=dup("em2");
        poly_free_cmarks(list);poly_free_cmarks(NULL);assert(!live);
        ticker *t=own(sizeof(*t));t->name=dup("name");t->inherited=1;inherited_done(t);assert(!live);
        t=own(sizeof(*t));t->name=dup("name");progress_free(t);progress_free(NULL);assert(!live);
        assert(check_finish(0,0)==0&&!live);
        assert(check_finish(1,1)==1&&!live);
        Opts opts={1};spawn_fail=0;assert(partition_clone(&opts,"local-a","local-b",1)==0&&!live);
        spawn_fail=2;assert(partition_clone(&opts,"local-a","local-b",0)==1&&!live);
        assert(undo_cleanup(0,0)==0&&!live);
        assert(undo_cleanup(1,1)==1&&!live);
    }
    assert(spawn_calls==128&&closed==128&&config_calls==128);
    puts("PASS: actual local check, cmark, progress, partition and undo ownership (64 repetitions)");
}
C
case "${CLI_LOCAL_CLEANUP_SANITIZE:-0}" in
  0) set --;;
  1) set -- -fsanitize=undefined -fno-sanitize-recover=all;;
  2) set -- -fsanitize=address,undefined -fno-sanitize-recover=all -fno-omit-frame-pointer;;
  *) exit 2;;
esac
"${CC:-cc}" -std=gnu99 -O2 -g -D_FORTIFY_SOURCE=2 -Wall -Wextra -Werror -Wno-parentheses "$@" "$work/test.c" -o "$work/test"
if ! "$work/test" 2>"$work/diagnostics"; then cat "$work/diagnostics" >&2; exit 1; fi
