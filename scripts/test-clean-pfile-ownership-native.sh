#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
trap 'exit 1' HUP INT TERM
awk '/^free_pfile\(pfile \*pf\)/ {print "static void"; emit=1}
     /^sccs_clean\(sccs \*s, u32 flags\)/ {print "static int"; emit=1}
     emit {print} emit && /^}$/ {n++;emit=0} END {if(n!=2)exit 1}' src/slib.c > "$work/actual.h"
cat > "$work/fixture.c" <<'C'
#define _POSIX_C_SOURCE 200809L
#include <assert.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdint.h>
#include <sys/stat.h>
typedef unsigned u32;
typedef unsigned ser_t;
typedef struct {char *oldrev,*newrev,*iLst,*xLst,*mRev;u32 magic:1,formatErr:1;} pfile;
typedef struct {int state,keywords,mode;char *gfile,*symlink;void *proj;} sccs;
typedef void project;
typedef struct {int out_header,flags;} df_opt;
static unsigned live, unlinks, diff_calls, printed;
static int magic, diff_result, temp_failure;
static char *ownrev(const char *s){size_t n=strlen(s)+1;char *p=malloc(n);assert(p);++live;memcpy(p,s,n);return p;}
static void release(void *p){if(p){assert(live);--live;free(p);}}
static int sccs_read_pfile(sccs *s,pfile *pf){(void)s;memset(pf,0,sizeof(*pf));pf->oldrev=ownrev("1.1");pf->newrev=ownrev("1.2");pf->magic=magic;return 0;}
#define MAXPATH 512
#define S_PFILE 1
#define S_GFILE 2
#define S_SFILE 4
#define HAS_PFILE(s) ((s)->state&S_PFILE)
#define HAS_GFILE(s) ((s)->state&S_GFILE)
#define HAS_SFILE(s) ((s)->state&S_SFILE)
#define HASGRAPH(s) HAS_SFILE(s)
#define HAS_KEYWORDS(s) ((s)->keywords)
#define WRITABLE(s) ((s)->mode&0200)
#define CLEAN_CHECKONLY 1
#define CLEAN_SHUTUP 2
#define CLEAN_SKIPPATH 4
#define PRINT 8
#define SILENT 1
#define GET_EXPAND 1
#define BITKEEPER(s) 0
#define CSET(s) 0
#define MODE(s,d) ((s)->mode)
#define PATHNAME(s,d) ("fixture")
#define SYMLINK(s,d) ("fixture")
#define unless(x) if(!(x))
#define verbose(x) ((void)0)
#define T_SCCS(...) ((void)0)
#define streq(a,b) (!strcmp(a,b))
#define bzero(p,n) memset(p,0,n)
static void unlinkGfile(sccs *s){++unlinks;s->state&=~S_GFILE;}
static ser_t sccs_top(sccs *s){(void)s;return 1;}
static int _hasDiffs(sccs *s,ser_t d,int mode,int z,pfile *pf){(void)s;assert(d==1&&mode==GET_EXPAND&&!z&&!strcmp(pf->oldrev,"+")&&!strcmp(pf->newrev,"?"));++diff_calls;return diff_result;}
static void sccs_diffs(sccs *s,int a,int b,df_opt *opt,FILE *f){(void)s;(void)f;assert(!a&&!b&&opt->out_header&&opt->flags==SILENT);++printed;}
static ser_t findrev(sccs *s,char *r){(void)s;assert(!strcmp(r,"1.1"));return 1;}
static int sameFileType(sccs *s,ser_t d){(void)s;return d==1;}
static const char *mode2FileType(int m){(void)m;return "regular";}
static int proj_isComponent(project *p){(void)p;return 0;}
static project *proj_product(project *p){return p;}
static char *relativeName(sccs *s,int a,project *p){(void)a;(void)p;return s->gfile;}
static void xfile_delete(const char *p,char c){(void)p;assert(c=='p');}
static int bktmp(char *p){assert(temp_failure);p[0]=0;return 0;}
static int sccs_hasDiffs(sccs *s,int a,int b){(void)s;(void)a;(void)b;abort();}
static int diff_gfile(sccs *s,pfile *pf,int a,char *p){(void)s;(void)pf;(void)a;(void)p;abort();}
static void pdiffs(char *a,char*b,char*c,FILE*f){(void)a;(void)b;(void)c;(void)f;abort();}
static int fixture_unlink(const char *p){(void)p;abort();}
#define unlink fixture_unlink
#define free release
#include "actual.h"
#undef free
#undef unlink
int main(void){
    for(int rep=0;rep<16;++rep){
        for(int p=0;p<=1;++p)for(int diff=-1;diff<=1;++diff)for(int check=0;check<=1;++check){
            sccs s={S_SFILE|S_GFILE|(p?S_PFILE:0),1,S_IFREG|0200,"fixture",0,0};
            magic=1;diff_result=diff;unlinks=diff_calls=printed=0;
            assert(sccs_clean(&s,(check?CLEAN_CHECKONLY:0)|PRINT)==(diff?1:0));
            assert(!live&&diff_calls==1&&unlinks==(unsigned)(!check&&!diff)&&printed==(unsigned)(diff>0));
        }
        for(int check=0;check<=1;++check){
            sccs s={S_SFILE|S_GFILE|S_PFILE,0,S_IFREG|0200,"fixture",0,0};
            magic=0;temp_failure=1;unlinks=diff_calls=printed=0;
            assert(sccs_clean(&s,check?CLEAN_CHECKONLY:0)==1);
            assert(!live&&!unlinks&&!diff_calls&&!printed);
        }
    }
    return 0;
}
C
case ${CLEAN_PFILE_SANITIZE:-0} in
  0) set --;;
  1) set -- -fsanitize=undefined -fno-sanitize-recover=all;;
  2) set -- -fsanitize=address,undefined -fno-sanitize-recover=all;;
  *) exit 2;;
esac
"${CC:-cc}" -std=gnu99 -D_DEFAULT_SOURCE -O2 -Wall -Werror -Wno-parentheses "$@" "$work/fixture.c" -o "$work/fixture"
rc=0
"$work/fixture" 2>"$work/diagnostics" || rc=$?
if [ "$rc" -ne 0 ]; then cat "$work/diagnostics" >&2; exit "$rc"; fi
echo 'PASS: actual clean pfile ownership, ordinary cleanup and check-only (224 cases)'
