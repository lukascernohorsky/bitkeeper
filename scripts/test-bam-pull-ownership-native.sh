#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
trap 'exit 1' HUP INT TERM
awk '/^bam_pull_main\(int ac, char \*\*av\)/ {print "static int"; emit=1} emit {print} emit && /^}$/ {n++;emit=0} END {if(n!=1)exit 1}' src/bam.c > "$work/actual.h"
cat > "$work/fixture.c" <<'C'
#define _POSIX_C_SOURCE 200809L
#include <assert.h>
#include <errno.h>
#include <stdarg.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
enum outcome { EMPTY, READ_FAIL, ID_FAIL, WRITE_FAIL, OK, CLOSE_FAIL, NO_SERVER, DEFAULT_EMPTY };
static enum outcome mode;
static unsigned live, reads, writes, ids, locks;
static FILE *write_stream;
static void *own(size_t n) {void *p=malloc(n);assert(p);++live;return p;}
static char *copy(const char *s){size_t n=strlen(s)+1;char *p=own(n);memcpy(p,s,n);return p;}
static void release(void *p){if(p){assert(live);--live;free(p);}}
static char *aprintf(const char *fmt,...){char b[128];va_list ap;va_start(ap,fmt);int n=vsnprintf(b,sizeof(b),fmt,ap);va_end(ap);assert(n>=0&&(size_t)n<sizeof(b));return copy(b);}
static unsigned nLines(char **l){unsigned n=0;if(l)while(l[n+1])++n;return n;}
static char **addLine(char **l,char *v){unsigned n=nLines(l);if(!l)++live;l=realloc(l,(n+3)*sizeof(*l));assert(l);l[0]=NULL;l[n+1]=v;l[n+2]=NULL;return l;}
static void freeLines(char **l,void (*freep)(void *)){if(l){for(unsigned n=1;l[n];++n)freep(l[n]);release(l);}}
static int emptyLines(char **l){return !nLines(l);}
static int proj_cd2root(void){return 0;}
static int bp_hasBAM(void){return 1;}
static void bk_badArg(int c,char **av){(void)c;(void)av;abort();}
static char *bp_serverURL(char *unused){assert(!unused);return mode==NO_SERVER?NULL:copy("fixture");}
static char *bp_serverURL2ID(const char *url){assert(!strcmp(url,"fixture"));++ids;return mode==ID_FAIL?NULL:copy("fixture-id");}
static void cmdlog_lock(int flag){assert(flag==1);++locks;}
/* No command, network, or repository operation is executed by these adapters. */
static FILE *fixture_open(const char *command,const char *direction){
    assert(command && *command);
    if(!strcmp(direction,"r")){
        ++reads;if(mode==READ_FAIL){errno=EIO;return NULL;}
        FILE *f=tmpfile();assert(f);
        if(mode!=EMPTY&&mode!=DEFAULT_EMPTY)fputs("ordinary-key\n",f);
        rewind(f);return f;
    }
    assert(!strcmp(direction,"w"));++writes;
    if(mode==WRITE_FAIL){errno=EIO;return NULL;}
    write_stream=tmpfile();assert(write_stream);return write_stream;
}
static int fixture_close(FILE *f){
    int rc=0;
    if(f==write_stream){char b[64];rewind(f);assert(fgets(b,sizeof(b),f)&&!strcmp(b,"ordinary-key\n"));assert(!fgets(b,sizeof(b),f));write_stream=NULL;if(mode==CLOSE_FAIL)rc=7;}
    assert(!fclose(f));return rc;
}
#define MAXKEY 2048
#define BAM_DSPEC "fixture"
#define CMD_WRLOCK 1
#define streq(a,b) (!strcmp(a,b))
#define unless(x) if(!(x))
#define fnext(b,f) fgets(b,sizeof(b),f)
#define EACH(l) for(i=1;i<=(int)nLines(l);i++)
#define SYSRET(rc) (rc)
#define getopt(ac,av,opt,longopts) getopt(ac,av,opt)
#define popen fixture_open
#define pclose fixture_close
#define strdup copy
#define free release
#include "actual.h"
#undef popen
#undef pclose
#undef strdup
#undef free
int main(void){
    static const int expected[]={0,255,1,255,0,7,0,0};
    for(unsigned cycle=0;cycle<16;++cycle){
        for(mode=EMPTY;mode<=DEFAULT_EMPTY;++mode){
            char *argv[]={"bam",(mode==NO_SERVER||mode==DEFAULT_EMPTY)?"-a":"fixture",NULL};
            reads=writes=ids=locks=0;optind=0;
            assert(bam_pull_main(2,argv)==expected[mode]);
            assert(!live&&!write_stream);
            assert(reads==(mode!=NO_SERVER));assert(locks==(mode!=NO_SERVER));
            assert(ids==(mode==ID_FAIL||mode==WRITE_FAIL||mode==OK||mode==CLOSE_FAIL));
            assert(writes==(mode==WRITE_FAIL||mode==OK||mode==CLOSE_FAIL));
        }
    }
    return 0;
}
C
case ${BAM_PULL_SANITIZE:-0} in
  0) set --;;
  1) set -- -fsanitize=undefined -fno-sanitize-recover=all;;
  2) set -- -fsanitize=address,undefined -fno-sanitize-recover=all;;
  *) exit 2;;
esac
"${CC:-cc}" -std=gnu99 -O2 -Wall -Wextra -Werror -Wno-parentheses "$@" "$work/fixture.c" -o "$work/fixture"
rc=0
"$work/fixture" 2>"$work/diagnostics" || rc=$?
if [ "$rc" -ne 0 ]; then cat "$work/diagnostics" >&2; exit "$rc"; fi
echo 'PASS: actual BAM pull ownership on 128 ordinary success and failure paths (inert adapters)'
