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
awk '/^pass2_release\(opts \*o\)$/ {p=1;n++;print "static void"} p {print} p && /^}/ {p=0} END {if(n!=1)exit 1}' src/resolve.c > "$work/pass2-release.h"
awk '/^resolve_options_release\(opts \*o\)$/ {p=1;n++;print "static void"} p {print} p && /^}/ {p=0} END {if(n!=1)exit 1}' src/resolve.c > "$work/options-release.h"
awk '/^resolve_release_pass2_quit\(resolve \*rs\)$/ {p=1;n++;print "static void"} p {print} p && /^}/ {p=0} END {if(n!=1)exit 1}' src/resolve.c > "$work/quit-release.h"
awk '/^resolve_run\(opts \*o\)$/ {p=1;n++;print "static int"} p {print} p && /^}/ {p=0} END {if(n!=1)exit 1}' src/resolve.c > "$work/run.h"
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
    char **nav,**includes,**excludes,**aliases,**notmerged,**complist,**pass2_names;
    struct resolve *pass2_current;
    char *mergeprog,*comment;
} opts;
static void *localDB,*resyncDB;
static int nfiles,tick,nticks;
static jmp_buf cleanup_jmp, fatal_jmp;
static void *options_heap;
static __attribute__((unused)) void *fixture_new(size_t n){assert(!options_heap);return options_heap=calloc(1,n);}
static void __attribute__((unused)) fixture_free(void *p){if(p==options_heap)options_heap=0;free(p);}
#define new(type) (type*)fixture_new(sizeof(type))
static unsigned owned,closed,lists,posts;
static int scenario,position,optind;
static char *optarg;
static char *prog="resolve";
static void *mdbm_mem(void){void *p=calloc(1,1);assert(p);owned++;return p;}
static void mdbm_close(void *p){assert(p&&owned);free(p);owned--;closed++;}
#include "cleanup.h"
static char **addLine(char **v,char *a){size_t n=0;if(v){while(v[n])n++;}else lists++;v=realloc(v,(n+2)*sizeof(*v));assert(v&&a);v[n]=a;v[n+1]=0;return v;}
static void freeLines(char **v,void (*f)(void *)){if(v){assert(lists);for(size_t i=0;v[i];i++)f(v[i]);free(v);lists--;}}
static char **bk_saveArg(char **v,char **av,int c){(void)av;if(c<0)return v;return addLine(v,strdup("option"));}
static int fixture_getopt(int n,char **v,const char *s,longopt *l){(void)n;(void)v;(void)s;(void)l;static const int options[]={'q','T','i','x','s'};optind=1;if(scenario==8)return -1;if(scenario==9)return -2;if(position==5)return -1;int c=options[position++];optarg=(c=='i'||c=='x'||(c=='s'&&scenario!=0))?"ordinary":0;return c;}
#define getopt fixture_getopt
static void bk_badArg(int c,char **v){(void)v;assert(c==-2&&scenario==9);longjmp(fatal_jmp,2);}
static void setmode(int f,int m){(void)f;(void)m;}
static void trigger_setQuiet(int q){assert(q==(scenario!=8));}
static int isdir(const char *p){(void)p;return 0;}
static int chdir(const char *p){(void)p;abort();}
static int gui_useDisplay(void){assert(scenario==8);return 0;}
static void proj_checkout(int n){assert(!n);}
static int bk_nested2root(int s){assert(!s);if(scenario==8)longjmp(fatal_jmp,1);return 1;}
static int exists(const char *p){assert(streq(p,ROOT2RESYNC));return scenario!=1;}
static int writable(const char *p){assert(streq(p,"."));return scenario!=2;}
static int proj_isCaseFoldingFS(int n){assert(!n);return 1;}
static char **nested_complist(int a,int b){assert(!a&&!b);return addLine(0,strdup("component"));}
static int passes(opts *o){assert(o->nav&&o->includes&&o->excludes&&o->complist);o->rootDB=mdbm_mem();o->idDB=mdbm_mem();o->goneDB=mdbm_mem();o->nav=addLine(o->nav,strdup("nested argument"));o->aliases=addLine(0,strdup("HERE"));o->notmerged=addLine(0,strdup("ordinary file"));if(scenario==5){freeStuff(o);longjmp(cleanup_jmp,1004);}if(scenario==6){longjmp(cleanup_jmp,1005);}if(scenario==7)o->quit=1;return scenario==3?0:3;}
static void resolve_post(opts *o,int c){assert(!o->rootDB&&!o->idDB&&!o->goneDB);assert(c==(scenario==3?0:3));posts++;}
static void resolve_free(struct resolve *rs){(void)rs;abort();}
#include "pass2-release.h"
#include "options-release.h"
#include "run.h"
#define free fixture_free
#include "main.h"
#undef free
static void fatal_test(void){
    char *av[]={"resolve",0};position=0;
    int rc=setjmp(fatal_jmp);
    if(!rc){resolve_main(1,av);abort();}
    assert(rc==(scenario==8?1:2));
    assert(!options_heap&&!owned&&!lists);
}
int main(void){
    const int expected[]={1,0,1,0,3,4,5,3};char *av[]={"resolve", "ordinary operand",0};
    for(int repeat=0;repeat<32;repeat++)for(scenario=0;scenario<8;scenario++){
        unsigned before=posts, prev=closed;position=0;
        assert(resolve_main(2,av)==expected[scenario]);
        assert(!options_heap&&!owned&&!lists);assert(posts==before+(scenario==3||scenario==4));
        assert(closed==prev+(scenario>=3?5:0));
    }
    for(int repeat=0;repeat<32;repeat++)for(scenario=8;scenario<10;scenario++)fatal_test();
    puts("PASS: actual resolve_main ownership across 256 ordinary/cleanup-jump and 64 pre-jump fatal fixture invocations");
    return 0;
}
C
"${CC:-cc}" -std=gnu99 -O2 -g -D_FORTIFY_SOURCE=2 -Wall -Wextra -Werror -Wno-parentheses "$@" "$work/main.c" -o "$work/main"
"$work/main"
# Compile the production pass4 function and its release helper. Repository
# operations are counted local fixtures; no subprocess or repository mutation.
awk '/^pass4a_release\(FILE \*f, FILE \*save, MDBM \*permDB, sccs \*s\)$/ {p=1;n++;print "static void"} p {print} p && /^}/ {p=0} END {if(n!=1)exit 1}' src/resolve.c > "$work/pass4-release.h"
awk '/^pass4_apply\(opts \*opts\)$/ {p=1;n++;print "static int"} p {print} p && /^}/ {p=0} END {if(n!=1)exit 1}' src/resolve.c > "$work/pass4.h"
cat > "$work/pass4.c" <<'C'
#define _GNU_SOURCE
#include <assert.h>
#include <setjmp.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#define unless(x) if(!(x))
#define EACH(v) for(i=1;v&&(v)[i];i++)
#define EACH_HASH(h) for((h)->kptr=0;(h)->kptr;)
#define ROOT2RESYNC "RESYNC"
#define RESYNC2ROOT ".."
#define CSETS_IN "CSETS_IN"
#define BACKUP_LIST "backup-list"
#define BACKUP_SFIO "backup-sfio"
#define PASS4_TODO "todo"
#define MAXPATH 1024
#define MAXKEY 2048
#define CMD_WRLOCK 1
#define CMD_IGNORE_RESYNC 2
#define CMD_NESTED_WRLOCK 4
#define CLEAN_MVRESYNC 1
#define CLEAN_ABORT 2
#define CLEAN_PENDING 4
#define CLEAN_NOSHOUT 8
#define CLEAN_OK 16
#define CLEAN_RESYNC 32
#define ADMIN_FORMAT 1
#define ADMIN_TIME 2
#define ADMIN_BK 4
#define SILENT 8
#define INIT_NOCKSUM 1
#define HASH_MEMHASH 1
#define DS_PENDING 1
#define SYS 0
#define stdlog (opts->log?opts->log:stderr)
typedef struct {int id;} MDBM;
typedef struct {char *sfile,*gfile;} sccs;
typedef struct {char *kptr;} hash;
typedef struct {FILE *log;int pass,from_pullpush,standalone,progress,quiet,applied,verbose,fullCheck,moveup;MDBM *idDB;} opts;
static int scenario,files,dbs,sccses,hashes,lists,opened,removed,linked,unapplied,restored,checked,cleanup_flags,saveco,iditems;
static int tick,nticks,nfiles=2;
static MDBM *localDB;
static jmp_buf done;
static void resolve_cleanup(opts *o,int flags){assert(o->pass==4);cleanup_flags=flags;longjmp(done,1);}
static void cmdlog_lock(int flags){assert(flags==(CMD_WRLOCK|CMD_IGNORE_RESYNC|CMD_NESTED_WRLOCK));}
static void unfinished(opts *o){if(scenario==1)resolve_cleanup(o,0);}
static int trigger(const char *cmd,const char *phase){assert(!strcmp(cmd,"apply")&&!strcmp(phase,"pre"));return scenario==2?3:0;}
static int fixture_chdir(const char *p){assert(!strcmp(p,ROOT2RESYNC)||!strcmp(p,RESYNC2ROOT));return 0;}
static int fixture_system(const char *cmd){assert(strstr(cmd,PASS4_TODO));return scenario==3;}
static int fixture_unlink(const char *p){return scenario==15&&!strcmp(p,"BitKeeper/log/HERE");}
static int fixture_chmod(const char *p,int mode){assert(!strcmp(p,PASS4_TODO)&&mode==0666);return 0;}
static FILE *fixture_fopen(const char *p,const char *mode){FILE *f=tmpfile();assert(f);files++;opened++;if(!strcmp(p,PASS4_TODO)){fputs("RESYNC/alpha\nRESYNC/beta\n",f);rewind(f);}else if(!strcmp(mode,"rt")){assert(!strcmp(p,BACKUP_LIST));fputs("alpha\nbeta\n",f);rewind(f);}return f;}
static int fixture_fclose(FILE *f){assert(f&&files);files--;return fclose(f);}
static int fnext(char *b,FILE *f){return fgets(b,MAXPATH,f)!=0;}
static void chop(char *b){size_t n=strlen(b);assert(n&&b[n-1]=='\n');b[n-1]=0;}
static MDBM *mdbm_mem(void){MDBM *d=malloc(sizeof(*d));assert(d);d->id=42;dbs++;return d;}
static void mdbm_close(MDBM *d){assert(d&&d->id==42&&dbs);d->id=0;dbs--;free(d);}
static sccs *make_sccs(const char *p){sccs *s=calloc(1,sizeof(*s));assert(s);s->sfile=strdup(p);s->gfile=strdup(p);sccses++;return s;}
static sccs *sccs_init(const char *p,int n){assert(!n);if(scenario==4)return 0;return make_sccs(p);}
static void sccs_free(sccs *s){assert(s&&sccses);free(s->sfile);free(s->gfile);free(s);sccses--;}
static int sccs_adminFlag(sccs *s,int flags){assert(s&&flags);return scenario==5;}
static int writeCheck(sccs *s,MDBM *d){assert(s&&d&&d->id==42);return scenario==7;}
static int sccs_ino(sccs *s){assert(s);return 1;}
static void sccs_sdelta(sccs *s,int n,char *key){assert(n==1);strcpy(key,s->sfile);}
static sccs *sccs_keyinit(int n,char *key,int flags,MDBM *d){assert(!n&&flags==INIT_NOCKSUM&&d);return scenario==13?0:make_sccs(key+7);}
static void proj_saveCO(sccs *s){assert(s);saveco++;}
static int sccs_clean(sccs *s,int flags){assert(s&&flags==SILENT);return scenario==6;}
static void idcache_item(MDBM *d,char *key,char *p){assert(d&&key&&p&&!strcmp(key+7,p));iditems++;}
static int BAMkey(const char *key){assert(key);return 0;}
static int proj_checkout(int n){assert(!n);return 3;}
static void proj_saveCOkey(int n,const char *p,int co){assert(!n&&p&&co==3);saveco++;}
static void progress(int a,int b){(void)a;(void)b;}
static void progress_adjustMax(int a,int b){(void)a;(void)b;}
static void progress_done(int a,const char *s){(void)a;(void)s;}
static void getMsg(const char *s,int n,char c,FILE *f){assert(s&&!n&&c=='='&&f==stderr);}
static int size(const char *p){assert(!strcmp(p,BACKUP_LIST));return scenario==13||scenario==14?0:1;}
static int sysio(const char *a,const char *b,int n,...){assert(!strcmp(a,BACKUP_LIST)&&!strcmp(b,BACKUP_SFIO)&&!n);return scenario==8;}
static hash *hash_new(int n){assert(n==HASH_MEMHASH);hash *h=calloc(1,sizeof(*h));assert(h);hashes++;return h;}
static void hash_free(hash *h){assert(h&&hashes);free(h);hashes--;}
static int rm_sfile(const char *p,hash *h){assert(p&&h);removed++;return scenario==9;}
static void concat_path(char *buf,const char *a,const char *b){sprintf(buf,"%s/%s",a,b);}
static int isdir(const char *p){(void)p;return 0;}
static void hash_deleteStr(hash *h,char *p){assert(h&&p);}
static void rmEmptyDirs(hash *h){assert(h);}
static char **addLine(char **v,char *p){size_t n=1;if(v){while(v[n])n++;}else{lists++;v=calloc(2,sizeof(*v));assert(v);}v=realloc(v,(n+2)*sizeof(*v));assert(v&&p);v[n]=p;v[n+1]=0;return v;}
static void freeLines(char **v,void (*f)(void *)){if(v){assert(lists);for(size_t n=1;v[n];n++)if(f)f(v[n]);free(v);lists--;}}
static void unapply(char **v){assert(!files);if(v)for(size_t n=1;v[n];n++){assert(!strcmp(v[n],n==1?"alpha":"beta"));unapplied++;}}
static void restore_backup(const char *p,int n){assert(!strcmp(p,BACKUP_SFIO)&&!n&&!files&&!lists&&!hashes);restored++;}
static int exists(const char *p){return (scenario==10&&!strcmp(p,"beta"))||(scenario==15&&!strcmp(p,"RESYNC/BitKeeper/log/HERE"));}
static int fileLink(const char *src,const char *dst){assert(!strncmp(src,"RESYNC/",7));assert(!strcmp(src+7,dst));if(scenario==11&&!strcmp(dst,"beta"))return 1;linked++;return 0;}
static int xfile_exists(const char *p,int n){(void)p;(void)n;return 0;}
static void xfile_store(const char *p,int n,const char *s){(void)p;(void)n;(void)s;abort();}
static void proj_dirstate(int n,const char *p,int e,int z){(void)n;(void)p;(void)e;(void)z;abort();}
static int fileMove(const char *a,const char *b){(void)a;(void)b;abort();}
static int chkCaseChg(char **v){(void)v;abort();}
static void proj_restoreAllCO(int n,MDBM *d,int t,int z){assert(!n&&d&&!t&&!z);}
static int proj_sync(int n){assert(!n);return 0;}
static void sync(void){abort();}
static int run_check(int q,int v,char **a,int n,int *part){assert(q&&!v&&a&&!n);checked++;*part=0;return scenario==12;}
static int proj_isComponent(int n){assert(!n);return 0;}
#define fopen fixture_fopen
#define fclose fixture_fclose
#define system fixture_system
#define chdir fixture_chdir
#define unlink fixture_unlink
#define chmod fixture_chmod
#include "pass4-release.h"
#include "pass4.h"
static void run(void){
        MDBM id={42};
        opts o={0};o.idDB=&id;o.quiet=1;
        files=dbs=sccses=hashes=lists=opened=removed=linked=unapplied=restored=checked=cleanup_flags=saveco=iditems=0;
        if(!setjmp(done)){pass4_apply(&o);abort();}
        assert(!files&&!dbs&&!sccses&&!hashes&&!lists);
        assert(cleanup_flags==(scenario==0||scenario==13||scenario==14?(CLEAN_OK|CLEAN_RESYNC|CLEAN_PENDING):scenario==2?(CLEAN_NOSHOUT|CLEAN_MVRESYNC):0));
        if(scenario==1||scenario==2)assert(!opened);
        if((scenario>=10&&scenario<=12)||scenario==15){assert(restored==1);assert(unapplied==(scenario==12||scenario==15?2:1));}
        if(scenario==9)assert(restored==1&&!unapplied);
        if(scenario==0||scenario==13||scenario==14){assert(linked==2&&checked==1&&!restored&&saveco==2);assert(iditems==(scenario==13?0:2));}
        if(scenario>=3&&scenario<=8)assert(!restored&&!linked);
}
int main(void){
    for(int rep=0;rep<16;rep++)for(scenario=0;scenario<16;scenario++)run();
    puts("PASS: actual pass4 ordinary ownership and rollback order across 256 fixture invocations");
    return 0;
}
C
"${CC:-cc}" -std=gnu99 -O2 -g -D_FORTIFY_SOURCE=2 -Wall -Wextra -Werror -Wno-parentheses "$@" "$work/pass4.c" -o "$work/pass4"
"$work/pass4"
# Actual pass2 enumeration and actual res_abort/resolve_free, with ordinary
# in-memory directory/SCCS records. The cleanup jump models the existing
# completed abort (no actual repository operations or subprocesses).
awk '/^pass2_renames\(opts \*opts\)$/ {p=1;n++;print "static int"} p{print} p && /^}/ {p=0} END {if(n!=1)exit 1}' src/resolve.c > "$work/pass2.h"
awk '/^res_quit\(resolve \*rs\)$/ {p=1;n++;print "static int"} p {print} p && /^}/ {p=0} END {if(n!=1)exit 1}' src/resolve_create.c > "$work/pass2-quit.h"
awk '/^res_abort\(resolve \*rs\)$/ {p=1;n++;print "static int"} p{print} p && /^}/ {p=0} END {if(n!=1)exit 1}' src/resolve_create.c > "$work/pass2-abort.h"
awk '/^resolve_free\(resolve \*rs\)$/ {p=1;n++;print "static void"} p{print} p && /^}/ {p=0} END {if(n!=1)exit 1}' src/resolve_generic.c > "$work/pass2-free.h"
cat > "$work/pass2.c" <<'C'
#define _GNU_SOURCE
#include <assert.h>
#include <errno.h>
#include <setjmp.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <strings.h>
#define unless(x) if(!(x))
#define EACH(v) for(i=1;v&&(v)[i];i++)
#define MAXPATH 1024
#define INIT_NOCKSUM 1
#define DIR_CONFLICT 1
#define COMP_CONFLICT 2
#define CLEAN_ABORT 2
#define ROOT2RESYNC "RESYNC"
#define RESYNC2ROOT ".."
#define RESOLVE_LOCK "resolve lock"
#define HASGRAPH(s) ((s)->graph)
#define PATHNAME(s,d) ((void)(d),(s)->path)
typedef struct {int graph;char *path;} sccs;
typedef struct {char *local,*gca,*remote;} names;
typedef struct resolve resolve;
typedef struct {int debug,resolveNames,renames2,progress,noconflicts;char **pass2_names;resolve *pass2_current;FILE *log;void *rootDB,*idDB,*goneDB;char **aliases,**complist,**nav,**includes,**excludes,**notmerged;} opts;
struct resolve {opts *opts;sccs *s;int d;char *dname,*key;names *gnames,*snames,*revs;};
static int scenario,lists,records,scs,created,renamed,confirms,rollbacks,closed;
static int tick,nfiles=3,nticks;
static int dbs,restored,unlocked,quit_status,logclosed;
static void *localDB,*resyncDB;
static void *db(void){void *p=calloc(1,1);assert(p);dbs++;return p;}
static void mdbm_close(void *p){assert(p&&dbs);free(p);dbs--;}
static int log_close(FILE *f){assert(f&&f!=stderr);logclosed++;return fclose(f);}
#define fclose log_close
#include "cleanup.h"
#undef fclose
static resolve *active;
static jmp_buf done;
static int exists(const char *p){if(!strcmp(p,"BitKeeper/RENAMES/SCCS"))return scenario!=0;return !strstr(p,"stale");}
static char **getdir(const char *p){assert(!strcmp(p,"BitKeeper/RENAMES/SCCS"));char **v=calloc(6,sizeof(*v));assert(v);lists++;v[1]=strdup("s.alpha");v[2]=strdup("s.stale");v[3]=strdup("x.other");v[4]=strdup("s.beta");return v;}
static int nLines(char **v){int n=0;if(v)while(v[n+1])n++;return n;}
static void freeLines(char **v,void (*f)(void *)){if(v){assert(lists);for(int i=1;v[i];i++)f(v[i]);free(v);lists--;}}
static void progress_adjustMax(int a,int b){(void)a;(void)b;}
static void progress(int a,int b){(void)a;(void)b;}
static sccs *sccs_init(const char *p,int f){assert(f==INIT_NOCKSUM);sccs *s=calloc(1,sizeof(*s));assert(s);scs++;s->graph=1;s->path=strdup(p);return s;}
static void sccs_free(sccs *s){if(s){assert(scs);free(s->path);free(s);scs--;closed++;}}
static void freenames(names *n,int whole){if(n){free(n->local);free(n->gca);free(n->remote);if(whole)free(n);}}
static resolve *resolve_init(opts *o,sccs *s){assert(!active);resolve *r=calloc(1,sizeof(*r));assert(r);active=r;records++;r->opts=o;r->s=s;r->d=1;r->key=strdup("ordinary key");r->dname=strdup("ordinary name");if(scenario==7){r->gnames=calloc(1,sizeof(names));assert(r->gnames);r->gnames->local=strdup("ordinary rename");}return r;}
static void tracked_free(void *p){if(p&&p==active){assert(records==1);active=0;records--;}free(p);}
#define free tracked_free
#include "pass2-free.h"
#include "pass2-release.h"
#include "options-release.h"
#include "quit-release.h"
#undef free
static int slotTaken(resolve *r,char *p,int n){assert(r&&p&&!n);return (scenario>=2&&scenario<=6)||scenario==8?DIR_CONFLICT:0;}
static int confirm(const char *s){assert(!strcmp(s,"Abort patch?"));confirms++;return scenario!=6;}
static void resolve_cleanup(opts *o,int what){assert(o&&what==CLEAN_ABORT&&active&&!active->s&&!scs);rollbacks++;longjmp(done,1);}
#include "pass2-abort.h"
static int chdir(const char *p){assert(!strcmp(p,RESYNC2ROOT));return 0;}
static void proj_restoreAllCO(int a,int b,int c,int d){assert(!a&&!b&&!c&&!d&&active&&active->s&&dbs==5&&lists>=6&&!unlocked);restored++;}
static void sccs_unlockfile(const char *p){assert(!strcmp(p,RESOLVE_LOCK)&&restored==1);
    if(scenario==8){assert(!records&&!active&&!scs&&!lists&&!dbs&&logclosed==1);}
    else{assert(scenario==9&&records==1&&active&&scs==1&&lists==6&&dbs==5&&!logclosed);}
    unlocked++;
}
static __attribute__((noreturn)) void fixture_exit(int status){assert(restored==1&&unlocked==1&&!rollbacks);quit_status=status;longjmp(done,2);}
#define exit fixture_exit
#include "pass2-quit.h"
#undef exit

static int resolve_create(resolve *r,int conf){assert(conf==DIR_CONFLICT);if(scenario==5||scenario==6)return res_abort(r);if(scenario==8)return res_quit(r);return scenario==4?EAGAIN:1;}
static int rename_file(resolve *r){renamed++;if(scenario==7)return res_abort(r);return 0;}
static int create(resolve *r){assert(r&&r->s);created++;return 0;}
#include "pass2.h"
static int run(opts *o){int returned=setjmp(done);if(returned)return -returned;return pass2_renames(o);}
static char **one_line(void){char **v=calloc(3,sizeof(*v));assert(v);lists++;v[1]=strdup("ordinary option");return v;}
static void prepare_quit(opts *o){o->aliases=one_line();o->complist=one_line();o->nav=one_line();o->includes=one_line();o->excludes=one_line();o->notmerged=one_line();o->rootDB=db();o->idDB=db();o->goneDB=db();localDB=db();resyncDB=db();o->log=tmpfile();assert(o->log);}
static void quit_test(void){opts o={0};o.resolveNames=1;lists=records=scs=created=renamed=confirms=rollbacks=closed=dbs=restored=unlocked=quit_status=logclosed=0;prepare_quit(&o);
    if(scenario==8){assert(run(&o)==-2);assert(!records&&!active&&!scs&&!lists&&!dbs&&!o.log&&!localDB&&!resyncDB);}
    else{resolve *r=resolve_init(&o,sccs_init("ordinary",INIT_NOCKSUM));if(!setjmp(done)){res_quit(r);abort();}assert(active==r&&records==1&&dbs==5&&lists==6);resolve_free(r);resolve_options_release(&o);}
    assert(restored==1&&unlocked==1&&quit_status==1&&!rollbacks&&logclosed==1&&!records&&!active&&!scs&&!lists&&!dbs);
}

int main(void){
    for(int rep=0;rep<32;rep++)for(scenario=0;scenario<8;scenario++){
        opts o={0};o.resolveNames=scenario!=2;o.noconflicts=scenario==3;
        lists=records=scs=created=renamed=confirms=rollbacks=closed=0;
        int rc=run(&o);
        assert(rc==(scenario==0?0:(scenario==5||scenario==7?-1:2)));
        if(scenario==5||scenario==7){assert(rollbacks==1&&confirms==1&&scs==0&&closed==1);assert(lists==1&&records==1&&active&&!active->s);}
        else assert(!lists&&!records&&!scs&&!active&&!rollbacks);
        /* Same caller-owned release used after the existing cleanup jump. */
        pass2_release(&o);pass2_release(&o);
        assert(!lists&&!records&&!scs&&!active&&!o.pass2_names&&!o.pass2_current);
        if(scenario==1||scenario==4)assert(created==2);
        if(scenario==6)assert(confirms==2&&!created&&closed==2);
        if(scenario==7)assert(renamed==1);
    }
    for(int rep=0;rep<32;rep++)for(scenario=8;scenario<10;scenario++)quit_test();
    puts("PASS: actual pass2 enumeration/confirmed-abort ownership across 256 fixture invocations");
    puts("PASS: actual pass2 and non-pass2 ordinary quit ownership/order across 64 fixture invocations");
    return 0;
}
C
"${CC:-cc}" -std=gnu99 -O2 -g -D_FORTIFY_SOURCE=2 -Wall -Wextra -Werror -Wno-parentheses "$@" "$work/pass2.c" -o "$work/pass2"
if ! "$work/pass2" 2>"$work/pass2-diagnostics"; then cat "$work/pass2-diagnostics" >&2; exit 1; fi
