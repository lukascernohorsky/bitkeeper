#!/bin/sh
# Exercise the actual -G option and output-directory selection snippets.
set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
trap 'exit 1' HUP INT TERM
source_file=${GET_OUTPUT_SOURCE:-src/get.c}
awk '/int[ \t]+Gname = 0;/ {emit=1} /char[ \t]+realname\[MAXPATH\]/ {emit=0; found++} emit {print} END {if(found!=1) exit 1}' "$source_file" > "$work/decl.h"
awk '/case '\''G'\'':/ {emit=1; found++} emit && /break;/ {emit=0} emit && !/case '\''G'\'':/ {print} END {if(found!=1) exit 1}' "$source_file" > "$work/opt.h"
awk '/if \(Gname && isdir\(Gout\)\)/ {emit=1; found++} emit {print} emit && /^\t}/ {emit=0} END {if(found!=1) exit 1}' "$source_file" > "$work/dir.h"
cat > "$work/fixture.c" <<'C'
#define _GNU_SOURCE
#include <assert.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#define MAXPATH 1024
static unsigned live;
static int dirs;
static int isdir(const char *text) { return dirs && strcmp(text, "filename") != 0; }
static __attribute__((unused)) char *tracked_strdup(const char *s) {
    char *p = strdup(s); assert(p); ++live; return p;
}
#define strdup tracked_strdup
static void check(char **options, size_t count, int directory) {
#include "decl.h"
    dirs=directory;
    for (size_t i=0; i<count; ++i) {
        char *optarg=options[i];
#include "opt.h"
    }
#include "dir.h"
    if (!count) { assert(!Gname && !gdir && !live); return; }
    char *last=options[count-1];
    if (directory) {
        assert(!strcmp(gdir,last) && !Gout[0]);
        /* The buffer is reused for every output file. */
        assert(snprintf(Gout,sizeof Gout,"%s/%s",gdir,"one")>0);
        assert(!strcmp(gdir,last));
        assert(snprintf(Gout,sizeof Gout,"%s/%s",gdir,"two")>0);
        assert(!strcmp(gdir,last));
        assert(!live && gdir==last);
    } else {
        assert(!gdir && !strcmp(Gout,last) && !live);
    }
}
int main(void) {
    char a[]="subdir", b[]="other directory", f[]="filename";
    char *one[]={a}, *repeat[]={a,b}, *file[]={f};
    for(unsigned i=0;i<64;++i) {
        check(NULL,0,0);
        check(one,1,1);
        check(repeat,2,1);
        check(file,1,0);
    }
    return 0;
}
C
case ${GET_OUTPUT_SANITIZE:-0} in
 0) set --;;
 1) set -- -fsanitize=undefined -fno-sanitize-recover=all;;
 2) set -- -fsanitize=address,undefined -fno-sanitize-recover=all;;
 *) exit 2;;
esac
"${CC:-cc}" -std=gnu99 -O2 -Wall -Wextra -Werror "$@" "$work/fixture.c" -o "$work/fixture"
"$work/fixture"
echo 'PASS: actual get -G option and directory ownership, repeated file output buffer reuse'
# Actual production continuation from an ordinary get result through all
# normal/fatal cleanup labels. The fixture owns inert local file objects,
# queues and buffers; fetch/recursive read return modeled ordinary statuses.
awk '/if \(s->cachemiss && !recursed\)/ {emit=1; found++} emit {print} emit&&/^}/ {exit} END {if(found!=1)exit 1}' "$source_file" > "$work/bamtail.h"
cat > "$work/bamfixture.c" <<'C'
#define _GNU_SOURCE
#include <assert.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#define unless(x) if(!(x))
#define SILENT 1
#define FREE(p) do { release(p); (p)=NULL; } while(0)
#define BEEN_WARNED(s) (1)
#define verbose(x) ((void)0)
#define ADDED(s,d) ((void)(s),(void)(d),UINT64_C(8))
typedef uint64_t u64;
typedef struct {int refs;} project;
typedef struct {int cachemiss, io_error; project *proj; char *gfile;} sccs;
typedef int ser_t;
typedef int MDBM;
typedef int ticker;
#define BAM_DSPEC "fixture"
#define PRS_FORCE 0
static unsigned live, active, pos, total, fetches, retries, closes, progressCalls;
static int modes[2], failFetch, failBam;
static project projects[2];
static void *own(size_t n) {void *p=calloc(1,n); assert(p);live++;return p;}
static void release(void *p) {if(p){assert(live);live--;free(p);}}
static char *duplicate(const char *s) {size_t n=strlen(s)+1;char *p=own(n);memcpy(p,s,n);return p;}
static char **addLine(char **list, char *line) {size_t n=1;if(list){while(list[n])n++;}else live++;list=realloc(list,(n+2)*sizeof(*list));assert(list);list[n]=line;list[n+1]=NULL;return list;}
static void freeLines(char **list,void(*fn)(void*)) {if(list){for(size_t i=1;list[i];i++)fn(list[i]);release(list);}}
static project *proj_init(project *p){assert(p);p->refs++;return p;}
static project *proj_root(project *p){return p;}
static void proj_free(project *p){assert(p&&p->refs);p->refs--;}
static int bp_fetchkeys(char *me,project *p,int quiet,char **keys,u64 todo){assert(me&&p&&p->refs&&keys&&keys[1]&&todo&&quiet==0);fetches++;return (int)fetches==failFetch;}
static ser_t sccs_findrev(sccs *s,char *rev){assert(s&&!rev);return 1;}
static ser_t bp_fdelta(sccs *s,ser_t d){assert(s&&d==1);return d;}
static char *sccs_prsbuf(sccs *s,ser_t d,int flags,char *spec){assert(s&&d==1&&!flags&&!strcmp(spec,"fixture"));return duplicate("ordinary key");}
static void sccs_free(sccs *s){assert(s);release(s);}
static int sfileDone(void){assert(active);active=0;closes++;return 0;}
static char *sfileNext(void){assert(active);if(pos>=total)return NULL;pos++;return "ordinary file";}
static void mdbm_close(MDBM *db){release(db);}
static int bam(char *me,int flags,char **files,int ac,char **av){assert(me&&flags==SILENT&&files&&files[1]&&ac==1&&av);retries++;return failBam;}
static void progress_done(ticker *tick,char *message){assert(tick&&(!strcmp(message,"errors")||!strcmp(message,"OK")));release(tick);progressCalls++;}
#define strdup duplicate
#define free release
#define strneq(a,b,n) (strncmp(a,b,n)==0)
static int run(int rollbackMode){
    sccs *s;char *prog="get",*name,*rev=NULL,*iLst=NULL,*xLst=NULL;
    int recursed=0,skip_bam=0,flags=SILENT,errors=0,c,rollback=rollbackMode,Gname=0;
    char *gdir=NULL,*av[]={"get",NULL};int ac_optend=1;ser_t d;
    char **bp_files=NULL,**bp_keys=NULL;project *bp_proj=NULL;u64 bp_todo=0;
    MDBM *realNameCache=own(sizeof(MDBM));ticker *tick=own(sizeof(ticker));
    active=1;pos=0;
    /* The unrelated one-file usage branch is unreachable (Gname=0). */
    if(0){onefile: abort();}
    for(name=sfileNext();name;name=sfileNext()) {
        s=own(sizeof(*s));s->proj=&projects[pos-1];s->gfile=name;
        s->cachemiss=modes[pos-1]==1;s->io_error=modes[pos-1]==2;
        if(rollback){iLst=duplicate("ordinary include");xLst=duplicate("ordinary exclude");}
        if(modes[pos-1]) {
#include "bamtail.h"
#undef free
#undef strdup
static void check_case(int first,int second,int count,int fetchFail,int retryFail,int rollback,int expected,int nfetch,int nretry){
    modes[0]=first;modes[1]=second;total=count;failFetch=fetchFail;failBam=retryFail;
    fetches=retries=closes=progressCalls=0;
    assert(!live&&!active&&!projects[0].refs&&!projects[1].refs);
    assert(run(rollback)==expected);
    assert(!live&&!active&&!projects[0].refs&&!projects[1].refs);
    assert(fetches==(unsigned)nfetch&&retries==(unsigned)nretry&&closes==1&&progressCalls==1);
}
int main(void){
    for(int r=0;r<64;r++)for(int rb=0;rb<2;rb++){
        check_case(0,0,2,0,0,rb,0,0,0);
        check_case(1,1,2,0,0,rb,0,2,1);
        check_case(1,0,1,1,0,rb,1,1,0);
        check_case(1,1,2,1,0,rb,1,1,0);
        check_case(1,1,2,2,0,rb,1,2,0);
        check_case(1,2,2,0,0,rb,1,0,0);
        check_case(2,0,1,0,0,rb,1,0,0);
        check_case(1,0,1,0,7,rb,7,1,1);
    }
    return 0;
}
C
"${CC:-cc}" -std=gnu99 -O2 -Wall -Wextra -Werror "$@" "$work/bamfixture.c" -o "$work/bamfixture"
if ! "$work/bamfixture" 2>"$work/bamfixture.err"; then
    cat "$work/bamfixture.err" >&2
    exit 1
fi
test "$(grep -Fxc 'get: failed to fetch BAM data' "$work/bamfixture.err")" -eq 384
test "$(wc -l < "$work/bamfixture.err")" -eq 384
echo 'PASS: actual get BAM queue/file/iterator/project/ticker cleanup, 1024 ordinary cases, no retry after failure'
