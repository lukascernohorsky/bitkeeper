#!/bin/sh
# Exercise actual cleanup fragments using ordinary local, inert values.
set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
trap 'exit 1' HUP INT TERM
awk '/^struct[[:space:]]+MAP \{/ {p=1} p {print} p && /^};/ {exit}' src/dataheap.c > "$work/map.h"
awk '/^retire_map\(/ {print "static void";p=1} /^drain_retired_maps\(/ {print "static void";p=1} p {print} p && /^}/ {p=0}' src/dataheap.c > "$work/retire.h"
awk '/^\tif \(dryrun\) \{/ {p=1} p && /if \(streq\(what, "resolve"\)/ {exit} p {print}' src/trigger.c > "$work/trigger.h"
awk '/^getTriggers\(/ {print "static char **";p=1} p {print} p && /^}/ {exit}' src/trigger.c > "$work/gettrigger.h"
awk '/^out:$/ {p=1; next} p {print} p && /return \(rc\);/ {exit}' src/push.c > "$work/push.h"
awk '/^\t\trange = backtick\("bk range -u"/ {p=1} p {print} p && /^\t\}/ {exit}' src/csets.c > "$work/range.h"
awk '/^\tdb_close\(&opts\);$/ {p=1} p {print} p && /return \(0\);/ {exit}' src/info.c > "$work/info.h"
awk '/^info_shell_main\(/ {shell=1} shell && /^\t\t    case 330:.*--dir=<db-directory>/ {p=1;next} p {print} p && /break;/ {exit}' src/info.c > "$work/dir.h"
for h in map retire trigger gettrigger push range info dir; do test -s "$work/$h.h"; done
cat > "$work/test.c" <<'C'
#define _GNU_SOURCE
#include <assert.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <stdarg.h>
#include <string.h>
#define unless(x) if(!(x))
#define strneq(a,b,n) (!strncmp(a,b,n))
#define EACH(v) for(i=1;i<=nLines(v);i++)
static unsigned live, runs, frees;
static void *alloc(size_t n){void *p=calloc(1,n);assert(p);live++;return p;}
static char *own(const char *s){char *p=alloc(strlen(s)+1);strcpy(p,s);return p;}
static void release(void *p){if(p){assert(live);live--;frees++;free(p);}}
static int nLines(char **v){return v?(int)(size_t)v[0]:0;}
static char **addLine(char **v,char *s){int n=nLines(v);if(!v)live++;v=realloc(v,((size_t)n+3)*sizeof(*v));assert(v);v[0]=(char *)(size_t)(n+1);v[n+1]=s;v[n+2]=0;return v;}
static void freeLines(char **v,void (*f)(void *)){if(v){if(f)for(int i=1;i<=nLines(v);i++)f(v[i]);release(v);}}
static char *aprintf(const char *fmt,...){char b[128];va_list ap;va_start(ap,fmt);int n=vsnprintf(b,sizeof b,fmt,ap);va_end(ap);assert(n>0&&n<(int)sizeof b);return own(b);}
typedef unsigned char u8;typedef uint32_t u32;typedef struct MAP MAP;
#include "map.h"
static MAP *retired_maps;
#define free release
#define strdup own
#include "retire.h"
static void maps_test(void){
    MAP *a=alloc(sizeof *a),*b=alloc(sizeof *b),*active=alloc(sizeof *active);
    unsigned before=frees;retire_map(a);retire_map(b);
    assert(retired_maps==b&&b->retired_next==a&&live==3&&frees==before);
    drain_retired_maps();assert(!retired_maps&&live==1&&frees==before+2);
    drain_retired_maps();assert(live==1&&frees==before+2);
    free(active);
}
static char **getdir(char *dir){
    if(!strcmp(dir,"missing"))return 0;
    char **v=addLine(0,own("pre-commit"));v=addLine(v,own("pre-commit~"));return addLine(v,own("post-commit"));
}
#include "gettrigger.h"
static int runTriggers(int remote,char *event,char *what,char *when,char **triggers){
    assert(!remote&&event&&what&&when&&nLines(triggers)==1);runs++;return 7;
}
static int trigger_test(int dryrun,int present){
    char *cmd="commit",*event="commit",*what=event,*when="pre",*buf="pre-commit";
    char **dirs=addLine(0,own(".")),**triggers=present?getTriggers(0,"local","pre-commit"):0;
    int rc=0;FILE *f=0;
    if(!dirs)goto out;
#include "trigger.h"
    return rc;
}
static void nested_free(void *n){free(n);}
static int mock_chdir(const char *p){assert(p);return 0;}
#define chdir mock_chdir
static int push_exit(int rc){
    char *cwd=own("."),*url=own("ordinary-local"),**revs=addLine(0,own("1.1"));void *n=alloc(1);
#include "push.h"
}
#undef chdir
static int backtick_status,backtick_null;
static char *backtick(char *cmd,int *rc){assert(cmd);*rc=backtick_status;return backtick_null?0:own("1.1");}
static int systemf(const char *fmt,...){assert(fmt);runs++;return 0;}
static int range_exit(int gui){
    int rc=0,stats=0;
    if(1){char *range;
#include "range.h"
out:return rc;
}
typedef struct {int uniq_daemon;void *db;char *dir;} Opts;
static void hash_free(void *p){free(p);}
static void db_close(Opts *p){if(!p->uniq_daemon){free(p->db);p->db=0;}}
static int info_exit(int uniq){
    Opts opts={uniq,alloc(1),own("local-dir")};
#include "info.h"
}
static void repeated_dir(void){
    Opts opts={0,0,own("first")};char *optarg="second";
    do {
#include "dir.h"
    } while(0);
    assert(!strcmp(opts.dir,"second")&&live==1);free(opts.dir);
}
int main(void){
    for(int n=0;n<64;n++){
        maps_test();assert(!live);
        unsigned prev=runs;
        assert(trigger_test(1,1)==1&&runs==prev&&!live);
        assert(trigger_test(0,1)==7&&runs==prev+1&&!live);
        assert(trigger_test(1,0)==0&&!live);
        char **v=getTriggers(0,"local","pre-commit");assert(nLines(v)==1);
        assert(!getTriggers(v,"missing","pre-commit")&&!live);
        assert(!push_exit(0)&&!live);assert(push_exit(1)==1&&!live);
        backtick_status=0;backtick_null=0;assert(!range_exit(0)&&!live);assert(!range_exit(1)&&!live);
        backtick_status=1;assert(range_exit(0)==1&&!live);
        backtick_status=0;backtick_null=1;assert(range_exit(1)==1&&!live);
        assert(!info_exit(0)&&!live);assert(!info_exit(1)&&!live);repeated_dir();assert(!live);
    }
    puts("PASS: actual map, trigger, range, revision-list and info cleanup (64 repetitions)");
}
C
case "${EXIT_MAPS_SANITIZE:-0}" in
  0) set --;;
  1) set -- -fsanitize=undefined -fno-sanitize-recover=all;;
  2) set -- -fsanitize=address,undefined -fno-sanitize-recover=all -fno-omit-frame-pointer;;
  *) exit 2;;
esac
"${CC:-cc}" -std=gnu99 -O2 -g -D_FORTIFY_SOURCE=2 -Wall -Wextra -Werror "$@" "$work/test.c" -o "$work/test"
"$work/test"
