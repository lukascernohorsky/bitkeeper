#!/bin/sh
# Actual setup entry prefix through the first repository probe; no real repo or daemon.
set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
trap 'exit 1' HUP INT TERM
# Keep the print-only branch and all statements up to the first proj_init.
awk '/^\tif \(print\) \{/ {p=1;n++} p&&/^\tif \(\(proj = proj_init\(package_path\)\)/ {m++;exit} p {print} END{if(n!=1||m!=1)exit 1}' src/setup.c > "$work/prefix.h"
awk '/^chk_host\(void\)/ {print "int";p=1;n++} p {print} p&&/^}/ {exit} END{if(n!=1)exit 1}' src/sane.c > "$work/host.h"
cat > "$work/fixture.c" <<'C'
#define _POSIX_C_SOURCE 200809L
#include <assert.h>
#include <ctype.h>
#include <setjmp.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#define unless(x) if(!(x))
#define streq(a,b) (!strcmp(a,b))
#define strneq(a,b,n) (!strncmp(a,b,n))
static unsigned owned, host_checks, prints, next_stage;
static char *hostname;
static char *sccs_gethost(void){host_checks++;return hostname;}
#include "host.h"
typedef struct {int fixture;} MDBM;
static void *own(size_t n){void *p=calloc(1,n);assert(p);owned++;return p;}
static char *copy(const char *s){size_t n=strlen(s)+1;char *p=own(n);memcpy(p,s,n);return p;}
static void release(void *p){if(p){assert(owned);owned--;free(p);}}
static void mdbm_close(MDBM *m){assert(m&&m->fixture==1);release(m);}
static MDBM *mkconfig(FILE *f,MDBM *m,int verbose){assert(f==stdout&&verbose==0);prints++;return m;}
static jmp_buf command_exit;
static void mock_exit(int rc) __attribute__((noreturn));
static void mock_exit(int rc){longjmp(command_exit,rc+1);}
#define exit mock_exit
#define usage() mock_exit(3)
#define free release
static int prefix(int print,char *config_path,MDBM *flist,char **av){
 char *package_path=0;int optind=1,verbose=0,sccs_compat=1;
#pragma GCC diagnostic push
#pragma GCC diagnostic ignored "-Wparentheses"
#include "prefix.h"
#pragma GCC diagnostic pop
 /* Represents the next repository stage, which is not executed here. */
 assert(package_path&&*package_path);assert(sccs_compat==0||getenv("BK_REGRESSION"));
 next_stage++;
 if(config_path)free(config_path);
 if(flist)mdbm_close(flist);
 return 0;
}
#undef free
#undef exit
static int run_prefix(int print,int supplied_config,int supplied_fields,char **av){
 char *config_path=supplied_config?copy("fixture.conf"):NULL;MDBM *flist=supplied_fields?own(sizeof(*flist)):NULL;
 if(flist)flist->fixture=1;
 return prefix(print,config_path,flist,av);
}
static int invoke(int print,int supplied_config,int supplied_fields,char **av){
 int rc=setjmp(command_exit);return rc?rc-1:run_prefix(print,supplied_config,supplied_fields,av);
}
int main(void){
 char *args[]={"setup","target",NULL},*defaults[]={"setup",NULL};
 for(unsigned i=0;i<64;i++){
  const char *invalid[]={"host","localhost","localhost.example.invalid",NULL};
  for(unsigned h=0;h<sizeof(invalid)/sizeof(*invalid);h++){
   hostname=(char*)invalid[h];host_checks=prints=next_stage=0;
   assert(invoke(0,1,1,args)==1&&!owned&&host_checks==1&&!prints&&!next_stage);
   host_checks=prints=next_stage=0;assert(invoke(0,0,0,defaults)==1&&!owned&&host_checks==1&&!prints&&!next_stage);
   host_checks=prints=next_stage=0;assert(invoke(1,0,1,defaults)==0&&!owned&&!host_checks&&prints==1&&!next_stage);
  }
  /* An ordinary qualified name and the existing warning-only localdomain
   * case still reach the next stage (no repository work in this fixture). */
  const char *valid[]={"host.example.invalid","host.localdomain"};
  for(unsigned h=0;h<sizeof(valid)/sizeof(*valid);h++){
   hostname=(char*)valid[h];host_checks=prints=next_stage=0;
   assert(invoke(0,1,1,args)==0&&!owned&&host_checks==1&&!prints&&next_stage==1);
  }
 }
 return 0;
}
C
case ${SETUP_HOST_SANITIZE:-0} in
 0) set --;; 1) set -- -fsanitize=undefined -fno-sanitize-recover=all;;
 2) set -- -fsanitize=address,undefined -fno-sanitize-recover=all;; *) exit 2;;
esac
"${CC:-cc}" -std=gnu99 -O2 -Wall -Wextra -Werror "$@" "$work/fixture.c" -o "$work/fixture"
"$work/fixture" >/dev/null 2>"$work/diag" || { tail -20 "$work/diag" >&2; exit 1; }
echo 'PASS: actual setup host validation before repository probe; read-only print unchanged'
