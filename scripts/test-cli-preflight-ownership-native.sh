#!/bin/sh
# Actual CLI preflight bodies; only inert local help/component/history fixtures.
set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
trap 'exit 1' HUP INT TERM
for pair in gethelp:helptopics_main gethelp:helpsearch_main comps:comps_main comps:comps_citool merge:merge_main; do
    file=${pair%:*} name=${pair#*:}
    awk -v name="$name" '$0 ~ "^" name "\\(" {print "int";p=1;n++} p {print} p&&/^}/ {exit} END{if(n!=1)exit 1}' "src/$file.c" > "$work/$name.h"
done
cat > "$work/fixture.c" <<'C'
#define _GNU_SOURCE
#include <assert.h>
#include <ctype.h>
#include <errno.h>
#include <setjmp.h>
#include <stdarg.h>
#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>
#include <string.h>
#include <sys/wait.h>
#include <unistd.h>
#define unless(x) if(!(x))
#define streq(a,b) (!strcmp(a,b))
#define strneq(a,b,n) (!strncmp(a,b,n))
#define MAXLINE 256
#define MAXPATH 256
#define HELPURL "help://"
#define HSZ 7
static unsigned live, streams, reads, acquisitions;
static void *own(size_t n){void *p=calloc(1,n);assert(p);live++;acquisitions++;return p;}
static char *copy(const char *s){size_t n=strlen(s)+1;char *p=own(n);memcpy(p,s,n);return p;}
static void release(void *p){if(p){assert(live);live--;free(p);}}
static jmp_buf command_exit;
static void mock_exit(int rc) __attribute__((noreturn));
static void mock_exit(int rc){longjmp(command_exit,rc+1);}
#define usage() mock_exit(3)
#define bk_badArg(c,av) mock_exit(3)
typedef struct {const char *name;int value;} longopt;
static int getopt_fixture(int argc,char **argv,const char *opts,void *unused){(void)unused;char options[32];assert(strlen(opts)<sizeof(options));strcpy(options,opts);for(char *p=options;*p;p++)if(*p==';')*p=':';return getopt(argc,argv,options);}
#define getopt getopt_fixture
#define exit mock_exit
#define MDBM_INSERT 1
static char output[1024];
static int print_fixture(const char *fmt,...){size_t n=strlen(output);va_list ap;va_start(ap,fmt);int rc=vsnprintf(output+n,sizeof(output)-n,fmt,ap);va_end(ap);assert(rc>=0&&(size_t)rc<sizeof(output)-n);return rc;}
static int puts_fixture(const char *s){return print_fixture("%s\n",s);}
static int fputs_fixture(const char *s,FILE *f){assert(f==stdout);return print_fixture("%s",s);}
/* In-memory model of help indexing; only the lifecycle and output are tested. */
typedef struct {char key[80],val[80];} entry;
typedef struct {entry entries[8];unsigned count,index;} MDBM;
typedef struct {struct {char *dptr;size_t dsize;} key,val;} kvpair;
static MDBM *mdbm_mem(void){return own(sizeof(MDBM));}
static void mdbm_close(MDBM *d){assert(d);release(d);}
static char *mdbm_fetch_str(MDBM *d,char *key){for(unsigned i=0;i<d->count;i++)if(streq(d->entries[i].key,key))return d->entries[i].val;return NULL;}
static int mdbm_store_str(MDBM *d,char *key,char *val,int flags){assert(strlen(key)<80&&strlen(val)<80);char *old=mdbm_fetch_str(d,key);if(old){if(flags==MDBM_INSERT)return 1;strcpy(old,val);return 0;}assert(d->count<8);strcpy(d->entries[d->count].key,key);strcpy(d->entries[d->count++].val,val);return 0;}
static kvpair mdbm_at(MDBM *d){if(d->index>=d->count)return (kvpair){0};entry *e=&d->entries[d->index];return (kvpair){{e->key,strlen(e->key)+1},{e->val,strlen(e->val)+1}};}
static kvpair mdbm_first(MDBM *d){d->index=0;return mdbm_at(d);}
static kvpair mdbm_next(MDBM *d){d->index++;return mdbm_at(d);}
static char *bk_data="fixture";
static int missing_help;
static void chop(char *s){s[strcspn(s,"\r\n")]=0;}
static FILE *open_help(const char *path,const char *mode){assert(streq(path,"fixture/bkhelp.txt")&&streq(mode,"rt"));if(missing_help){errno=ENOENT;return NULL;}FILE *f=tmpfile();assert(f);streams++;fputs("help://topic\nhelp://alias\n ordinary needle \nNeedle ordinary documentation.\n$\nhelp://second\n other line \n$\n",f);rewind(f);return f;}
static int close_fixture(FILE *f){assert(f&&streams);streams--;return fclose(f);}
#define fopen open_help
#define fclose close_fixture
#define printf print_fixture
#define fputs fputs_fixture
#pragma GCC diagnostic push
#pragma GCC diagnostic ignored "-Wparentheses"
#include "helptopics_main.h"
#include "helpsearch_main.h"
#pragma GCC diagnostic pop
#undef fputs
#undef printf
#undef fclose
#undef fopen
/* Actual one-based lines array modeled with length slot and explicit NULL items. */
#define nLines(v) ((v)?(int)(uintptr_t)(v)[0]:0)
#define EACH(v) for(i=1;i<=nLines(v);i++)
static char **addLine(char **v,void *p){int n=nLines(v);if(!v){live++;acquisitions++;}v=realloc(v,(n+2)*sizeof(*v));assert(v);v[0]=(void*)(uintptr_t)(n+1);v[n+1]=p;return v;}
static void freeLines(char **v,void(*fn)(void*)){if(v){if(fn)for(int i=1;i<=nLines(v);i++)fn(v[i]);release(v);}}
static char **catLines(char **v,char **a){for(int i=1;i<=nLines(a);i++)v=addLine(v,a[i]);if(a)a[0]=0;return v;}
static char **unshiftLine(char **v,char *p){int n=nLines(v);v=addLine(v,NULL);memmove(v+2,v+1,n*sizeof(*v));v[1]=p;return v;}
static int getoptReset(void){optind=1;return 0;}
static int alias_main(int ac,char **av){assert(ac>=5&&streq(av[0],"alias")&&streq(av[1],"-e")&&streq(av[2],"ALL")&&streq(av[3],"^PRODUCT")&&!av[4]);return 7;}
#define HASH_MEMHASH 1
#define DS_PENDING 2
#define DS_EDITED 4
typedef struct {unsigned entries;} hash;
static hash *hash_new(int id){assert(id==HASH_MEMHASH);return own(sizeof(hash));}
static void hash_free(hash *h){release(h);}
static void hash_insertStr(hash *h,char *s,int val){assert(streq(s,"dirty")&&!val);h->entries++;}
static int hash_fetchStr(hash *h,char *s){assert(h->entries==1);return streq(s,"dirty");}
static char **proj_scanComps(int p,int state){assert(!p&&state==(DS_PENDING|DS_EDITED));return addLine(NULL,"dirty");}
static int list_style, child_fail;
static FILE *popenvp(char **av,const char *mode){assert(streq(av[0],"bk")&&streq(av[1],"alias")&&streq(av[2],"-e")&&streq(av[3],"ALL")&&!av[4]&&streq(mode,"r"));if(list_style<0)return NULL;FILE *f=tmpfile();assert(f);streams++;if(list_style)fputs("./current\n",f);fputs("dirty\nextra\n",f);rewind(f);return f;}
static int pclose_fixture(FILE *f){close_fixture(f);return child_fail?7<<8:0;}
static int proj_isComponent(int p){assert(!p);return 1;}
static char *proj_comppath(int p){assert(!p);return "current";}
static int proj_cd2product(void){return 0;}
static char *fgetline(FILE *f){static char buf[64];if(!fgets(buf,sizeof(buf),f))return NULL;chop(buf);return buf;}
#define free release
#define strdup copy
#define puts puts_fixture
#define pclose pclose_fixture
#pragma GCC diagnostic push
#pragma GCC diagnostic ignored "-Wparentheses"
#include "comps_citool.h"
#include "comps_main.h"
#pragma GCC diagnostic pop
#undef pclose
#undef puts
#undef strdup
#undef free
/* Read-only preparation of the normal history-based merge. No real merging or unlinking. */
typedef unsigned ser_t;
typedef uint32_t u32;
typedef struct {u32 setmerge:1;u32 hashmerge:1;} Opts;
typedef struct {int initialized;} sccs;
static int history_state, mode, unlink_count, explicit_output;
static char *name2sccs(char *name){assert(streq(name,"file"));return copy("SCCS/s.file");}
static sccs *sccs_init(char *sname,int flags){assert(streq(sname,"SCCS/s.file")&&!flags);if(history_state<0)return NULL;sccs *s=own(sizeof(*s));s->initialized=1;return s;}
static void sccs_free(sccs *s){assert(s&&s->initialized);release(s);}
static int sccs_findtips(sccs *s,ser_t *l,ser_t *r){assert(s->initialized);*l=1;*r=2;return history_state>0;}
static ser_t sccs_gca(sccs *s,ser_t l,ser_t r,char **inc,char **exc){assert(s->initialized&&l==1&&r==2);*inc=copy("inc");*exc=copy("exc");return history_state>1?3:0;}
static char *rev(sccs *s,ser_t n){assert(s->initialized&&n>=1&&n<=3);return n==1?"left":n==2?"right":"base";}
#define REV(s,n) rev(s,n)
static char *getgfile(sccs *s,char *r){assert(s->initialized);reads++;return copy(r);}
static int do_merge(char *files[3]){assert(streq(files[0],"left")&&streq(files[1],"base")&&streq(files[2],"right"));mode=1;if(explicit_output)assert(fputs("merged fixture\n",stdout)>=0);return 4;}
static int do_hashmerge(Opts *o,char *files[3]){assert(o->hashmerge);int rc=do_merge(files);mode=2;return rc;}
static int do_setmerge(char *files[3]){int rc=do_merge(files);mode=3;return rc;}
static int unlink_fixture(const char *name){assert(streq(name,"left")||streq(name,"base")||streq(name,"right"));unlink_count++;return 0;}
#define free release
#define unlink unlink_fixture
#pragma GCC diagnostic push
#pragma GCC diagnostic ignored "-Wparentheses"
#include "merge_main.h"
#pragma GCC diagnostic pop
#undef unlink
#undef free
#undef getopt
#undef exit
static void reset(void){assert(!live&&!streams);output[0]=0;acquisitions=reads=0;mode=unlink_count=0;optind=1;}
static int invoke(int (*fn)(int,char **),int ac,char **av){int jumped=setjmp(command_exit);return jumped?jumped-1:fn(ac,av);}
int main(int argc,char **argv){
 /* Real freopen on a separate local output path. Stub downstream merge methods
  * retain their exact return code and emit only this inert fixture's marker. */
 if(argc==4){
  int fail=streq(argv[1],"missing"), expected_mode=1;
  char *args[]={"merge",NULL,"left","base","right",argv[3],NULL};
  int ac=6;
  if(streq(argv[2],"hash")){args[1]="-h";expected_mode=2;}
  else if(streq(argv[2],"set")){args[1]="-s";expected_mode=3;}
  else {assert(streq(argv[2],"plain"));for(int i=1;i<6;i++)args[i]=args[i+1];ac--;}
  reset();explicit_output=1;
  int rc=invoke(merge_main,ac,args);
  assert(rc==(fail?2:4)&&mode==(fail?0:expected_mode));
  assert(!live&&!streams&&!reads&&!unlink_count);
  return 0;
 }
 assert(argc==1);
 char *topics[]={"helptopics",NULL};char word[]="needle";char *search[]={"helpsearch","-a",word,NULL};
 char *whole[]={"helpsearch",word,NULL};char *longhelp[]={"helpsearch","-l",word,NULL};
 char *missingword[]={"helpsearch",NULL};char *comps[]={"comps",NULL};char *extraneous[]={"comps","component",NULL};char *unknownopt[]={"comps","-s","ordinary","-z",NULL};char *citool[]={"comps","-c",NULL};
 char *merge[]={"merge","file",NULL};char *mergehash[]={"merge","-h","file",NULL};char *mergeset[]={"merge","-s","file",NULL};
 for(unsigned i=0;i<64;i++){
  missing_help=0;reset();assert(invoke(helptopics_main,1,topics)==0&&streq(output,"Summaries\n topic\n second\nAliases\nalias\ttopic\n"));
  reset();assert(invoke(helpsearch_main,3,search)==0&&streq(output,"topic\n"));
  reset();assert(invoke(helpsearch_main,2,whole)==0&&streq(output,"topic\n"));
  reset();assert(invoke(helpsearch_main,3,longhelp)==0&&streq(output,"topic\t ordinary needle \ntopic\tNeedle ordinary documentation.\n"));
  missing_help=1;reset();assert(invoke(helptopics_main,1,topics)==1&&!acquisitions);
  reset();assert(invoke(helpsearch_main,3,search)==1&&!acquisitions);
  reset();assert(invoke(helpsearch_main,1,missingword)==3&&!acquisitions);
  reset();assert(invoke(comps_main,1,comps)==7);
  reset();assert(invoke(comps_main,2,extraneous)==3);
  reset();assert(invoke(comps_main,4,unknownopt)==3);
  for(list_style=-1;list_style<=1;list_style++)for(child_fail=0;child_fail<=1;child_fail++){
   reset();assert(invoke(comps_main,2,citool)==(list_style<0||child_fail));assert(streq(output,list_style<0?"":"current\ndirty\nextra\n"));
  }
  for(history_state=-1;history_state<=1;history_state++){
   reset();assert(invoke(merge_main,2,merge)==3&&!reads&&!unlink_count);
  }
  history_state=2;reset();assert(invoke(merge_main,2,merge)==4&&mode==1&&reads==3&&unlink_count==3);
  reset();assert(invoke(merge_main,3,mergehash)==4&&mode==2&&reads==3&&unlink_count==3);
  reset();assert(invoke(merge_main,3,mergeset)==4&&mode==3&&reads==3&&unlink_count==3);
 }
 reset();return 0;
}
C
case ${CLI_PREFLIGHT_SANITIZE:-0} in
 0) set --;; 1) set -- -fsanitize=undefined -fno-sanitize-recover=all;;
 2) set -- -fsanitize=address,undefined -fno-sanitize-recover=all;; *) exit 2;;
esac
"${CC:-cc}" -std=gnu99 -O2 -Wall -Wextra -Werror "$@" "$work/fixture.c" -o "$work/fixture"
"$work/fixture" >/dev/null 2>"$work/diag" || { tail -20 "$work/diag" >&2; exit 1; }
printf 'merged fixture\n' > "$work/expected"
for mode in plain hash set; do
    "$work/fixture" output "$mode" "$work/out-$mode" 2>"$work/diag" || { tail -20 "$work/diag" >&2; exit 1; }
    cmp "$work/expected" "$work/out-$mode"
    "$work/fixture" missing "$mode" "$work/no-directory/out-$mode" 2>"$work/diag" || { tail -20 "$work/diag" >&2; exit 1; }
    grep -F "merge: can't open output $work/no-directory/out-$mode:" "$work/diag" >/dev/null
    test ! -e "$work/no-directory"
done
echo 'PASS: actual help, component listings, and merge preflight resource ownership and explicit output destinations'
