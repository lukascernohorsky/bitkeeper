#!/bin/sh
# Test actual final setup path and stream policy with ordinary inert stages.
set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
trap 'exit 1' HUP INT TERM
awk '/^\tstatus = sys\("bk", "commit", "-S",/ {p=1;n++} p&&/^err:/ {m++;exit} p {print} END{if(n!=1||m!=1)exit 1}' src/setup.c > "$work/final.h"
cat > "$work/fixture.c" <<'C'
#define _POSIX_C_SOURCE 200809L
#include <assert.h>
#include <stdarg.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/wait.h>
#define unless(x) if(!(x))
#define SYS NULL
#define NFILES_PROD 8
#define NFILES_SA 6
#define NFILES_COMP 4
typedef struct {unsigned tot,usr;} filecnt;
static unsigned live, commits, roots, scans, attaches, resets, updates, receipts, copies;
static int fail_commit, fail_root, fail_attach, tty_bits, gui, notty, no_root;
static char cwd[80], receipt[160];
static char *copy(const char *s){char *p=strdup(s);assert(p);live++;copies++;return p;}
static void release(void *p){if(p){assert(live);live--;free(p);}}
static int sys(const char *bk,const char *op,...){assert(!strcmp(bk,"bk"));if(!strcmp(op,"commit")){commits++;return fail_commit?1<<8:0;}assert(!strcmp(op,"attach"));attaches++;return fail_attach?2<<8:0;}
static int proj_cd2root(void){assert(commits==1);roots++;if(fail_root)return 1;strcpy(cwd,"/fixture/canonical/component");return 0;}
static void enableFastPendingScan(void){assert(roots==1);scans++;}
static int unlink(const char *s){assert(!strcmp(s,"BitKeeper/log/COMPONENT"));return 0;}
static int fixture_isatty(int fd){assert(fd>=0&&fd<=2);return !!(tty_bits&(1<<fd));}
static char *fixture_getenv(const char *s){if(!strcmp(s,"BK_GUI"))return gui?"YES":NULL;assert(!strcmp(s,"BK_NOTTY"));return notty?"1":NULL;}
static char *proj_cwd(void){assert(roots==1&&!fail_root);return no_root?"":cwd;}
static void proj_reset(int zero){assert(!zero&&roots==1&&scans==1);resets++;}
static void repo_nfilesUpdate(filecnt *nf){assert(resets==1&&nf->usr==1);assert(nf->tot==(attaches?NFILES_COMP: NFILES_SA)||(!attaches&&nf->tot==NFILES_PROD));updates++;strcpy(cwd,"/fixture/canonical");}
static int fixture_fprintf(FILE *f,const char *fmt,...){assert(f==stderr);if(!strcmp(fmt,"setup: repository successfully created: %s\n")){assert(updates==1);va_list ap;va_start(ap,fmt);int rc=vsnprintf(receipt,sizeof(receipt),fmt,ap);va_end(ap);assert(rc>0&&rc<(int)sizeof(receipt));receipts++;}return 0;}
#define getenv fixture_getenv
#define isatty fixture_isatty
#define strdup copy
#define free release
#define fprintf fixture_fprintf
static int final_stage(int product,int in_prod,int noCommit){
 int status;filecnt nf;char *created_root=NULL,*config_path=NULL;
 (void)created_root;(void)&copy;(void)&fixture_getenv;(void)&fixture_isatty;(void)&proj_cwd;
#include "final.h"
}
#undef fprintf
#undef strdup
#undef free
#undef isatty
#undef getenv
static void reset(void){assert(!live);commits=roots=scans=attaches=resets=updates=receipts=copies=0;receipt[0]=cwd[0]=0;fail_commit=fail_root=fail_attach=gui=notty=no_root=0;tty_bits=7;}
static void ok(int expect_receipt,int product,int in_prod,int no_commit){assert(final_stage(product,in_prod,no_commit)==0&&commits==1&&roots==1&&scans==1&&attaches==(unsigned)in_prod&&resets==1&&updates==1&&!live);assert(receipts==(unsigned)expect_receipt&&copies==(unsigned)expect_receipt);if(expect_receipt)assert(!strcmp(receipt,"setup: repository successfully created: /fixture/canonical/component\n"));}
int main(void){
 for(unsigned i=0;i<64;i++){
  for(int mode=0;mode<4;mode++)for(int bits=0;bits<8;bits++){
   reset();tty_bits=bits;ok(bits==7,mode==1,mode>=2,mode==3);
  }
  reset();gui=1;ok(0,0,0,0);
  reset();notty=1;ok(0,0,0,0);
  reset();no_root=1;ok(0,0,0,0);
  reset();fail_commit=1;assert(final_stage(0,0,0)==1&&commits==1&&!roots&&!updates&&!receipts&&!copies&&!live);
  reset();fail_root=1;assert(final_stage(0,0,0)==1&&commits==1&&roots==1&&!updates&&!receipts&&!copies&&!live);
  reset();fail_attach=1;assert(final_stage(0,1,0)==1&&commits==1&&roots==1&&attaches==1&&!updates&&!receipts&&!copies&&!live);
 }
 return 0;
}
C
case ${SETUP_RECEIPT_SANITIZE:-0} in
 0) set --;; 1) set -- -fsanitize=undefined -fno-sanitize-recover=all;;
 2) set -- -fsanitize=address,undefined -fno-sanitize-recover=all;; *) exit 2;;
esac
"${CC:-cc}" -std=gnu99 -O2 -Wall -Wextra -Werror "$@" "$work/fixture.c" -o "$work/fixture"
"$work/fixture"
echo 'PASS: actual setup completion, component root and terminal-only receipt policy'
