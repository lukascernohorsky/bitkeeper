#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
trap 'exit 1' HUP INT TERM
awk '/^private struct  \{/ {p=1} p==1 {print} /^} opts;/ {p=0;n++} /^grep_main\(int ac, char \*\*av\)/ {print "static int";p=2} p==2 {print} p==2 && /^}/ {n++;p=0} END {if(n!=2)exit 1}' src/grep.c > "$work/grep.h"
cat > "$work/test.c" <<'C'
#include <assert.h>
#include <ctype.h>
#include <setjmp.h>
#include <stdarg.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#define private static
#define unless(x) if(!(x))
#define streq(a,b) (!strcmp(a,b))
typedef uint32_t u32;
typedef size_t PCRE2_SIZE;
typedef int pcre2_code;
#define PCRE2_CASELESS 1
#define PCRE2_ANCHORED 2
#define PCRE2_ENDANCHORED 4
#define GET_RELPATH 1
#define GET_LINENUM 2
#define GET_MODNAME 4
#define GET_PREFIXDATE 8
#define GET_REVNUMS 16
#define GET_SERIAL 32
#define GET_USER 64
static unsigned live,vector_count,spawned;
static int compile_fail,spawn_fail,run_fail,close_fail,exit_status;
static int optind; static char *optarg; static jmp_buf env;
static const char *expected;
static void *own(size_t n) {void *p=malloc(n);assert(p);++live;return p;}
static void release(void *p){if(p){assert(live);--live;free(p);}}
static char *aprintf(const char *fmt,...){char b[128];va_list a;va_start(a,fmt);int n=vsnprintf(b,sizeof b,fmt,a);va_end(a);assert(n>=0 && n<(int)sizeof b);char *p=own(n+1);memcpy(p,b,n+1);return p;}
static char **addLine(char **v,char *a){if(!v){v=own(16*sizeof *v);vector_count=0;v[0]=NULL;}assert(vector_count<14);v[++vector_count]=a;v[vector_count+1]=NULL;return v;}
static unsigned nLines(char **v){assert(v);return vector_count;}
static void freeLines(char **v,void (*fn)(void *)){assert(!fn);release(v);}
static int fixture_getopt(int ac,char **av,const char *opts,void *unused){(void)opts;(void)unused;if(optind>=ac||av[optind][0]!='-')return EOF;char c=av[optind++][1];assert(c=='r'||c=='R'||c=='c'||c=='q');optarg=c=='q'?NULL:av[optind++];return c;}
static int annotate_args(int flags,const char *s){(void)s;return flags;}
static void bk_badArg(int c,char **v){(void)c;(void)v;abort();}
static void usage(void){abort();}
static pcre2_code *regex_compile(const char *pat,uint32_t flags,int *err,size_t *off){assert(!strcmp(pat,"pattern")&&!flags);(void)err;(void)off;return compile_fail?NULL:own(sizeof(pcre2_code));}
static void pcre2_code_free(pcre2_code *p){release(p);}
static int fixture_putenv(const char *s){assert(!strcmp(s,"BK_PRINT_EACH_NAME=YES"));return 0;}
static FILE *popenvp(char **v,const char *mode){assert(!strcmp(v[0],"bk")&&!strcmp(mode,"r"));unsigned found=0;for(unsigned i=0;v[i];i++)if(!strcmp(v[i],expected))found++;assert(found==1);spawned++;return spawn_fail?NULL:stdin;}
static int fixture_pclose(FILE *f){assert(f==stdin);return close_fail;}
static int doit(FILE *f,pcre2_code *re);
static __attribute__((noreturn)) void fixture_exit(int code){exit_status=code;longjmp(env,1);}
#define getopt fixture_getopt
#define putenv fixture_putenv
#define pclose fixture_pclose
#define free release
#define exit fixture_exit
#include "grep.h"
#undef exit
#undef free
static int doit(FILE *f,pcre2_code *re){assert(f==stdin&&re);opts.found=1;return run_fail;}
static void check(char **av,int ac,int status,unsigned want_spawn){memset(&opts,0,sizeof opts);optind=1;spawned=0;if(!setjmp(env))grep_main(ac,av);assert(exit_status==status && spawned==want_spawn && live==0);}
int main(void){
 char *r[]={"grep","-r","1.1","-r","1.2","pattern","file",NULL};
 char *g[]={"grep","-c","today","-R","1.1..1.2","pattern","file",NULL};
 char *mix[]={"grep","-r","1.2","-R","1.1..1.2","pattern","file",NULL};
 for(unsigned i=0;i<32;i++){
  expected="-r1.2";check(r,7,0,1);expected="-R1.1..1.2";check(g,7,0,1);
  compile_fail=1;check(g,7,2,0);compile_fail=0;
  check(mix,7,2,0);spawn_fail=1;check(g,7,2,1);spawn_fail=0;
  run_fail=2;check(g,7,2,1);run_fail=0;close_fail=1;check(g,7,2,1);close_fail=0;
 }
 return 0;
}
C
case ${QUERY_OPTIONS_SANITIZE:-0} in
 0) set --;;
 1) set -- -fsanitize=undefined -fno-sanitize-recover=all;;
 2) set -- -fsanitize=address,undefined -fno-sanitize-recover=all;;
 *) exit 2;;
esac
"${CC:-cc}" -std=gnu99 -O2 -Wall -Wextra -Werror "$@" "$work/test.c" -o "$work/test"
"$work/test"
echo 'PASS: actual grep option ownership for repeated revision/date/range and ordinary command outcomes'
