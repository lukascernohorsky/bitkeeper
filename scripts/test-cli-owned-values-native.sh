#!/bin/sh
# Actual cleanup paths exercised with ordinary owned and borrowed values.
set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
trap 'exit 1' HUP INT TERM
awk '/^here_main\(/ {print "static int"; emit=1; found++} emit {print} emit && /^}/ {emit=0} END {if(found!=1)exit 1}' src/here.c > "$work/here.h"
awk '/^err:[[:space:]]*sccs_free\(s\);/ {p=1; $0="sccs_free(s);"} p {print} p && /return \(1\);/ {exit}' src/cp.c > "$work/cperr.h"
awk '/^\tsccs_free\(s\);/ {a=$0; p=1; next} p && /err = sys\("bk"/ {print a; exit} p {a=a "\n" $0}' src/cp.c > "$work/cpok.h"
awk '/No such file.*prog, from/ {p=1; next} p {print} p && /return \(1\);/ {exit}' src/cp.c > "$work/cpmissing.h"
awk '/^out:[[:space:]]*if \(revs\) freeLines\(revs, free\);/ {p=1;$0="if (revs) freeLines(revs, free);"} p {print} p && /return \(rc\);/ {exit}' src/bkd_r2c.c > "$work/r2c.h"
awk '/^err:$/ {e=1; next} e && /if \(cmarks\)/ {p=1} p && /FREE\(polylist\);/ {exit} p {print}' src/poly.c > "$work/poly.h"
awk '/^diff_cleanOpts\(/ {print "static int"; p=1} p {print} p && /^}/ {exit}' src/ndiff.c > "$work/opts.h"
awk '/^out:[[:space:]]*pcre2_match_data_free\(match_data\);/ {p=1; next} p && /EACHP\(fop.fn_defs/ {exit} p {print}' src/ndiff.c > "$work/pattern.h"
awk '/Delete the PATCH files/ {p=1; next} p && /unlink\("BitKeeper\/tmp\/PATCH"\);/ {exit} p {print}' src/send.c > "$work/send.h"
awk '/^splitLine\(/ {print "static char **"; p=1} p {print} p && /^}/ {exit}' src/libc/utils/lines.c > "$work/split.h"
awk '/^fixFiles\(/ {print "static int";p=1;n++} p {print} p && /^}/ {exit} END {if(n!=1)exit 1}' src/csetprune.c > "$work/prune.h"
awk '/t = opts->conflicts [ ?]*$/ {p=1;n++} p && /} else {/ {exit} p {print} END {if(n!=1)exit 1}' src/takepatch.c > "$work/progress.h"
cat > "$work/test.c" <<'C'
#define _GNU_SOURCE
#define PCRE2_CODE_UNIT_WIDTH 8
#include <pcre2.h>
#include <libgen.h>
#include <assert.h>
#include <stdio.h>
#include <stdlib.h>
#include <stdarg.h>
#include <string.h>
#define unless(x) if(!(x))
#define streq(a,b) (!strcmp((a),(b)))
static unsigned live, aliases, sccses, unlinks;
static char *prog="here";
static char *own(const char *s){char *p=strdup(s);assert(p);live++;return p;}
static char *own_n(const char *s,size_t n){char *p=strndup(s,n);assert(p);live++;return p;}
static void release(void *p){if(p){assert(live);live--;free(p);}}
/* Model the ordinary one-based BitKeeper list, ownership is tracked exactly. */
static int nLines(char **v){return v?(int)(size_t)v[0]:0;}
static char **addLine(char **v,char *s){
    int n=nLines(v); if(!v)live++;
    v=realloc(v,((size_t)n+3)*sizeof(*v));assert(v);v[0]=(char *)(size_t)(n+1);v[n+1]=s;v[n+2]=0;return v;
}
static void freeLines(char **v,void (*f)(void *)){
    if(v){if(f)for(int i=1;i<=nLines(v);i++)if(v[i])f(v[i]);release(v);}
}
static char *aprintf(const char *fmt,...){char b[128];va_list ap;va_start(ap,fmt);int n=vsnprintf(b,sizeof b,fmt,ap);va_end(ap);assert(n>0&&n<(int)sizeof b);return own(b);}
static void discard_path(const char *p){assert(!strcmp(p,"component/BitKeeper/tmp/PATCH"));unlinks++;}
#define EACH(v) for(i=1;i<=nLines(v);i++)
static int proj_isEnsemble(int p){assert(!p);return 1;}
static void getoptReset(void){}
static int alias_main(int ac,char **av){assert(ac>=3&&!strcmp(av[0],"alias")&&!av[ac-1]);aliases++;return 7;}
static int here_check_main(int ac,char **av){(void)ac;(void)av;return 0;}
static void usage(void){abort();}
static void sccs_free(void *s){if(s){assert(sccses);sccses--;}}
typedef struct {char *kptr; void *vptr; unsigned i;char **v[2];} hash;
static void hash_first(hash *h){h->i=0;h->kptr="a";h->vptr=&h->v[0];}
static void hash_next(hash *h){if(++h->i==2){h->kptr=0;h->vptr=0;}else{h->kptr="b";h->vptr=&h->v[1];}}
#define EACH_HASH(h) if(h)for(hash_first(h);(h)->kptr;hash_next(h))
static void hash_free(hash *h){assert(h);release(h);}
typedef struct {int out_unified,out_define,out_rcs,out_sdiff,out_print_hunks,ignore_trailing_cr,strip_trailing_cr,out_show_c_func,context; pcre2_code *pattern;} df_opt;
static unsigned pattern_frees;
static void pattern_release(pcre2_code *p){if(p)pattern_frees++;pcre2_code_free(p);}
#define strdup own
#define strndup own_n
#define unlink discard_path
#define free release
#define pcre2_code_free_8 pattern_release
#include "here.h"
#include "opts.h"
#include "split.h"
static int cp_error(int missing){
    char *sfile=own("SCCS/s.source"), *gfile=0;int dummy,*s=&dummy;
    if(missing){
#include "cpmissing.h"
    }
    gfile=own("destination");sccses++;
#include "cperr.h"
}
static int cp_ok(void){
    char *sfile=own("SCCS/s.destination"), *gfile=own("destination");int dummy,*s=&dummy;sccses++;
#include "cpok.h"
    return 0;
}
static int r2c_test(int got){
    char *sfile=own("SCCS/s.source"), *owned_file=got?own("source"):0;char **revs=addLine(0,own("1.1"));int rc=got?0:1;
#include "r2c.h"
}
static void poly_test(void){
    hash *cmarks=calloc(1,sizeof(*cmarks));assert(cmarks);live++;
    cmarks->v[0]=addLine(0,own("Lproduct"));cmarks->v[0]=addLine(cmarks->v[0],own("Rproduct"));
    cmarks->v[1]=addLine(0,own("Lother"));
#include "poly.h"
}
static void send_test(void){
    char **comps=addLine(0,own("component/ChangeSet|1.1..1.2")), **comp,*path,*p;int i;
#include "send.h"
    freeLines(comps,free);
}
/* Ordinary multi-file transform with inert file/DB operations. */
typedef struct {int key;} sccs;
typedef int ser_t;
typedef int MDBM;
typedef struct {void *refProj;char **filelist;} Opts;
static unsigned dbs,transforms,fix_fail,prune_live,prune_errors,prune_commands,progress_calls;
static sccs objects[3];
#define DB_IDCACHE 0
#define INIT_MUSTEXIST 1
#define PATHNAME(s,d) ((void)(s),(void)(d),"path")
static char *proj_root(void *p){(void)p;return "repo";}
static char *getIDCACHE(void *p){(void)p;return "idcache";}
static MDBM *loadDB(char *path,int a,int b){static MDBM db;assert(!strcmp(path,"repo/idcache")&&!a&&!b);dbs++;return &db;}
static void mdbm_close(MDBM *db){assert(db&&dbs);dbs--;}
static int bypath(const void *a,const void *b){(void)a;(void)b;return 0;}
static void sortLines(char **v,int (*cmp)(const void *,const void *)){assert(v&&cmp);}
static sccs *sccs_keyinit(void *p,char *key,int flags,MDBM *db){(void)p;assert(flags==INIT_MUSTEXIST&&db);int n=*key-'1';assert(n>=0&&n<3);objects[n].key=n+1;sccses++;return &objects[n];}
static int do_file(Opts *o,sccs *s,char **n){assert(o&&s&&n);transforms++;if(sccses>prune_live)prune_live=sccses;return (unsigned)s->key==fix_fail;}
static ser_t sccs_top(sccs *s){assert(s);return 1;}
static int fixPath(sccs *s,char *path){assert(s&&path);return 0;}
static int sccs_newchksum(sccs *s){assert(s);return 0;}
static int prune_report(FILE *f,const char *fmt,...){
    char buf[128];va_list ap;va_start(ap,fmt);int n=vsnprintf(buf,sizeof buf,fmt,ap);va_end(ap);
    assert(f==stderr&&!strcmp(buf,"here: file transform failed\n  2\n"));prune_errors++;return n;
}
static int prune_system(const char *command){
    assert(!strcmp(command,"bk -r names -q"));prune_commands++;return 0;
}
#define verbose(x) (void)0
#define fprintf prune_report
#define system prune_system
#include "prune.h"
#undef system
#undef fprintf
#undef verbose
static void prune_test(void){
    char *nest[]={"component",0};int dummy;Opts o={&dummy,0};
    for(int pass=0;pass<2;pass++){
        o.filelist=addLine(0,own("a|1"));o.filelist=addLine(o.filelist,own("b|2"));o.filelist=addLine(o.filelist,own("c|3"));
        fix_fail=pass?2:0;transforms=prune_live=0;
        assert(fixFiles(&o,nest)==pass&&!o.filelist&&!live&&!sccses&&!dbs);
        assert(transforms==(pass?2:3)&&prune_live==1);
    }
    /* Local-project success must request the ordinary names operation,
     * without executing a real child in this ownership-only fixture. */
    o.refProj=0;fix_fail=0;transforms=prune_live=0;
    o.filelist=addLine(0,own("a|1"));o.filelist=addLine(o.filelist,own("b|2"));
    assert(fixFiles(&o,nest)==0&&!o.filelist&&!live&&!sccses&&!dbs);
    assert(transforms==2&&prune_live==1);
}
static void progress_record(const char *path,const char *fmt,...){
    assert(!strcmp(path,"BitKeeper/log/progress-sum")&&fmt);progress_calls++;
}
#define Fprintf progress_record
static void progress_test(unsigned conflicts){
    struct {unsigned conflicts;} option={conflicts}, *opts=&option;
    int remote=1,files=2;char *t;
#include "progress.h"
    assert(!live);
}
#undef Fprintf
static void pattern_test(void){
    df_opt o={.out_show_c_func=1},*dop=&o;
    pcre2_code *prior_pattern=dop->pattern;
    assert(diff_cleanOpts(dop)&&dop->pattern);
    pcre2_match_data *m=pcre2_match_data_create_from_pattern(dop->pattern,0);assert(m);
    pcre2_match_data_free(m);
#include "pattern.h"
    assert(!dop->pattern&&pattern_frees==1);
    assert(diff_cleanOpts(dop)&&dop->pattern);prior_pattern=dop->pattern;
#include "pattern.h"
    assert(dop->pattern==prior_pattern&&pattern_frees==1);
    pattern_release(dop->pattern);assert(pattern_frees==2);pattern_frees=0;
}
int main(void){
    char *list[]={"here","list","-v",0},*add[]={"here","add","component",0};
    for(int i=0;i<64;i++){
        assert(here_main(3,list)==7&&!live);assert(here_main(3,add)==7&&!live);
        assert(cp_error(1)==1&&!live&&!sccses);assert(cp_error(0)==1&&!live&&!sccses);assert(cp_ok()==0&&!live&&!sccses);
        assert(r2c_test(0)==1&&!live);assert(r2c_test(1)==0&&!live);
        poly_test();assert(!live);send_test();assert(!live);pattern_test();prune_test();progress_test(0);progress_test(2);
    }
    assert(aliases==128&&unlinks==64&&prune_errors==64&&prune_commands==64&&progress_calls==128);puts("PASS: actual CLI owned aliases, copy paths, revision paths, poly lists, nested send, default regex, file transforms and patch progress lifetime");return 0;
}
C
case ${CLI_OWNED_SANITIZE:-0} in
 0) set --;; 1) set -- -fsanitize=undefined -fno-sanitize-recover=all;;
 2) set -- -fsanitize=address,undefined -fno-sanitize-recover=all;; *) exit 2;;
esac
"${CC:-cc}" -std=gnu99 -O1 -Wall -Wextra -Werror "$@" "$work/test.c" $(pkg-config --cflags --libs libpcre2-8) -o "$work/test"
"$work/test"
