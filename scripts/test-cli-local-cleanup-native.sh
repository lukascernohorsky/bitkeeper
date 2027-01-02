#!/bin/sh
# Actual cleanup paths using inert values only; no repository or network operation.
set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
trap 'exit 1' HUP INT TERM
awk '/^poly_free_cmarks\(/ {print "static void";p=1} p{print} p&&/^}/{exit}' src/poly.c > "$work/poly.h"
awk '/^progress_free\(/ {print "static void";p=1} p{print} p&&/^}/{exit}' src/progress.c > "$work/progress.h"
awk '/^progress_done\(/ {p=1} p&&/unless \(t\) return;/ {q=1} q{print} q&&/progress_active\(\);/{exit}' src/progress.c | sed '/progress_active();/d' > "$work/inherit.h"
awk '/^buildKeys\(/ {p=1} p&&/^finish:/{q=1;next} q{print} q&&/^}/{exit}' src/check.c > "$work/check.h"
awk '/^clone\(Opts \*/ {print "static int";p=1} p{print} p&&/^}/{exit}' src/partition.c | sed 's/^clone(/partition_clone(/' > "$work/clone.h"
awk '/^undo_main\(/ {p=1} p&&/^out:[[:space:]]*freeLines\(checkfiles, free\);/ {q=1;sub(/^out:[[:space:]]*/,"")} q{print} q&&/^}/{exit}' src/undo.c > "$work/undo.h"
for h in poly progress inherit check clone undo; do test -s "$work/$h.h"; done
cat > "$work/test.c" <<'C'
#define _GNU_SOURCE
#include <assert.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#define unless(x) if(!(x))
#define FREE(x) do{if(x){free(x);x=0;}}while(0)
#define T_PERF(x) ((void)0)
static unsigned live,closed,spawn_fail,spawn_calls,config_calls;
static char *prog="partition";
static void *own(size_t n){void *p=calloc(1,n);assert(p);live++;return p;}
static char *dup(const char *s){char *p=own(strlen(s)+1);strcpy(p,s);return p;}
static void release(void *p){if(p){assert(live);live--;free(p);}}
static char **addLine(char **v,char *a){
    size_t n=0;if(v){while(v[n+1])n++;}else live++;
    v=realloc(v,(n+3)*sizeof(*v));assert(v);v[0]=NULL;v[n+1]=a;v[n+2]=NULL;return v;
}
static char **line(const char *s){return addLine(NULL,dup(s));}
static void freeLines(char **v,void (*f)(void *)){if(v){if(f)for(int i=1;v[i];i++)f(v[i]);release(v);}}
static void hash_free(void *p){release(p);}
static void proj_free(void *p){if(p){closed++;release(p);}}
typedef struct {char *pkey,*ekey,*emkey;} cmark;
#define EACHP(v,p) if(v)for(p=(v)+1;p<=(v)+2;p++)
typedef struct {char *name;int inherited;} ticker;
#define free release
#define strdup dup
#include "poly.h"
#include "progress.h"
static void inherited_done(ticker *t){
#include "inherit.h"
    abort();
}
static int check_finish(int e,int early){
    void *pathnames=own(8),*csets_in=early?own(8):NULL,*warned=early?own(8):NULL,*newpoly=own(8);
#include "check.h"
static int spawnvp(int mode,char *cmd,char **v){assert(mode==1&&!strcmp(cmd,"bk")&&!strcmp(v[1],"clone"));spawn_calls++;return spawn_fail;}
static void bk_setConfig(char *k,char *v){assert(!strcmp(k,"partial_check")&&!strcmp(v,"off"));config_calls++;}
static void safe_putenv(const char *fmt,const char *s){assert(!strcmp(fmt,"BK_CONFIG=%s")&&s);config_calls++;}
static char *fixture_getenv(const char *s){assert(!strcmp(s,"BK_CONFIG"));return "local";}
#define getenv fixture_getenv
#define SILENT 1
#define _P_WAIT 1
typedef struct {int flags;} Opts;
#include "clone.h"
#undef getenv
typedef struct {ticker *tick;void *empty;} options;
static int undo_cleanup(int rc,int partial){
    char **checkfiles=line("check"),**comp_list=addLine(NULL,"borrowed"),**nav=line("saved");
    char **filesNrevs=line("file|key"),**csetrevs=addLine(NULL,filesNrevs[1]+5),**sfiles=line("file");
    char *must_have=dup("key");options *opts=own(sizeof *opts);void *proj=own(1);
    opts->empty=own(1);opts->tick=own(sizeof(ticker));opts->tick->name=dup("progress");
    if(partial){freeLines(checkfiles,free);checkfiles=NULL;free(must_have);must_have=NULL;}
#include "undo.h"
int main(void){
    for(int i=0;i<64;i++){
        cmark *list=own(sizeof(*list)*3);
        list[1].pkey=dup("p1");list[1].ekey=dup("e1");list[2].pkey=dup("p2");list[2].emkey=dup("em2");
        poly_free_cmarks(list);poly_free_cmarks(NULL);assert(!live);
        ticker *t=own(sizeof(*t));t->name=dup("name");t->inherited=1;inherited_done(t);assert(!live);
        t=own(sizeof(*t));t->name=dup("name");progress_free(t);progress_free(NULL);assert(!live);
        assert(check_finish(0,0)==0&&!live);
        assert(check_finish(1,1)==1&&!live);
        Opts opts={1};spawn_fail=0;assert(partition_clone(&opts,"local-a","local-b",1)==0&&!live);
        spawn_fail=2;assert(partition_clone(&opts,"local-a","local-b",0)==1&&!live);
        assert(undo_cleanup(0,0)==0&&!live);
        assert(undo_cleanup(1,1)==1&&!live);
    }
    assert(spawn_calls==128&&closed==128&&config_calls==128);
    puts("PASS: actual local check, cmark, progress, partition and undo ownership (64 repetitions)");
}
C
case "${CLI_LOCAL_CLEANUP_SANITIZE:-0}" in
  0) set --;;
  1) set -- -fsanitize=undefined -fno-sanitize-recover=all;;
  2) set -- -fsanitize=address,undefined -fno-sanitize-recover=all -fno-omit-frame-pointer;;
  *) exit 2;;
esac
"${CC:-cc}" -std=gnu99 -O2 -g -D_FORTIFY_SOURCE=2 -Wall -Wextra -Werror -Wno-parentheses "$@" "$work/test.c" -o "$work/test"
if ! "$work/test" 2>"$work/diagnostics"; then cat "$work/diagnostics" >&2; exit 1; fi
# Execute the actual check_main initialization/validation prefix. The boundary
# after idcache setup models the normal continuation only; repository operations
# and the repair-restart command are inert stubs, never executed externally.
awk '/^check_release_parents\(void\)$/ {p=1;n++;print "static void"} p {print} p && /^}/ {p=0} END {if(n!=1)exit 1}' src/check.c > "$work/check-parents.h"
awk '/^check_main\(int ac, char \*\*av\)$/ {f=1} f&&/^out:/{o=1} f&&o&&/^[[:space:]]*check_release_parents\(\);/{print;n++} f&&/return \(errors\);/ {exit} END {if(n!=1)exit 1}' src/check.c > "$work/check-parent-out.h"
awk '/^check_early_exit\(int rc, char \*\*bp_missing\)$/ {p=1;n++;print "static int"} p {print} p && /^}/ {p=0} END {if(n!=1)exit 1}' src/check.c > "$work/check-early.h"
awk '/^check_main\(int ac, char \*\*av\)$/ {p=1;n++;print "static int"} p&&/Get the list of components/ {print " */"; print "return fixture_continue(idDB, pathDB, bp_missing);\n}";end=1;exit} p{print} END{if(n!=1||!end)exit 1}' src/check.c > "$work/check-prefix.h"
cat > "$work/check-early.c" <<'C'
#define _GNU_SOURCE
#include <assert.h>
#include <errno.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#define unless(x) if(!(x))
#define streq(a,b) (!strcmp(a,b))
#define INIT_NOCKSUM 1
#define INIT_CHKXOR 2
#define INIT_MUSTEXIST 4
#define GET_DTIME 1
#define CHANGESET "ChangeSet"
#define IDCACHE "idcache"
#define DB_IDCACHE 1
#define SYSRET(e) (e)
#define MAXKEY 2048
typedef unsigned long long u64;typedef unsigned u32;typedef unsigned ser_t;
typedef struct {int key;} MDBM,sccs,ticker,pfile;
typedef struct {const char *name;int value;} longopt;
static int timestamps,all,flags,details,check_eoln,fix,goneKey,polyErr,resync,stripdel,undoMarks,verbose,badWritable,lock_csets,bp_fullcheck;
static sccs *cset;
static char **parent,**doMarks;
static unsigned dbs,scs,lines,continuations,restarts,repairs,marks_allocated,parent_strings;
static int scenario,position,optind;
static char *optarg;
static MDBM *mdbm_mem(void){MDBM *d=malloc(sizeof(*d));assert(d);d->key=42;dbs++;return d;}
static void mdbm_close(MDBM *d){assert(d&&d->key==42&&dbs);d->key=0;dbs--;free(d);}
static char **allocLines(int n){char **v=calloc((size_t)n+1,sizeof(*v));assert(v);lines++;if(n==4)marks_allocated++;return v;}
static void freeLines(char **v,void (*f)(void *)){if(v){assert(lines);for(int i=1;v[i];i++){if(v==parent){assert(parent_strings);parent_strings--;}f(v[i]);}free(v);lines--;}}
static sccs *locked_init(const char *p,int f){assert(!strcmp(p,CHANGESET)&&(f&INIT_MUSTEXIST));if(scenario==5)return 0;sccs *s=malloc(sizeof(*s));assert(s);s->key=17;scs++;return s;}
static int locked_free(sccs *s){assert(s&&s->key==17&&scs);s->key=0;scs--;free(s);return 0;}
static int fixture_getopt(int n,char **v,const char *s,longopt *l){(void)n;(void)v;(void)s;(void)l;optind=1;optarg="ordinary";if(position++==0)return 'M';if(scenario>=13){return position==2||(position==3&&(scenario==14||scenario==16))?'@':-1;}if(position==2&&(scenario==0||scenario==11))return 'M';int i=position-2-(scenario==0||scenario==11);if(i==0){if(scenario==0)return 'g';if(scenario==1||scenario==6)return 'a';if(scenario==9)return 'B';if(scenario==10)return '@';if(scenario==12)return 'f';}if(i==1){if(scenario==0)return 'w';if(scenario==12)return 'f';}return -1;}
#define getopt fixture_getopt
static int bk_urlArg(char ***p,const char *s){assert(p==&parent&&!strcmp(s,"ordinary"));if(scenario==10||(scenario==14&&*p))return 1;assert(scenario>=13);if(!*p)*p=allocLines(8);int i=1;while((*p)[i])i++;(*p)[i]=strdup("local parent");assert((*p)[i]);parent_strings++;return 0;}
static void bk_badArg(int c,char **v){(void)c;(void)v;abort();}
static int proj_cd2root(void){return scenario==2||scenario==13;}
static int chk_permissions(void){return scenario==3;}
static int exists(const char *p){assert(!strcmp(p,CHANGESET));return scenario!=12;}
static void fetch_changeset(int n){assert(!n&&scenario==12&&!dbs&&!scs);repairs++;}
static int fixture_system(const char *p){assert(scenario==12&&strstr(p,"check -acff"));restarts++;return 7;}
#define system fixture_system
static int sane(int n,int r){assert(!n&&!r);return scenario==4;}
static int proj_checkout(int n){assert(!n);return 0;}
static int repo_nfiles(int a,int b){assert(!a&&!b);return 2;}
static int bp_serverID(char *buf,int n){assert(buf&&n==1);return scenario!=6&&scenario!=7;}
static int bp_index_check(int v){assert(v);return scenario==6;}
static MDBM *loadDB(const char *p,int n,int f){assert(!strcmp(p,IDCACHE)&&!n&&f==DB_IDCACHE);if(scenario==7){errno=ENOENT;return 0;}return mdbm_mem();}
#include "check-parents.h"
static int fixture_continue(MDBM *idDB,MDBM *pathDB,char **bp_missing){assert(dbs==2&&scs==1&&cset&&doMarks);assert(lines==(unsigned)((bp_missing?2:1)+!!parent));assert(bp_missing!=0?scenario==9:scenario!=9);continuations++;mdbm_close(idDB);mdbm_close(pathDB);locked_free(cset);cset=0;freeLines(bp_missing,free);freeLines(doMarks,free);doMarks=0;
#include "check-parent-out.h"
return 0;}
#include "check-early.h"
#include "check-prefix.h"
int main(void){
    const int expected[]={1,1,1,1,1,1,1,1,0,0,1,0,7,1,1,0,0};
    for(int repeat=0;repeat<32;repeat++)for(scenario=0;scenario<17;scenario++){
        unsigned before=continuations,prev=restarts,prev_marks=marks_allocated;
        char *av[]={"check",scenario==6?"-":"ordinary",0};
        timestamps=all=details=check_eoln=fix=goneKey=polyErr=resync=stripdel=undoMarks=verbose=badWritable=lock_csets=bp_fullcheck=0;flags=INIT_NOCKSUM;position=0;
        assert(check_main(2,av)==expected[scenario]);
        assert(!dbs&&!scs&&!lines&&!cset&&!doMarks&&!parent&&!parent_strings);
        assert(continuations==before+(scenario==8||scenario==9||scenario==11||scenario==15||scenario==16));
        assert(restarts==prev+(scenario==12)&&repairs==restarts);
        assert(marks_allocated==prev_marks+1);
    }
    puts("PASS: actual check_main early ownership, status and normal continuation boundary (544 invocations)");
    return 0;
}
C
# The exact prefix declares variables used only by the omitted scan. Do not
# treat those intentional unused locals as fixture compilation failures.
"${CC:-cc}" -std=gnu99 -O2 -g -D_FORTIFY_SOURCE=2 -Wall -Wextra -Werror -Wno-parentheses -Wno-unused-variable -Wno-unused-but-set-variable "$@" "$work/check-early.c" -o "$work/check-early"
if ! "$work/check-early" 2>"$work/check-diagnostics"; then cat "$work/check-diagnostics" >&2; exit 1; fi

awk '/^check_release_delta_map\(void\)/{print "static void";p=1;n++} p{print} p&&/^}/{exit} END{if(n!=1)exit 1}' src/check.c > "$work/check-map.h"
awk '/^rset_main\(int ac, char \*\*av\)/{f=1} f&&/^out:/{p=1;n++;next} p{print} p&&/return \(rc\);/{print "}";exit} END{if(n!=1)exit 1}' src/rset.c > "$work/rset-out.h"
cat > "$work/containers.c" <<'C'
#include <assert.h>
#include <stdlib.h>
#define unless(x) if(!(x))
static unsigned live,maps;
static void *own(size_t n){void *p=calloc(1,n);assert(p);live++;return p;}
static void release(void *p){if(p){assert(live);live--;free(p);}}
static void freeLines(char **v,void (*f)(void *)){if(v){for(int i=1;v[i];i++)f(v[i]);release(v);}}
static char **lines(void){char **v=own(3*sizeof(*v));v[1]=own(1);return v;}
typedef struct {void *keys;struct{void *buf;} kbuf;void *dmasks;char **missing;void *pathname,*gca,*gcamask;char **poly;} rkdata;
typedef struct {void *vptr;rkdata entries[3];int count;} hash;
#define EACH_HASH(h) for(int i=0;i<(h)->count&&((h)->vptr=&(h)->entries[i]);i++)
static void hash_free(hash *h){assert(h&&maps);maps--;release(h);}
static hash *r2deltas;
#define free release
#include "check-map.h"
typedef struct {void *s;char **aliases,**nav;void *n;hash *seen_dir;} Opts;
static void freeRset(void *p){release(p);} static void sccs_free(void *p){release(p);} static void nested_free(void *p){release(p);}
static int rset_done(Opts *opts,void *freeme,void *data,int rc){
#include "rset-out.h"
#undef free
int main(void){for(int j=0;j<64;j++){
    r2deltas=own(sizeof(*r2deltas));maps++;r2deltas->count=3;
    for(int i=0;i<3;i++){rkdata *r=&r2deltas->entries[i];r->keys=own(1);r->kbuf.buf=own(1);r->dmasks=own(1);r->pathname=own(1);r->gca=own(1);r->gcamask=own(1);r->missing=lines();r->poly=lines();}
    check_release_delta_map();assert(!live&&!maps&&!r2deltas);check_release_delta_map();
    for(int rc=0;rc<2;rc++){Opts *o=own(sizeof(*o));o->s=own(1);o->n=own(1);o->aliases=lines();o->nav=lines();o->seen_dir=own(sizeof(hash));maps++;assert(rset_done(o,own(1),own(1),rc)==rc&&!live&&!maps);}
    Opts *o=own(sizeof(*o));assert(rset_done(o,NULL,NULL,0)==0&&!live&&!maps);
}return 0;}
C
case "${CLI_LOCAL_CLEANUP_SANITIZE:-0}" in
  0) set --;; 1) set -- -fsanitize=undefined -fno-sanitize-recover=all;; 2) set -- -fsanitize=address,undefined -fno-sanitize-recover=all -fno-omit-frame-pointer;;
esac
"${CC:-cc}" -std=gnu99 -O2 -Wall -Wextra -Werror "$@" "$work/containers.c" -o "$work/containers"
"$work/containers"
echo 'PASS: actual rset directory cache and check delta-map release (64 cycles)'
# Inert argument-copy lifetime: actual parser and both release call sites, no
# daemon, socket, process launch or repository operation.
awk '/^argv_save\(int ac, char \*\*av, char \*\*nav, int j\)$/ {p=1;n++;print "static void"} p{print} p&&/^}/{exit} END{if(n!=1)exit 1}' src/port/bkd_server.c > "$work/argv-save.h"
awk '/^argv_release\(char \*\*nav, int first\)$/ {p=1;n++;print "static void"} p{print} p&&/^}/{exit} END{if(n!=1)exit 1}' src/port/bkd_server.c > "$work/argv-release.h"
awk '/bkd: failed to start killsock/ {p=1;n++;next} p {print} p&&/exit\(1\)/{exit} END{if(n!=1)exit 1}' src/port/bkd_server.c > "$work/argv-failure.h"
awk '/^[[:space:]]*closesocket\(killsock\);/{p=1;n++;next} p&&/^}/{exit} p{print} END{if(n!=1)exit 1}' src/port/bkd_server.c > "$work/argv-normal.h"
awk '/^getoptReset\(void\)$/ {p=1;n++;print "static void"} p{print} p&&/^}/{exit} END{if(n!=1)exit 1}' src/libc/utils/getopt.c > "$work/getopt-reset.h"
awk '/^getopt\(int ac, char \*\*av, char \*opts, longopt \*lopts\)$/ {p=1;n++;print "static int"} p{print} p&&/^}/{exit} END{if(n!=1)exit 1}' src/libc/utils/getopt.c > "$work/getopt.h"
awk '/^char[[:space:]]+\*bkd_getopt = /{print;n++} END{if(n!=1)exit 1}' src/bkd.c > "$work/bkd-options.h"
cat > "$work/argv.c" <<'C'
#define _GNU_SOURCE
#include <assert.h>
#include <stdarg.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#define unless(x) if(!(x))
#define streq(a,b) (!strcmp(a,b))
#define strneq(a,b,n) (!strncmp(a,b,n))
#define GETOPT_ERR 256
#define GETOPT_NOARG 257
typedef struct {int unused;} longopt;
static int n,lastn,optopt,optind;
static char *optarg;
static int doLong(int ac,char **av,longopt *l){(void)ac;(void)av;(void)l;abort();}
static void printUsage(char *p,char *o,longopt *l){(void)p;(void)o;(void)l;abort();}
#define getopt fixture_getopt
#include "getopt-reset.h"
#include "getopt.h"
#include "bkd-options.h"
static unsigned live;
static char *aprintf(const char *fmt,...){
    char buf[128];va_list ap;va_start(ap,fmt);int count=vsnprintf(buf,sizeof(buf),fmt,ap);va_end(ap);
    assert(count>=0&&(size_t)count<sizeof(buf));char *p=strdup(buf);assert(p);live++;return p;
}
static void release(void *p){assert(p&&live);live--;free(p);}
#define free release
#include "argv-save.h"
#include "argv-release.h"
#undef free
static int finish(char **nav,int i,int failure){
    if(failure){
#define exit(rc) return(rc)
#include "argv-failure.h"
#undef exit
    }
#include "argv-normal.h"
    return 0;
}
int main(void){
    char *av1[]={"bkd","-Cq","-c","-p1234","-ltrace","-V","fixture","-h",0};
    char *av2[]={"bkd","-l","-c",0};
    char *av3[]={"bkd","-c","-d",0};
    char **inputs[]={av1,av2,av3};
    char *v1[]={"-C","-q","-ltrace","-Vfixture","-h",0},*v2[]={"-l",0},*v3[]={0};
    char **expected[]={v1,v2,v3};
    const int argc[]={8,3,3};
    for(int repeat=0;repeat<64;repeat++)for(int k=0;k<3;k++)for(int fail=0;fail<2;fail++){
        char prefix0[]="bk",prefix1[]="bkd",*nav[16]={prefix0,prefix1};
        char **input=inputs[k];char *original[9]={0};memcpy(original,input,((size_t)argc[k]+1)*sizeof(*input));
        argv_save(argc[k],input,nav,2);unsigned count=0;
        while(expected[k][count]){assert(nav[2+count]&&!strcmp(nav[2+count],expected[k][count]));count++;}
        assert(live==count&&!nav[2+count]);
        assert(finish(nav,2,fail)==fail&&!live);
        assert(nav[0]==prefix0&&nav[1]==prefix1&&!strcmp(prefix0,"bk")&&!strcmp(prefix1,"bkd"));
        for(unsigned j=0;j<=count;j++)assert(!nav[2+j]);
        assert(!memcmp(original,input,((size_t)argc[k]+1)*sizeof(*input)));
        argv_release(nav,2);assert(!live);
    }
    puts("PASS: actual forwarded argument-copy ownership on both exits (384 invocations)");
    return 0;
}
C
"${CC:-cc}" -std=gnu99 -O2 -Wall -Wextra -Werror "$@" "$work/argv.c" -o "$work/argv"
"$work/argv"
