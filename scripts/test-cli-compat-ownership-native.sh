#!/bin/sh
# Exact production wrapper and debug output code, ordinary local argv only.
set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
trap 'exit 1' HUP INT TERM
sed -n '/^private struct compat_argv {/,$p' src/sccs.c > "$work/compat.h"
awk '/^debugargs_main\(int ac, char \*\*av\)/ {print "int";p=1;n++} p {print} p&&/^}/ {exit} END{if(n!=1)exit 1}' src/bkd_misc.c > "$work/debug.h"
awk '/^bk_cleanup\(int ret\)/{in_cleanup=1} in_cleanup&&/^\ttrace_free\(\);/{p=1} p {print} p&&/^\treturn \(ret\);/{m++;exit} END{if(m!=1)exit 1}' src/bk.c > "$work/cleanup.h"
cat > "$work/test.c" <<'C'
#define _POSIX_C_SOURCE 200809L
#include <assert.h>
#include <setjmp.h>
#include <stdarg.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#define private static
#define unless(x) if(!(x))
#define streq(a,b) (!strcmp(a,b))
static unsigned count, attempts, fail_at, calls, traces;
static void *owners[32];
static void *tracked(void *p){assert(p&&count<32);owners[count++]=p;return p;}
static void *alloc(size_t n){if(++attempts==fail_at)return NULL;return tracked(malloc(n));}
static void *zalloc(size_t n,size_t size){if(++attempts==fail_at)return NULL;return tracked(calloc(n,size));}
static void release(void *p){if(!p)return;unsigned i;for(i=0;i<count&&owners[i]!=p;i++);assert(i<count);owners[i]=owners[--count];free(p);}
static jmp_buf command_exit;
static int status, early_exit, kind, requested;
static char file[]= "ordinary file";
static char option[]= "-q";
static char *borrowed[]={file, option};
static char *args0[]={"compat",NULL};
static char *args1[]={"compat",file,NULL};
static char *args2[]={"compat",file,option,NULL};
static char **args[]={args0,args1,args2};
static int delegate(int ac,char **av,int is_admin){
 int prefix=is_admin?2:3;
 assert(count==2&&ac==requested+prefix-1&&streq(av[0],is_admin?"admin":"delta"));
 assert(streq(av[1],is_admin?"-hhh":kind==0?"-lf":"-uf"));
 if(!is_admin)assert(streq(av[2],"-Y"));
 for(int i=1;i<requested;i++)assert(av[prefix+i-1]==borrowed[i-1]);
 assert(av[ac]==NULL);calls++;
 if(early_exit)longjmp(command_exit,9);
 return status;
}
static int delta_main(int ac,char **av){assert(kind!=2);return delegate(ac,av,0);}
static int admin_main(int ac,char **av){assert(kind==2);return delegate(ac,av,1);}
#define malloc alloc
#define calloc zalloc
#define free release
#pragma GCC diagnostic push
#pragma GCC diagnostic ignored "-Wparentheses"
#include "compat.h"
#pragma GCC diagnostic pop
#undef calloc
#undef malloc
static void trace_free(void){traces++;}
static int finish(int ret){
#include "cleanup.h"
}
static char result[256];
static int capture(const char *fmt,...){size_t n=strlen(result);va_list ap;va_start(ap,fmt);int rc=vsnprintf(result+n,sizeof(result)-n,fmt,ap);va_end(ap);assert(rc>=0&&(size_t)rc<sizeof(result)-n);return rc;}
/* Ordinary display of arguments. No remote invocation or daemon required. */
static char *shellquote(char *s){if(streq(s,file))return tracked(strdup("\"ordinary file\""));return tracked(strdup(s));}
static char *proj_cwd(void){return "/fixture";}
static char *start_cwd;
static char *fgetline(FILE *f){assert(f==stdin);return NULL;}
#define printf capture
#pragma GCC diagnostic push
#pragma GCC diagnostic ignored "-Wparentheses"
#include "debug.h"
#pragma GCC diagnostic pop
#undef printf
#undef free
static int invoke(int (*fn)(int,char **),int ac,char **av){int jumped=setjmp(command_exit);return jumped?finish(jumped):fn(ac,av);}
int main(void){
 int (*wrappers[])(int,char **)={deledit_main,delget_main,val_main};
 for(int rep=0;rep<64;rep++){
  for(kind=0;kind<3;kind++)for(requested=1;requested<=3;requested++){
   char **av=args[requested-1];
   for(status=0;status<=2;status++){
    attempts=fail_at=early_exit=calls=0;
    assert(invoke(wrappers[kind],requested,av)==status&&!count&&calls==1&&!compat_args);
   }
   attempts=fail_at=calls=0;traces=0;early_exit=1;
   assert(invoke(wrappers[kind],requested,av)==9&&!count&&calls==1&&!compat_args&&traces==1);
   assert(finish(9)==9&&!count&&!compat_args);
   for(fail_at=1;fail_at<=2;fail_at++){
    attempts=calls=early_exit=0;
    assert(invoke(wrappers[kind],requested,av)==1&&!count&&!calls&&!compat_args);
   }
   fail_at=0;
   assert(streq(av[0],"compat")&&streq(file,"ordinary file")&&streq(option,"-q"));
  }
  char *d[]={"debugargs",file,option,NULL};
  result[0]=0;start_cwd=NULL;assert(!debugargs_main(3,d)&&!count);
  assert(streq(result,"0: debugargs\n1: \"ordinary file\"\n2: -q\ncwd: /fixture\n"));
  result[0]=0;start_cwd="/start";assert(!debugargs_main(3,d)&&!count);
  assert(streq(result,"0: debugargs\n1: \"ordinary file\"\n2: -q\ncwd: /fixture\nstart_cwd: /start\n"));
 }
 return 0;
}
C
case ${CLI_COMPAT_SANITIZE:-0} in
 0) set --;; 1) set -- -fsanitize=undefined -fno-sanitize-recover=all;;
 2) set -- -fsanitize=address,undefined -fno-sanitize-recover=all;; *) exit 2;;
esac
"${CC:-cc}" -std=gnu99 -O2 -Wall -Wextra -Werror -Wno-unused-parameter "$@" "$work/test.c" -o "$work/test"
"$work/test" >"$work/out" 2>"$work/diag" || { tail -20 "$work/diag" >&2; exit 1; }
echo 'PASS: actual SCCS compatibility argv return/cleanup and local diagnostic argument ownership (3456 dispatches, 128 diagnostic calls)'
