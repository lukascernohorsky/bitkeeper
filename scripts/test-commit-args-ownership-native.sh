#!/bin/sh
# Actual option parsing and early cleanup, without invoking repository commands.
set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
trap 'exit 1' HUP INT TERM
awk '/^commit_main\(/ {print "static int";p=1} p && /\/\* The saved arguments are only used by nested_each\(\). \*\// {p=0;print "freeLines(nav, free); return 0;"} p {print} /^args_error:/ {q=1} q {print} q && /^}/ {exit}' src/commit.c > "$work/commit.h"
cat > "$work/test.c" <<'C'
#define _GNU_SOURCE
#include <assert.h>
#include <setjmp.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#define unless(x) if(!(x))
#define EACH(v) for(i=1;(v)&&v[i];i++)
#define streq(a,b) (!strcmp(a,b))
#define strieq(a,b) (!strcasecmp(a,b))
#define T_PERF(x) ((void)0)
#define MAXPATH 256
#define MAXLINE 256
#define DELTA_CFILE 1
#define DELTA_DONTASK 2
#define ADMIN_NEWTAG 1
#define CMD_NESTED_WRLOCK 1
#define DS_PENDING 1
#define DS_EDITED 2
typedef struct {int force,quiet,resync,standalone,import,ci;} c_opts;
typedef struct {const char *name;int val;} longopt;
static const char *prog="commit";
static unsigned live,nested_calls,lock_calls;
static char *own(const char *s){char *p=strdup(s);assert(p);live++;return p;}
static void release(void *p){if(p){assert(live);live--;free(p);}}
static char **addLine(char **v,char *s){
    size_t n=0;if(v){while(v[n+1])n++;}else live++;
    v=realloc(v,(n+3)*sizeof(*v));assert(v);v[0]=NULL;v[n+1]=s;v[n+2]=NULL;return v;
}
static char **unshiftLine(char **v,char *s){
    v=addLine(v,s);size_t n=0;while(v[n+1])n++;
    memmove(v+2,v+1,(n-1)*sizeof(*v));v[1]=s;return v;
}
static void freeLines(char **v,void (*f)(void *)){if(v){for(size_t n=1;v[n];n++)f(v[n]);release(v);}}
static int idx,optind,scenario,exit_status;
static char *optarg;
static jmp_buf quit;
typedef struct {int code;char *arg;} opt;
static opt events[8];
static int fake_getopt(int ac,char **av,const char *s,longopt *l){(void)ac;(void)av;(void)s;(void)l;optarg=events[idx].arg;return events[idx++].code;}
static char **bk_saveArg(char **v,char **av,int c){(void)av;(void)c;return addLine(v,own("saved"));}
static int comments_save(char *s){return s&&scenario==3;}
static char *fullname(char *s,int f){(void)f;return scenario==4?NULL:own(s);}
static int comments_savefile(char *s){assert(s);return scenario==5;}
static int sccs_badTag(char *s,int f){assert(s&&f);return scenario==6;}
static void trigger_setQuiet(int q){(void)q;}
static int bk_nested2root(int s){return !s&&(scenario==10||scenario==11);}
static int proj_isComponent(int n){assert(!n);return scenario==9;}
static void cmdlog_lock(int f){assert(f==CMD_NESTED_WRLOCK);lock_calls++;}
static char **modified_pending(int f){assert(f);return addLine(NULL,own("PRODUCT"));}
static int nested_each(int q,char **v,char **a){assert(v&&a&&q==1&&!strcmp(v[1],"bk"));nested_calls++;return 0;}
static _Noreturn void fake_exit(int status){exit_status=status;longjmp(quit,1);}
static void bk_badArg(int c,char **v){assert(c&&v);fake_exit(3);}
static void usage(void){fake_exit(3);}
#define getopt fake_getopt
#define strdup own
#define free release
#define exit fake_exit
#include "commit.h"
#undef exit
#undef free
#undef strdup
#undef getopt
static void run(int n,int a,char *arg,int b,char *barg,int expected){
    char *av[]={"commit",NULL,NULL};scenario=n;idx=0;optind=1;
    events[0]=(opt){'q',NULL};events[1]=(opt){a,arg};events[2]=(opt){b,barg};
    events[3]=(opt){-1,NULL};
    int expect_exit=(n==4||n==5||n==6||n==12||n==13);
    if(!setjmp(quit)){int rc=commit_main(1,av);assert(!expect_exit&&rc==expected);}
    else assert(expect_exit&&exit_status==expected);
    assert(!live);
}
int main(void){
    for(int k=0;k<32;k++){
        run(1,'s',NULL,-1,NULL,1);
        run(2,'S',"tag",-1,NULL,1);
        run(3,'y',"comment",-1,NULL,1);
        run(4,'Y',"comments",-1,NULL,1);
        run(5,'Y',"comments",-1,NULL,1);
        run(6,300,"tag",-1,NULL,1);
        run(7,'s',"PRODUCT",'S',NULL,1);
        run(8,'s',"other",-1,NULL,1);
        run(9,300,"tag",-1,NULL,1);
        run(10,'l',"local-list",-1,NULL,1);
        run(11,'y',"comment",-1,NULL,0);
        run(12,290,NULL,'R',NULL,3);
        run(13,999,NULL,-1,NULL,3);
    }
    assert(nested_calls==32&&lock_calls==32);
    puts("PASS: actual commit early option cleanup, 13 ordinary paths (32 repetitions)");
}
C
case "${COMMIT_ARGS_SANITIZE:-0}" in
  0) set --;;
  1) set -- -fsanitize=undefined -fno-sanitize-recover=all;;
  2) set -- -fsanitize=address,undefined -fno-sanitize-recover=all -fno-omit-frame-pointer;;
  *) exit 2;;
esac
"${CC:-cc}" -std=gnu11 -O2 -g -D_FORTIFY_SOURCE=2 -Wall -Wextra -Werror -Wno-unused-variable -Wno-unused-but-set-variable "$@" "$work/test.c" -o "$work/test"
if ! "$work/test" 2>"$work/diagnostics"; then cat "$work/diagnostics" >&2; exit 1; fi
