#!/bin/sh
# Compile the production resolve cleanup fragments against counted,
# local ownership fixtures. The historical tests exercise the real CLI.
set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
trap 'exit 1' HUP INT TERM
awk '/^freeStuff\(opts \*opts\)$/ {p=1;n++;print "static void"} p {print} p && /^}/ {p=0} END {if(n!=1)exit 1}' src/resolve.c > "$work/cleanup.h"
awk '/^[[:space:]]*conflicts = find_files\(opts, 0\);/ {p=1;n++} p&&n==1 {if(/resolve_tags\(opts\);/)exit;print}' src/resolve.c > "$work/conflicts.h"
# Extract the exact error path release, not its unrelated UI behavior.
awk '/^err:[[:space:]]*freeLines\(conflicts, free\);/ {sub(/^err:/,"");print;n++} END{if(n!=1)exit 1}' src/resolve.c > "$work/error.h"
awk '/^c_quit\(resolve \*rs\)$/ {p=1;n++;print "static int"} p {print} p && /^}/ {p=0} END {if(n!=1)exit 1}' src/resolve_contents.c > "$work/quit.h"
for file in cleanup conflicts error quit; do test -s "$work/$file.h"; done
cat > "$work/test.c" <<'C'
#include <assert.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
typedef struct {FILE *log;void *rootDB,*idDB,*goneDB;int progress,debug,errors,quit;} opts;
static unsigned owned, closed, lists;
static void *db(void) {void *p=calloc(1,1);assert(p);owned++;return p;}
static void mdbm_close(void *p){assert(p&&owned);free(p);owned--;closed++;}
#include "cleanup.h"
static char **find_files(opts *o,int pfiles) {
    (void)o;(void)pfiles;
    char **v=calloc(3,sizeof(*v));assert(v);
    v[1]=malloc(7);assert(v[1]);memcpy(v[1],"s.file",7);lists++;return v;
}
static void freeLines(char **v,void (*f)(void *)){
    if(v){assert(lists);f(v[1]);free(v);lists--;}
}
static int nLines(char **v){return v?1:0;}
static void progress_adjustMax(int a,int b){(void)a;(void)b;}
static void progress(int a,int b){(void)a;(void)b;}
static int tick,nfiles=1,nticks;
#define EACH(v) for(i=1;(v)&&(v)[i];i++)
#define streq(a,b) (!strcmp((a),(b)))
#define unless(x) if(!(x))
static int fault, restored, unlocked, cwd_changed;
#define RESYNC2ROOT ".."
#define ROOT2RESYNC "RESYNC"
#define RESOLVE_LOCK "RESYNC/lock"
static int exists(const char *p){return !strcmp(p,"../RESYNC")||!strcmp(p,"file");}
static void chdir(const char *p){assert(!strcmp(p,".."));cwd_changed++;}
static void proj_restoreAllCO(int a,int b,int c,int d){assert(!a&&!b&&!c&&!d&&cwd_changed>restored);restored++;}
static void sccs_unlockfile(const char *p){assert(!strcmp(p,"RESYNC/lock")&&restored>unlocked);unlocked++;}
typedef struct {char *gfile;int locked;} fake_sccs;
typedef struct {opts *opts;fake_sccs *s;} resolve;
#define LOCKED(s) ((s)->locked)
#define SILENT 0
static int marked;
static fake_sccs *sccs_restart(fake_sccs *s){return s;}
static void sccs_unedit(fake_sccs *s,int mode){assert(!mode);s->locked=0;}
static void xfile_store(const char *p,int type,const char *s){assert(!strcmp(p,"file")&&type=='a'&&!*s);marked++;}
#include "quit.h"
static void conflict(opts *o,char *v){(void)v;o->errors=fault==1;o->quit=fault==2;}
static int conflict_test(int fail){
    opts o={0};opts *opts=&o;char **conflicts=0;int i;
    fault=fail;
#include "conflicts.h"
    /* Successful resolution must drop the first list before the next pass. */
    assert(!conflicts&&!lists);
    goto err; /* also model a later error after successful cleanup */
err:
#include "error.h"
    assert(!lists);
    return 0;
}
int main(void){
    for(int i=0;i<64;i++){
        opts o={tmpfile(),db(),db(),db(),0,0,0,0};assert(o.log);
        unsigned prev=closed;
        freeStuff(&o);assert(!o.log&&!o.rootDB&&!o.idDB&&!o.goneDB);
        assert(!owned&&closed==prev+3);
        freeStuff(&o);assert(!owned&&closed==prev+3);
        o.log=stderr;o.idDB=db();
        freeStuff(&o);assert(!o.log&&!owned&&closed==prev+4);
        freeStuff(&o);assert(!owned&&closed==prev+4);
        assert(fputs("",stderr)>=0);
        assert(conflict_test(0)==0&&conflict_test(1)==0);
        int before=restored;
        assert(conflict_test(2)==1&&!lists&&restored==before+1&&unlocked==restored);
        fake_sccs s={"file",1};resolve rs={&o,&s};o.quit=0;
        int m=marked;
        assert(c_quit(&rs)==1&&o.quit&&marked==m+1&&restored==before+1);
        fake_sccs missing={"missing",1};rs.s=&missing;o.quit=0;
        assert(c_quit(&rs)==1&&o.quit&&!missing.locked&&marked==m+1);
    }
    puts("PASS: actual resolve cleanup closes each owned DB once and releases conflict lists on success/error/quit");
}
C
case "${RESOLVE_EXIT_SANITIZE:-0}" in
  0) set --;;
  1) set -- -fsanitize=undefined -fno-sanitize-recover=all;;
  2) set -- -fsanitize=address,undefined -fno-sanitize-recover=all -fno-omit-frame-pointer;;
  *) exit 2;;
esac
"${CC:-cc}" -std=gnu99 -O2 -g -D_FORTIFY_SOURCE=2 -Wall -Wextra -Werror "$@" "$work/test.c" -o "$work/test"
"$work/test"
# Exercise the actual command entry, including early exits and updated state
# crossing the existing cleanup jump. Only the surrounding repo operations
# are inert; no repository files, subprocesses or network are needed.
awk '/^resolve_main\(int ac, char \*\*av\)$/ {p=1;n++;print "static int"} p {print} p && /^}/ {p=0} END {if(n!=1)exit 1}' src/resolve.c > "$work/main.h"
cat > "$work/main.c" <<'C'
#define _GNU_SOURCE
#include <assert.h>
#include <setjmp.h>
#include <stdio.h>
#include <stdlib.h>
#include <strings.h>
#include <string.h>
#define unless(x) if(!(x))
#define new(type) (type*)calloc(1,sizeof(type))
#define T_PERF(x) ((void)0)
#define ROOT2RESYNC "RESYNC"
#define _O_TEXT 0
#define streq(a,b) (!strcmp(a,b))
typedef struct {const char *name; int c;} longopt;
typedef void MDBM;
typedef struct {
    unsigned pass1,pass2,pass3,pass4,automerge,advance,noconflicts,debug,force,quiet,remerge,standalone,textOnly,partial,verbose,autoOnly,batch,progress,from_pullpush,nested,quit;
    FILE *log;
    void *rootDB,*idDB,*goneDB;
    char **nav,**includes,**excludes,**aliases,**notmerged,**complist;
    char *mergeprog,*comment;
} opts;
static void *localDB,*resyncDB;
static int nfiles,tick,nticks;
static jmp_buf cleanup_jmp;
static unsigned owned,closed,lists,posts;
static int scenario,position,optind;
static char *optarg;
static char *prog="resolve";
static void *mdbm_mem(void){void *p=calloc(1,1);assert(p);owned++;return p;}
static void mdbm_close(void *p){assert(p&&owned);free(p);owned--;closed++;}
#include "cleanup.h"
static char **addLine(char **v,char *a){size_t n=0;if(v){while(v[n])n++;}else lists++;v=realloc(v,(n+2)*sizeof(*v));assert(v&&a);v[n]=a;v[n+1]=0;return v;}
static void freeLines(char **v,void (*f)(void *)){if(v){assert(lists);for(size_t i=0;v[i];i++)f(v[i]);free(v);lists--;}}
static char **bk_saveArg(char **v,char **av,int c){(void)av;(void)c;return addLine(v,strdup("option"));}
static int fixture_getopt(int n,char **v,const char *s,longopt *l){(void)n;(void)v;(void)s;(void)l;static const int options[]={'q','T','i','x','s'};optind=1;if(position==5)return -1;int c=options[position++];optarg=(c=='i'||c=='x'||(c=='s'&&scenario!=0))?"ordinary":0;return c;}
#define getopt fixture_getopt
static void bk_badArg(int c,char **v){(void)c;(void)v;abort();}
static void setmode(int f,int m){(void)f;(void)m;}
static void trigger_setQuiet(int q){assert(q);}
static int isdir(const char *p){(void)p;return 0;}
static int chdir(const char *p){(void)p;abort();}
static int gui_useDisplay(void){abort();}
static void proj_checkout(int n){assert(!n);}
static int bk_nested2root(int s){assert(!s);return 1;}
static int exists(const char *p){assert(streq(p,ROOT2RESYNC));return scenario!=1;}
static int writable(const char *p){assert(streq(p,"."));return scenario!=2;}
static int proj_isCaseFoldingFS(int n){assert(!n);return 1;}
static char **nested_complist(int a,int b){assert(!a&&!b);return addLine(0,strdup("component"));}
static int passes(opts *o){assert(o->nav&&o->includes&&o->excludes&&o->complist);o->rootDB=mdbm_mem();o->idDB=mdbm_mem();o->goneDB=mdbm_mem();o->nav=addLine(o->nav,strdup("nested argument"));o->aliases=addLine(0,strdup("HERE"));o->notmerged=addLine(0,strdup("ordinary file"));if(scenario==5){freeStuff(o);longjmp(cleanup_jmp,1004);}if(scenario==6){longjmp(cleanup_jmp,1005);}if(scenario==7)o->quit=1;return scenario==3?0:3;}
static void resolve_post(opts *o,int c){assert(!o->rootDB&&!o->idDB&&!o->goneDB);assert(c==(scenario==3?0:3));posts++;}
#include "main.h"
int main(void){
    const int expected[]={1,0,1,0,3,4,5,3};char *av[]={"resolve", "ordinary operand",0};
    for(int repeat=0;repeat<32;repeat++)for(scenario=0;scenario<8;scenario++){
        unsigned before=posts, prev=closed;position=0;
        assert(resolve_main(2,av)==expected[scenario]);
        assert(!owned&&!lists);assert(posts==before+(scenario==3||scenario==4));
        assert(closed==prev+(scenario>=3?5:0));
    }
    puts("PASS: actual resolve_main ownership across 256 ordinary/cleanup-jump fixture invocations");
    return 0;
}
C
"${CC:-cc}" -std=gnu99 -O2 -g -D_FORTIFY_SOURCE=2 -Wall -Wextra -Werror -Wno-parentheses "$@" "$work/main.c" -o "$work/main"
"$work/main"
