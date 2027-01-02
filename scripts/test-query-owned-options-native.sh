#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
trap 'exit 1' HUP INT TERM
awk '/^private struct  \{/ {p=1} p==1 {print} /^} opts;/ {p=0;n++} /^grep_main\(int ac, char \*\*av\)/ {print "static int";p=2} p==2 {print} p==2 && /^}/ {n++;p=0} END {if(n!=2)exit 1}' src/grep.c > "$work/grep.h"
cat > "$work/test.c" <<'C'
#include <assert.h>
#include <ctype.h>
#include <setjmp.h>
#include <stdarg.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#define private static
#define unless(x) if(!(x))
#define streq(a,b) (!strcmp(a,b))
typedef uint32_t u32;
typedef size_t PCRE2_SIZE;
typedef int pcre2_code;
#define PCRE2_CASELESS 1
#define PCRE2_ANCHORED 2
#define PCRE2_ENDANCHORED 4
#define GET_RELPATH 1
#define GET_LINENUM 2
#define GET_MODNAME 4
#define GET_PREFIXDATE 8
#define GET_REVNUMS 16
#define GET_SERIAL 32
#define GET_USER 64
static unsigned live,vector_count,spawned;
static int compile_fail,spawn_fail,run_fail,close_fail,exit_status;
static int optind; static char *optarg; static jmp_buf env;
static const char *expected;
static void *own(size_t n) {void *p=malloc(n);assert(p);++live;return p;}
static void release(void *p){if(p){assert(live);--live;free(p);}}
static char *aprintf(const char *fmt,...){char b[128];va_list a;va_start(a,fmt);int n=vsnprintf(b,sizeof b,fmt,a);va_end(a);assert(n>=0 && n<(int)sizeof b);char *p=own(n+1);memcpy(p,b,n+1);return p;}
static char **addLine(char **v,char *a){if(!v){v=own(16*sizeof *v);vector_count=0;v[0]=NULL;}assert(vector_count<14);v[++vector_count]=a;v[vector_count+1]=NULL;return v;}
static unsigned nLines(char **v){assert(v);return vector_count;}
static void freeLines(char **v,void (*fn)(void *)){assert(!fn);release(v);}
static int fixture_getopt(int ac,char **av,const char *opts,void *unused){(void)opts;(void)unused;if(optind>=ac||av[optind][0]!='-')return EOF;char c=av[optind++][1];assert(c=='r'||c=='R'||c=='c'||c=='q');optarg=c=='q'?NULL:av[optind++];return c;}
static int annotate_args(int flags,const char *s){(void)s;return flags;}
static void bk_badArg(int c,char **v){(void)c;(void)v;abort();}
static void usage(void){abort();}
static pcre2_code *regex_compile(const char *pat,uint32_t flags,int *err,size_t *off){assert(!strcmp(pat,"pattern")&&!flags);(void)err;(void)off;return compile_fail?NULL:own(sizeof(pcre2_code));}
static void pcre2_code_free(pcre2_code *p){release(p);}
static int fixture_putenv(const char *s){assert(!strcmp(s,"BK_PRINT_EACH_NAME=YES"));return 0;}
static FILE *popenvp(char **v,const char *mode){assert(!strcmp(v[0],"bk")&&!strcmp(mode,"r"));unsigned found=0;for(unsigned i=0;v[i];i++)if(!strcmp(v[i],expected))found++;assert(found==1);spawned++;return spawn_fail?NULL:stdin;}
static int fixture_pclose(FILE *f){assert(f==stdin);return close_fail;}
static int doit(FILE *f,pcre2_code *re);
static __attribute__((noreturn)) void fixture_exit(int code){exit_status=code;longjmp(env,1);}
#define getopt fixture_getopt
#define putenv fixture_putenv
#define pclose fixture_pclose
#define free release
#define exit fixture_exit
#include "grep.h"
#undef exit
#undef free
static int doit(FILE *f,pcre2_code *re){assert(f==stdin&&re);opts.found=1;return run_fail;}
static void check(char **av,int ac,int status,unsigned want_spawn){memset(&opts,0,sizeof opts);optind=1;spawned=0;if(!setjmp(env))grep_main(ac,av);assert(exit_status==status && spawned==want_spawn && live==0);}
int main(void){
 char *r[]={"grep","-r","1.1","-r","1.2","pattern","file",NULL};
 char *g[]={"grep","-c","today","-R","1.1..1.2","pattern","file",NULL};
 char *mix[]={"grep","-r","1.2","-R","1.1..1.2","pattern","file",NULL};
 for(unsigned i=0;i<32;i++){
  expected="-r1.2";check(r,7,0,1);expected="-R1.1..1.2";check(g,7,0,1);
  compile_fail=1;check(g,7,2,0);compile_fail=0;
  check(mix,7,2,0);spawn_fail=1;check(g,7,2,1);spawn_fail=0;
  run_fail=2;check(g,7,2,1);run_fail=0;close_fail=1;check(g,7,2,1);close_fail=0;
 }
 return 0;
}
C
case ${QUERY_OPTIONS_SANITIZE:-0} in
 0) set --;;
 1) set -- -fsanitize=undefined -fno-sanitize-recover=all;;
 2) set -- -fsanitize=address,undefined -fno-sanitize-recover=all;;
 *) exit 2;;
esac
"${CC:-cc}" -std=gnu99 -O2 -Wall -Wextra -Werror "$@" "$work/test.c" -o "$work/test"
"$work/test"
echo 'PASS: actual grep option ownership for repeated revision/date/range and ordinary command outcomes'
# Actual log/prs entry ownership. Format lookup, file scans and range/pager
# operations are ordinary local fixtures, never external calls.
awk '/^log_options_release\(Opts \*opts\)$/ {p=1;n++;print "static void"} p {print} p && /^}/ {p=0} END {if(n!=1)exit 1}' src/prs.c > "$work/log-release.h"
awk '/^log_main\(int ac, char \*\*av\)$/ {p=1;n++;print "static int"} p {print} p && /^}/ {p=0} END {if(n!=1)exit 1}' src/prs.c > "$work/log-main.h"
cat > "$work/log.c" <<'C'
#define _GNU_SOURCE
#include <assert.h>
#include <setjmp.h>
#include <stdarg.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#define unless(x) if(!(x))
#define streq(a,b) (!strcmp(a,b))
#define T_DEBUG(...) ((void)0)
#define INIT_NOCKSUM 1
#define PRS_ALL 1
#define PRS_LF 2
#define RANGE_LATTICE 1
#define RANGE_LONGEST 2
#define RANGE_SET 4
#define SILENT 8
#define D_SET 1
#define HASGRAPH(s) ((s)->graph)
#define MERGE(s,d) ((void)(s),(void)(d),0)
#define PARENT(s,d) ((void)(s),(d)-1)
#define FLAGS(s,d) ((s)->flags[(d)])
#define REV(s,d) ((void)(s),(void)(d),"1.1")
#define TREE(s) ((void)(s),1u)
typedef unsigned ser_t;
typedef struct {char *rstart,*rstop;} RANGE;
typedef struct {int flags,doheader,reverse,nrevs;char *dspec,**begin,*end;RANGE rargs;char *baseline;} Opts;
typedef struct {char *sfile,*gfile;int graph;ser_t rstart,rstop;unsigned flags[3];} sccs;
typedef struct {const char *name;int n;} longopt;
static unsigned live,logged,scanned,scandone,pagers,waits;
static int scenario,position,optind,exit_status;
static jmp_buf done;
static char *optarg,*prog="log",*bk_data="local";
static void *own(size_t n){void *p=calloc(1,n);assert(p);live++;return p;}
#define new(type) (type*)own(sizeof(type))
static void release(void *p){if(p){assert(live);live--;free(p);}}
static char *copy(const char *s){char *p=own(strlen(s)+1);strcpy(p,s);return p;}
static char **addLine(char **v,char *a){size_t n=1;if(v){while(v[n])n++;}else v=own(16*sizeof(*v));assert(n<15);v[n]=a;v[n+1]=0;return v;}
static void freeLines(char **v,void (*f)(void *)){if(v){for(size_t n=1;v[n];n++)f(v[n]);release(v);}}
static char *aprintf(const char *fmt,...){char b[128];va_list a;va_start(a,fmt);int n=vsnprintf(b,sizeof b,fmt,a);va_end(a);assert(n>=0&&n<(int)sizeof b);return copy(b);}
static int fixture_getopt(int n,char **v,const char *s,longopt *l){(void)n;(void)v;(void)s;(void)l;optind=1;optarg="ordinary";int p=position++;
    if(p==0&&(scenario==1||scenario==2||scenario==3||scenario==5||scenario==6))return 330;
    if(p==1&&scenario==1)return 300;
    if(p==1&&scenario==5)return 'd';
    if(p==2&&scenario==5)return 'o';
    if(p==1&&scenario==6)return 'd';
    if(p==2&&scenario==6)return 'd';
    if(p==0&&scenario==4)return 'S';
    if(p==0&&(scenario==7||scenario==8))return 'd';
    if(p==1&&scenario==7)return 'r';
    if(p==2&&scenario==7)return 'C';
    if(p==1&&scenario==8)return 'p';
    if(p==2&&scenario==8)return 'C';
    if(p==0&&scenario==9)return 'd';
    if(p==1&&scenario==9)return -2;
    if(p==0&&scenario>=13&&scenario<=15){optarg="/private/local-parent";return 'L';}
    return -1;
}
#define getopt fixture_getopt
static __attribute__((noreturn)) void fixture_exit(int rc){exit_status=rc;longjmp(done,1);}
static __attribute__((noreturn)) void usage(void){fixture_exit(1);}
static __attribute__((noreturn)) void bk_badArg(int c,char **v){assert(c==-2&&v);fixture_exit(2);}
static char *loadfile(const char *p,int n){assert(p&&!n);if(scenario==1||scenario==2)return 0;return copy("ordinary format");}
static char *bk_searchFile(const char *p){assert(!strcmp(p,"dspec-prs")||!strcmp(p,"dspec-log"));return scenario==3?0:copy("ordinary default path");}
static void dspec_collapse(char **p,char **begin,char **end){assert(p&&*p);if(begin){assert(!*begin&&end&&!*end);*begin=copy("begin");*end=copy("end");}}
static int range_addArg(RANGE *r,char *p,int date){assert(r&&p&&!date);if(r->rstart)r->rstop=p;else r->rstart=p;return 0;}
static int range_urlArg(RANGE *r,char *url,int standalone,char **owned){assert(r&&url&&!strcmp(url,"/private/local-parent")&&!standalone&&owned&&!*owned&&scenario>=13&&scenario<=15);if(scenario==14)return -1;*owned=copy("@1.2");r->rstart=*owned;return scenario==15?-1:0;}
static int mkpager(void){pagers++;return 0;}
static char *sfiles_local(char *r,char *s){assert(scenario==13&&r&&!strcmp(r,"@1.2")&&!strcmp(s,"rm"));scanned++;return "ordinary file";}
static char *sfileFirst(char *p,char **v,int n){assert(p&&v&&!n);scanned++;return scenario==10?0:"ordinary file";}
static char *sfileNext(void){return 0;}
static char *sfileRev(void){return 0;}
static int sfileDone(void){scandone++;return scenario==11;}
static sccs *sccs_init(char *n,int flags){assert(n&&flags==INIT_NOCKSUM);sccs *s=own(sizeof(*s));s->sfile=n;s->gfile=n;s->graph=1;return s;}
static void sccs_free(sccs *s){release(s);}
static int range_process(char *p,sccs *s,int f,RANGE *r){assert(p&&s&&f&&r);s->rstart=1;s->rstop=2;return 0;}
static ser_t sccs_findrev(sccs *s,char *p){assert(s&&p);return 1;}
static void poly_range(sccs *s,ser_t d,int n){assert(s&&d&&!n);}
static ser_t sccs_kid(sccs *s,ser_t d){assert(s&&d);return 2;}
static void doLog(Opts *o,sccs *s){assert(o->dspec&&s);logged++;}
static int fixture_fclose(FILE *f){(void)f;abort();}
static int waitpid(int pid,int *status,int flags){(void)pid;(void)status;(void)flags;waits++;abort();}
#define fclose fixture_fclose
#define free release
#define strdup copy
#define exit fixture_exit
#include "log-release.h"
#include "log-main.h"
#undef exit
#undef strdup
#undef free
static void run(void){
    char *av[]={scenario==12?"log":"prs",0};
    unsigned before_scan=scanned,before_done=scandone,before_log=logged,before_pager=pagers;
    position=0;exit_status=0;
    int fatal=setjmp(done);
    if(!fatal){int rc=log_main(1,av);assert(rc==(scenario>=1&&scenario<=4||scenario==11||scenario>=14?1:0));assert(scenario<5||scenario>=10);}
    else{assert(scenario>=5&&scenario<=9);assert(exit_status==(scenario==9?2:1));}
    assert(!live&&!waits);
    int ordinary=scenario==0||(scenario>=10&&scenario<=13);
    assert(scanned==before_scan+(unsigned)ordinary&&scandone==before_done+(unsigned)ordinary);
    assert(logged==before_log+(unsigned)(ordinary&&scenario!=10));
    assert(pagers==before_pager+(unsigned)(scenario==12));
}
int main(void){for(int rep=0;rep<32;rep++)for(scenario=0;scenario<16;scenario++)run();puts("PASS: actual log/prs ordinary and parent-baseline exit ownership across 512 fixture invocations");return 0;}
C
"${CC:-cc}" -std=gnu99 -O2 -Wall -Wextra -Werror -Wno-parentheses "$@" "$work/log.c" -o "$work/log"
if ! "$work/log" 2>"$work/log-diagnostics"; then cat "$work/log-diagnostics" >&2; exit 1; fi
# Actual changes command entry, including final normal cleanup. All repository
# operations are inert local fixtures; remote dispatch stubs must never run.
awk '/^private struct \{/ {p=1;n++;sub(/^private/,"static")} p {print} p && /^} opts;/ {p=0;exit} END {if(n!=1)exit 1}' src/changes.c > "$work/changes-opts.h"
awk '/^changes_args_free\(char \*\*nav\)$/ {p=1;n++;print "static void"} p {print} p && /^}/ {p=0} END {if(n!=1)exit 1}' src/changes.c > "$work/changes-free.h"
awk '/^changes_main\(int ac, char \*\*av\)$/ {p=1;n++;print "static int"} p {print} p && /^}/ {p=0} END {if(n!=1)exit 1}' src/changes.c > "$work/changes-main.h"
cat > "$work/changes.c" <<'C'
#define _GNU_SOURCE
#include <assert.h>
#include <setjmp.h>
#include <stdarg.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <strings.h>
#define unless(x) if(!(x))
#define streq(a,b) (!strcmp(a,b))
#define FREE(x) do{if(x){free(x);x=0;}}while(0)
#define EACH(v) for(i=1;v&&(v)[i];i++)
#define MAXPATH 1024
#define RANGE_LATTICE 1
#define RANGE_LONGEST 2
#define RANGE_SET 4
#define HASH_MEMHASH 1
#define SILENT 1
#define INIT_NOCKSUM 2
#define INIT_MUSTEXIST 4
typedef uint32_t u32;
typedef struct {char *rstart,*rstop;} RANGE;
typedef struct {char *pattern;} search;
typedef struct {const char *name;int n;} longopt;
typedef struct {int key;} hash,sccs;
#include "changes-opts.h"
static hash *seen;
static sccs *s_cset;
static unsigned live,dispatched,closed;
static int scenario,position,optind,exit_status;
static char *optarg;
static jmp_buf done;
static void *own(size_t n){void *p=calloc(1,n);assert(p);live++;return p;}
static void release(void *p){if(p){assert(live);live--;free(p);}}
static char *copy(const char *s){char *p=own(strlen(s)+1);strcpy(p,s);return p;}
static char **addLine(char **v,char *a){size_t n=1;if(v){while(v[n])n++;}else v=own(32*sizeof(*v));assert(n<31);v[n]=a;v[n+1]=0;return v;}
static void freeLines(char **v,void (*f)(void *)){if(v){for(size_t n=1;v[n];n++)f(v[n]);release(v);}}
static char *aprintf(const char *fmt,...){char b[128];va_list a;va_start(a,fmt);int n=vsnprintf(b,sizeof b,fmt,a);va_end(a);assert(n>=0&&n<(int)sizeof b);return copy(b);}
static void search_free(search s){release(s.pattern);}
static int fixture_getopt(int n,char **v,const char *s,longopt *l){(void)n;(void)v;(void)s;(void)l;optind=1;optarg="ordinary";int p=position++;
    if(p<5){static const int common[]={'u','U','i','x',380};return common[p];}
    p-=5;
    if(p==0&&scenario==1)return 303;
    if(p==0&&scenario==2)return 'd';
    if(p==1&&scenario==2)return 303;
    if(p==0&&scenario==3)return 310;
    if(p==0&&scenario==5)return 'd';
    if(p==1&&scenario==5)return 'd';
    if(p==0&&scenario==6)return 310;
    if(p==1&&scenario==6)return 'k';
    if(p==2&&scenario==6)return 'v';
    if(p==0&&scenario==7)return 327;
    if(p==0&&scenario==8)return -2;
    if(p==0&&scenario==9)return 310;
    if(p==1&&scenario==9)return '/';
    if(p==0&&scenario==10)return 303;
    if(p==0&&scenario==11)return '/';
    return -1;
}
#define getopt fixture_getopt
static char **bk_saveArg(char **v,char **av,int c){(void)av;return c<0?v:addLine(v,copy("option"));}
static __attribute__((noreturn)) void fixture_exit(int rc){exit_status=rc;longjmp(done,1);}
static __attribute__((noreturn)) void usage(void){fixture_exit(1);}
static __attribute__((noreturn)) void bk_badArg(int c,char **v){assert(c==-2&&v);fixture_exit(2);}
static int range_addArg(RANGE *r,char *p,int n){(void)r;(void)p;(void)n;abort();}
static void dspec_collapse(char **p,char **a,char **b){(void)p;(void)a;(void)b;abort();}
static char *loadfile(const char *p,int n){assert(p&&!n);return scenario==1?0:copy("format");}
static int proj_isEnsemble(int n){assert(!n);return 0;}
static char *proj_root(int n){assert(!n);return scenario==3?0:"ordinary root";}
static int prepSearch(const char *p){assert(p);opts.search.pattern=copy("ordinary pattern");return 0;}
static int proj_isComponent(int n){assert(!n);return 0;}
static int proj_cd2root(void){return 0;}
static void proj_cd2product(void){abort();}
static sccs *sccs_csetInit(int f){assert(f==(SILENT|INIT_NOCKSUM|INIT_MUSTEXIST));return scenario==12?0:own(sizeof(sccs));}
static void sccs_free(sccs *s){assert(s);release(s);closed++;}
static int doit(int dash){assert(dash==(scenario==13));dispatched++;if(scenario==9){assert(opts.incF&&opts.excF&&!opts.incS&&!opts.excS&&opts.search.pattern);}else assert(opts.incS&&opts.excS&&!opts.incF&&!opts.excF);return scenario==11?7:0;}
static int fnext(char *p,FILE *f){(void)p;(void)f;abort();}
static void chomp(char *p){(void)p;abort();}
static char *parent_normalize(char *p){(void)p;abort();}
static char **parent_pushp(void){abort();}
static char **parent_pullp(void){abort();}
static void getMsg(const char *p,int a,int b,FILE *f){(void)p;(void)a;(void)b;(void)f;abort();}
static hash *hash_new(int n){(void)n;abort();}
static void hash_free(hash *h){(void)h;abort();}
static int mkpager(void){abort();}
static int doit_local(char ***n,char **u){(void)n;(void)u;abort();}
static int doit_remote(char **n,char *u){(void)n;(void)u;abort();}
static int proj_product(int n){(void)n;abort();}
static char *proj_relpath(int n,const char *p){(void)n;(void)p;abort();}
static int waitpid(int pid,int *status,int flags){(void)pid;(void)status;(void)flags;abort();}
static int fixture_fclose(FILE *f){(void)f;abort();}
#define fclose fixture_fclose
#define free release
#define strdup copy
#define exit fixture_exit
#include "changes-free.h"
#include "changes-main.h"
#undef exit
#undef strdup
#undef free
static void run(void){
    char *av[]={"changes",0,0,0};if(scenario==4){av[1]="-";av[2]="ordinary operand";}if(scenario==13)av[1]="-";
    unsigned before=dispatched,prev_closed=closed;position=0;exit_status=0;s_cset=0;seen=0;
    int fatal=setjmp(done);
    if(!fatal){int rc=changes_main(1,av);assert(rc==(scenario>=1&&scenario<=4||scenario==12?1:scenario==11?7:0));assert(scenario<5||scenario>=9);}
    else{assert(scenario>=5&&scenario<=8);assert(exit_status==(scenario==8?2:1));}
    assert(!live);assert(dispatched==before+(unsigned)(scenario==0||scenario==9||scenario==10||scenario==11||scenario==13));assert(closed-prev_closed==dispatched-before);
}
int main(void){for(int rep=0;rep<32;rep++)for(scenario=0;scenario<14;scenario++)run();puts("PASS: actual changes ordinary and usage exit ownership across 448 fixture invocations");return 0;}
C
"${CC:-cc}" -std=gnu99 -O2 -Wall -Wextra -Werror -Wno-parentheses "$@" "$work/changes.c" -o "$work/changes"
if ! "$work/changes" 2>"$work/changes-diagnostics"; then cat "$work/changes-diagnostics" >&2; exit 1; fi
# The actual abort entry and package-root lookup: ordinary local
# no-repository and no-RESYNC cases. No filesystem deletion or remote
# communication is performed by this isolated fixture.
awk '/^typedef struct \{/ {p=1} /^abort_main\(int ac, char \*\*av\)/ {print "static int";p=2} p {print} /^} options;/ {p=0;n++} p==2 && /^}/ {n++;p=0} END {if(n!=2)exit 1}' src/abort.c > "$work/abort-main.h"
awk '/^bk_nested2root\(int standalone\)/ {print "static int";p=1;n++} p {print} p&&/^}/ {p=0} END {if(n!=1)exit 1}' src/utils.c > "$work/abort-root.h"
cat > "$work/abort.c" <<'C'
#include <assert.h>
#include <setjmp.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#define unless(x) if(!(x))
#define MAXPATH 256
#define ROOT2RESYNC "RESYNC"
#define CMD_WRLOCK 1
#define CMD_IGNORE_RESYNC 2
#define CMD_NESTED_WRLOCK 4
typedef uint32_t u32;
typedef struct {const char *name;int n;} longopt;
typedef struct {int unused;} remote;
#define REMOTE_BKDURL 1
static int optind,scenario,position,status,locks,roots,patches,prompts;
static unsigned live;
static char *prog="abort";
static jmp_buf done;
static __attribute__((unused)) void *own(size_t n) {void *p=calloc(1,n);assert(p);++live;return p;}
static __attribute__((unused)) void release(void *p){if(p){assert(live);--live;free(p);}}
static __attribute__((noreturn)) void finished(int rc){status=rc;longjmp(done,1);}
#define new(type) (type*)own(sizeof(type))
#define free release
#define exit finished
static int proj_isComponent(void *p){assert(!p);return 0;}
static int proj_cd2product(void){abort();}
static int proj_cd2root(void){++roots;return scenario==1;}
static int proj_isProduct(void *p){assert(!p);return scenario==4;}
#include "abort-root.h"
static int fixture_getopt(int n,char **v,const char *s,longopt *l){
    (void)n;(void)v;(void)s;(void)l;optind=1;
    if(position++==0){if(scenario==2)return 'q';if(scenario==3)return 'S';if(scenario==4)return 'p';}
    return -1;
}
#define getopt fixture_getopt
static void bk_badArg(int c,char **v){(void)c;(void)v;abort();}
static void usage(void){abort();}
static remote *remote_parse(char *p,int f){(void)p;(void)f;abort();}
static int remoteAbort(remote *r){(void)r;abort();}
static void remote_free(remote *r){(void)r;abort();}
static void cmdlog_lock(int flags){assert(flags==(CMD_WRLOCK|CMD_IGNORE_RESYNC|(scenario==4?CMD_NESTED_WRLOCK:0)));++locks;}
static int exists(const char *p){assert(!strcmp(p,"RESYNC/BitKeeper"));return scenario==3||scenario==4;}
static void prompt(const char *p,char *b){assert(!strcmp(p,"Abort update? (y/n)"));++prompts;strcpy(b,scenario==3?"n":"y");}
/* Declaration and definition are generated after the actual options type. */
#define abort_patch fixture_abort_patch
C
# Insert the stub after the real type and before the extracted entry.
awk '/^} options;/ {print;print "static int fixture_abort_patch(options *opts){assert(scenario==4 && opts->nested && opts->leavepatch && !opts->quiet);++patches;return 0;}";next} {print}' \
    "$work/abort-main.h" > "$work/abort-body.h"
cat >> "$work/abort.c" <<'C'
#include "abort-body.h"
#undef exit
#undef free
static void check(int s,int want,int wantlocks,int wantprompts,int wantpatches){
    char *av[]={"abort",NULL};
    scenario=s;position=0;optind=1;status=-1;locks=roots=patches=prompts=0;
    if(!setjmp(done))status=abort_main(1,av);
    assert(status==want && roots==1 && locks==wantlocks && prompts==wantprompts && patches==wantpatches && live==0);
}
int main(void){
    for(unsigned i=0;i<32;++i){
        check(1,1,0,0,0); /* ordinary command outside a package root */
        check(2,0,1,0,0); /* quiet, no RESYNC */
        check(3,1,1,1,0); /* decline standalone operation */
        check(4,0,1,1,1); /* ordinary options reach inert dispatch */
    }
    return 0;
}
C
"${CC:-cc}" -std=gnu99 -O2 -Wall -Wextra -Werror "$@" "$work/abort.c" -o "$work/abort"
"$work/abort" > "$work/abort.log" 2>&1
echo 'PASS: actual abort entry and package-root refusal retain no heap options (128 isolated ordinary calls)'
# Exercise the exact component filter before cset recursion, together
# with the real local key parser and glob matcher. No repository or
# network is accessed by this fixture.
awk '/^\t\t\t\/\* call cset\(\) recursively \*\// {p=1;n++;next} p&&/^[[:space:]]*cret = cset\(/ {p=0} p {print} END {if(n!=1||p)exit 1}' src/changes.c > "$work/component-filter.h"
awk '/^isKey\(char \*key\)/ {print "static int";p=1;n++} p{print} p&&/^}/ {p=0} END {if(n!=1)exit 1}' src/slib.c > "$work/component-iskey.h"
awk '/^key2path\(char \*key,/ {print "static char *";p=1;n++} p {print} p&&/^}/ {p=0} END {if(n!=1)exit 1}' src/key2path.c > "$work/component-key2path.h"
awk '/^glob_equals\(void\)/ {print "static int";p=1;n++} /^match_one\(/ {print "static int";p=1;n++} /^match_globs\(/ {print "static char *";p=1;n++} p {print} p&&/^}/ {p=0} END {if(n!=3)exit 1}' src/libc/utils/glob.c > "$work/component-glob.h"
cat > "$work/component.c" <<'C'
#include <assert.h>
#include <ctype.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#define unless(x) if(!(x))
#define streq(a,b) (!strcmp(a,b))
#define MAXKEY 256
#define INIT_MUSTEXIST 1
#define INIT_NOCKSUM 2
#define C(c) (ignorecase ? tolower(c) : (c))
#define EACH(globs) for(i=1; globs[i]; ++i)
typedef unsigned char u8;
typedef int MDBM,sccs;
static unsigned allocs, releases, live, recursed;
static struct {char **excF;} opts;
static int strcnt(const char *s,int c){int n=0;for(;*s;s++)if(*s==c)n++;return n;}
#include "component-iskey.h"
static char *fixture_strdup(const char *s){char *p=strdup(s);assert(p);++allocs;++live;return p;}
static void fixture_free(void *p){if(p){assert(live);--live;++releases;free(p);}}
static MDBM *md5key2key(void){abort();}
static char *mdbm_fetch_str(MDBM *db,char *key){assert(!db&&key);return NULL;}
static char *name2sccs(char *path){(void)path;abort();}
static sccs *sccs_init(char *s,int flags){(void)s;(void)flags;abort();}
static int sccs_ino(sccs *s){(void)s;abort();}
static void sccs_sdelta(sccs *s,int ino,char *key){(void)s;(void)ino;(void)key;abort();}
static void sccs_free(sccs *s){(void)s;abort();}
#define strdup fixture_strdup
#define free fixture_free
#include "component-key2path.h"
#include "component-glob.h"
static void run(char **exclude,int wantrec,int wantalloc){
    char keys[][MAXKEY]={
        "u@h|component/ChangeSet|20261231000000|12345",
        "u@h|docs/ChangeSet|20261231000001|12346"
    };
    char *dkey; unsigned before=allocs;
    opts.excF=exclude;
    recursed=0;
    for(unsigned n=0;n<sizeof(keys)/sizeof(*keys);n++){
        dkey=keys[n];
#include "component-filter.h"
        ++recursed;
    }
    assert(recursed==(unsigned)wantrec&&allocs-before==(unsigned)wantalloc&&live==0&&allocs==releases);
    /* The parser temporarily edits the key delimiter; both keys must be restored. */
    assert(!strcmp(keys[0],"u@h|component/ChangeSet|20261231000000|12345"));
    assert(!strcmp(keys[1],"u@h|docs/ChangeSet|20261231000001|12346"));
}
int main(void){
    char *match[]={NULL,"component/*",NULL},*miss[]={NULL,"other/*",NULL};
    char *both[]={NULL,"*/ChangeSet",NULL};
    for(unsigned n=0;n<64;n++){
        run(NULL,2,0);
        run(match,1,2);
        run(miss,2,2);
        run(both,0,2);
    }
    return 0;
}
C
"${CC:-cc}" -std=gnu99 -O2 -Wall -Wextra -Werror -Wno-parentheses -Wno-error=implicit-fallthrough "$@" "$work/component.c" -o "$work/component"
"$work/component"
echo 'PASS: actual changes component exclusion releases key paths (256 ordinary fixture invocations)'

# Actual option ownership before either command begins repository work.
awk '/^rset_main\(int ac, char \*\*av\)/{f=1} f&&/opts = new\(Opts\);/{p=1;n++} p&&/opts->nested = bk_nested2root/{p=0;exit} p{print} END{if(n!=1)exit 1}' src/rset.c > "$work/rset-parse.h"
awk '/^bad_usage:/{p=1;n++} p{print} p&&/^}/{exit} END{if(n!=1)exit 1}' src/rset.c > "$work/rset-bad.h"
awk '/^partition_main\(int ac, char \*\*av\)/{f=1} f&&/opts = new\(Opts\);/{p=1;n++} p&&/if \(opts->referenceurl &&/{p=0;exit} p{print} END{if(n!=1)exit 1}' src/partition.c > "$work/partition-parse.h"
cat > "$work/early.c" <<'C'
#define _GNU_SOURCE
#include <assert.h>
#include <setjmp.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#define unless(x) if(!(x))
#define SILENT 1
static unsigned live,position;
static int scenario,phase,optind,exit_status;
static char rev[]="1.1", *optarg,*prog="partition";
static jmp_buf done;
typedef struct {char *rstart,*rstop;} RANGE;
typedef struct {
    int BAM,show_all,show_path,hide_cset,hide_comp,show_diffs,standalone;
    int hide_bk,chksum,elide,compat,prefix,show_gone,stats,no_print,subdirs;
    RANGE rargs;char **aliases,**nav,*limit_dir;
    char *quiet,*keepdelopt,*pver,*referenceurl,*compsfile,*prunefile,*from,*to;
    int parallel,flags;
} Opts;
static void *own(size_t n){void *p=calloc(1,n);assert(p);live++;return p;}
#define new(type) (type*)own(sizeof(type))
static void release(void *p){if(p){assert(live);live--;free(p);}}
static char *copy(const char *s){char *p=own(strlen(s)+1);strcpy(p,s);return p;}
static char **addLine(char **v,char *a){size_t n=1;if(v){while(v[n])n++;}else v=own(16*sizeof(*v));assert(n<15);v[n]=a;v[n+1]=0;return v;}
static void freeLines(char **v,void (*f)(void *)){if(v){for(size_t n=1;v[n];n++)f(v[n]);release(v);}}
static char **bk_saveArg(char **v,char **av,int c){(void)av;(void)c;return addLine(v,copy("saved ordinary argument"));}
static int range_addArg(RANGE *r,char *arg,int date){assert(!date);if(r->rstop)return -1;if(r->rstart)r->rstop=arg;else r->rstart=arg;return 0;}
static int fixture_getopt(int n,char **v,const char *s,void *l){(void)n;(void)v;(void)s;(void)l;optind=1;optarg=rev;unsigned i=position++;
 if(phase==0){if(scenario==1&&i==0)return 'h';if(scenario==2&&i==0)return 's';if(scenario==3&&i==0)return 'l';if(scenario==3&&i==1)return 'R';if(scenario==4&&i==0)return 'h';if(scenario==4&&i==1)return -2;if(scenario==5&&i==0)return 'S';if(scenario==5&&i==1)return 's';if(scenario==5&&i==2)return 'l';}
 else if(scenario==1&&i==0)return -2;
 return -1;
}
#define getopt fixture_getopt
#define strdup copy
#define free release
static __attribute__((noreturn)) void usage(void){exit_status=3;longjmp(done,1);}
static __attribute__((noreturn)) void bk_badArg(int c,char **v){assert(c==-2&&v);exit_status=3;longjmp(done,1);}
static int rset_fixture(int ac,char **av){int c,bad_option=0;char *p;Opts *opts;void *lopts=0;
#include "rset-parse.h"
 abort();
#include "rset-bad.h"
static int partition_fixture(int ac,char **av){int c,flags;Opts *opts;void *lopts=0;
#include "partition-parse.h"
 (void)flags;abort();}
#undef strdup
#undef free
static void check(int which,int s){char *args[]={"ordinary",NULL,NULL,NULL};scenario=s;phase=which;position=0;exit_status=0;
 if(!setjmp(done)){if(which)partition_fixture(1,args);else rset_fixture(1,args);abort();}
 assert(exit_status==3&&live==0);}
int main(void){for(unsigned i=0;i<64;i++){for(int s=0;s<6;s++)check(0,s);for(int s=0;s<2;s++)check(1,s);}return 0;}
C
case ${QUERY_OPTIONS_SANITIZE:-0} in
 0) set --;; 1) set -- -fsanitize=undefined -fno-sanitize-recover=all;; 2) set -- -fsanitize=address,undefined -fno-sanitize-recover=all;; *) exit 2;;
esac
"${CC:-cc}" -std=gnu99 -O2 -Wall -Wextra -Werror "$@" "$work/early.c" -o "$work/early"
"$work/early" 2>"$work/early.log" || { tail -20 "$work/early.log" >&2; exit 1; }
echo 'PASS: actual rset and partition pre-repository usage ownership (512 invocations)'
# Actual generated local-parent revision and parent-list selection prefix.
# Parent lookup is an inert local revision result; no repository connection
# or process launch is performed by this counted owner fixture.
awk '/^range_addArg\(RANGE / {print "int";p=1;n++} /^range_urlArg\(RANGE / {print "int";p=1;n++} p {print} p&&/^}/ {p=0} END{if(n!=2)exit 1}' src/librange.c > "$work/range-owner.h"
awk '/^repogca\(char \*\*urls/ {f=1} f&&/nav = addLine\(0, strdup\("bk"\)\)/ {p=1;n++} p {print} p&&/nav = addLine\(nav, 0\)/ {exit} END{if(n!=1)exit 1}' src/repogca.c > "$work/parent-prefix.h"
cat > "$work/baseline.c" <<'C'
#define _GNU_SOURCE
#include <assert.h>
#include <stdarg.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#define unless(x) if(!(x))
#define EACH(v) for(i=1;i<=nLines(v);i++)
#define verbose(x) ((void)0)
#define RGCA_ONLYONE 1
#define RGCA_STANDALONE 2
typedef uint32_t u32;
typedef struct {char *rstart,*rstop;unsigned isdate,isrev;} RANGE;
static unsigned live, streams;
static int remoteFail, wantStandalone, parentCount, pullCount;
static void *own(size_t n){void *p=calloc(1,n);assert(p);live++;return p;}
static void release(void *p){if(p){assert(live);live--;free(p);}}
static char *copy(const char *s){size_t n=strlen(s)+1;char *p=own(n);memcpy(p,s,n);return p;}
static char *aprintf(const char *fmt,...){char *p;va_list ap;va_start(ap,fmt);int n=vasprintf(&p,fmt,ap);va_end(ap);assert(n>=0);live++;return p;}
static int nLines(char **v){return v?(int)(uintptr_t)v[0]:0;}
static char **addLine(char **v,char *s){int n=nLines(v);if(!v)live++;v=realloc(v,(n+2)*sizeof(*v));assert(v);v[0]=(void*)(uintptr_t)(n+1);v[n+1]=s;return v;}
static void freeLines(char **v,void(*fn)(void*)){if(v){if(fn)for(int i=1;i<=nLines(v);i++)fn(v[i]);release(v);}}
static FILE *fmem(void){FILE *f=tmpfile();assert(f);streams++;return f;}
static char *fgetline(FILE *f){static char line[64];assert(fgets(line,sizeof(line),f));line[strcspn(line,"\n")]=0;return line;}
static int close_fixture(FILE *f){assert(f&&streams);streams--;return fclose(f);}
static int repogca(char **urls,char *spec,u32 flags,FILE *f){assert(f&&streams==1&&!strcmp(spec,":REV:\\n")&&flags==(u32)(RGCA_ONLYONE|(wantStandalone?RGCA_STANDALONE:0)));if(urls)assert(nLines(urls)==1&&!strcmp(urls[1],"/private/local-parent"));if(remoteFail)return 2;fputs("1.2\n",f);return 0;}
static int remote_valid(char *url){return !strcmp(url,"/private/local-parent");}
static char **parent_pushp(void){char **v=NULL;for(int i=0;i<parentCount;i++)v=addLine(v,copy("/private/local-parent"));return v;}
static char **parent_pullp(void){char **v=NULL;for(int i=0;i<pullCount;i++)v=addLine(v,copy("/private/local-parent"));return v;}
#define free release
#define strdup copy
#define fclose close_fixture
#include "range-owner.h"
static int parent_prefix(char **urls,u32 flags,int expected){char **nav;int i,rc=1;
#include "parent-prefix.h"
 assert(nLines(nav)==expected&&!nav[nLines(nav)]);rc=0;
out:freeLines(nav,free);return rc;}
#undef fclose
#undef free
#undef strdup
static void check_range(int fail,int standalone,int conflict,int explicitUrl){
 RANGE r={0};char *baseline=NULL;char date[]="20261231";char *url=explicitUrl?"/private/local-parent":NULL;
 remoteFail=fail;wantStandalone=standalone;
 if(conflict)assert(range_addArg(&r,date,1)==0);
 int rc=range_urlArg(&r,url,standalone,&baseline);
 if(fail){assert(rc==-1&&!baseline&&!live);}
 else {assert(baseline&&!strcmp(baseline,standalone?"@@1.2":"@1.2")&&live==1);
  if(conflict){assert(rc==-1&&r.rstart==date);}
  else {assert(rc==0&&r.rstart==baseline);assert(range_addArg(&r,"+",0)==0&&!strcmp(r.rstop,"+"));}
  release(baseline);}
 assert(!live&&!streams);
}
int main(void){for(int i=0;i<64;i++){
 for(int fail=0;fail<2;fail++)for(int standalone=0;standalone<2;standalone++)for(int conflict=0;conflict<2;conflict++)for(int url=0;url<2;url++)check_range(fail,standalone,conflict,url);
 for(parentCount=0;parentCount<3;parentCount++){assert(parent_prefix(NULL,RGCA_ONLYONE,parentCount>1?0:5)==(parentCount>1));assert(!live);}
 for(pullCount=0;pullCount<3;pullCount++){assert(parent_prefix(NULL,0,5+pullCount)==0&&!live);}
 char **explicit=addLine(NULL,"/private/local-parent");assert(parent_prefix(explicit,RGCA_STANDALONE,7)==0&&live==1);freeLines(explicit,NULL);assert(!live);
 }return 0;}
C
"${CC:-cc}" -std=gnu99 -O2 -Wall -Wextra -Werror "$@" "$work/baseline.c" -o "$work/baseline"
"$work/baseline"
echo 'PASS: actual range baseline ownership and parent list selection/count cleanup (1472 ordinary cases)'
