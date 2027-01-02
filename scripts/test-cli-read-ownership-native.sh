#!/bin/sh
# Test actual ordinary read-only CLI entry bodies against inert resource owners.
set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
trap 'exit 1' HUP INT TERM
awk '/^getdir_main\(int ac, char \*\*av\)/ {print "int";p=1;n++} p {print} p&&/^}/ {exit} END{if(n!=1)exit 1}' src/stat.c > "$work/getdir.h"
awk '/^key2path_main\(int ac, char \*\*av\)/ {print "int";p=1;n++} p {print} p&&/^}/ {exit} END{if(n!=1)exit 1}' src/key2path.c > "$work/key2path.h"
awk '/^typedef struct {/ {p=1} /^private void[[:space:]]+parsePrint/ {exit} p {print}' src/cmdlog.c > "$work/logtypes.h"
awk '/^cmdlog_main\(int ac, char \*\*av\)/ {print "int";p=1;n++} p {print} p&&/^}/ {exit} END{if(n!=1)exit 1}' src/cmdlog.c > "$work/cmdlog.h"
awk '/^logmux_free\(void \*lmp\)/ {print "static void";p=1;n++} p {print} p&&/^}/ {exit} END{if(n!=1)exit 1}' src/cmdlog.c > "$work/logfree.h"
cat > "$work/fixture.c" <<'C'
#define _GNU_SOURCE
#include <assert.h>
#include <errno.h>
#include <stdarg.h>
#include <stdint.h>
#include <setjmp.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/time.h>
#include <unistd.h>
#define unless(x) if(!(x))
#define MAXKEY 128
#define MAXPATH 256
static unsigned live, streams, dbs, consumed, lookups, prints;
static void *own(size_t n) {void *p=calloc(1,n); assert(p); ++live; return p;}
static char *copy(const char *s) {size_t n=strlen(s)+1;char *p=own(n);memcpy(p,s,n);return p;}
static void release(void *p){if(p){assert(live);--live;free(p);}}
/* Model the actual one-based lines array and keep the empty list owned. */
#define EACH(s) for(i=1;(s)&&(s)[i];i++)
#define EACH_STRUCT(s,c,i) for(i=1;(s)&&((c)=(void *)(s)[i]);i++)
static char **addLine(char **v,void *s){size_t n=1;if(v){while(v[n])n++;}else ++live;v=realloc(v,(n+2)*sizeof(*v));assert(v);v[n]=s;v[n+1]=NULL;return v;}
static void freeLines(char **v,void(*fn)(void*)){if(v){for(size_t i=1;v[i];i++)fn(v[i]);release(v);}}
static void removeLineN(char **v,int i,void(*fn)(void*)){assert(v[i]);fn(v[i]);do{v[i]=v[i+1];i++;}while(v[i-1]);}
static char *prog="test command";
static int directory_mode;
static char **getdir(char *path){assert(!strcmp(path,"fixture"));if(directory_mode<0){errno=ENOENT;return NULL;}if(!directory_mode)return own(2*sizeof(char*));char **v=NULL;char *a=own(8),*b=own(8);memcpy(a,"file\0f",7);memcpy(b,"dir\0d",6);v=addLine(v,a);return addLine(v,b);}
static int print_fixture(const char *fmt,...){
 va_list ap;char output[64];va_start(ap,fmt);int n=vsnprintf(output,sizeof(output),fmt,ap);va_end(ap);assert(n>0&&n<(int)sizeof(output));
 if(!strcmp(fmt,"%s|%s\n"))assert(!strcmp(output,prints?"dir|d\n":"file|f\n"));
 else {assert(!strcmp(fmt,"%s\n"));assert(!strcmp(output,"fixture/path\n"));}
 prints++;return n;
}
static int getopt_fixture(int argc,char **argv,const char *opts,void *ignored){(void)ignored;return getopt(argc,argv,opts);}
#define getopt getopt_fixture
#define bk_badArg(c,av) abort()
#define usage() abort()
#define free release
#define printf print_fixture
#include "getdir.h"
#undef printf
#undef free
#undef getopt
/* An ordinary lookup stream with optional lookup miss after a prior hit. */
typedef struct {int id;} MDBM;
#define IDCACHE 1
#define GONE 2
#define DB_IDCACHE 3
#define DB_GONE 4
static int proj_cd2root(void){return 0;}
static MDBM *newdb(int id){MDBM *d=own(sizeof(*d));d->id=id;dbs++;return d;}
static MDBM *loadDB(int name,int zero,int flags){assert(!zero);assert((name==IDCACHE&&flags==DB_IDCACHE)||(name==GONE&&flags==DB_GONE));return newdb(name);}
static void mdbm_close(MDBM *d){assert(d && dbs);d->id=0;dbs--;release(d);}
static int lookup_count, lookup_miss, lookup_md5;
static char *fnext(char *key,FILE *f){assert(f==stdin);if(consumed==(unsigned)lookup_count)return NULL;strcpy(key,"fixture key\n");consumed++;return key;}
static void chomp(char *s){s[strlen(s)-1]=0;}
static char *key2path(char *key,MDBM *id,MDBM *gone,MDBM **m2k){assert(!strcmp(key,"fixture key")&&id->id==IDCACHE&&gone->id==GONE);lookups++;if(lookup_md5&&!*m2k)*m2k=newdb(5);return lookups==(unsigned)lookup_miss?NULL:copy("fixture/path");}
#define free release
#define printf print_fixture
/* Existing entry signatures leave argv unused. */
#pragma GCC diagnostic push
#pragma GCC diagnostic ignored "-Wunused-parameter"
#pragma GCC diagnostic ignored "-Wparentheses"
#include "key2path.h"
#pragma GCC diagnostic pop
#undef printf
#undef free
/* The real command body and logmux_free with inert nested/log/search owners. */
typedef uint32_t u32;
typedef struct {char *pattern;void *compiled;} search;
typedef struct {int present;char *path;} comp;
typedef struct {comp **comps;} nested;
typedef struct {const char *name;int value;} longopt;
#define NESTED_PENDING 1
#define C_PRESENT(cp) ((cp)->present)
#include "logtypes.h"
static int nested_mode, missing_log, empty_log, second_fail, no_root, plain_log;
static jmp_buf root_exit;
static int range_cutoff(char *s){(void)s;return 0;}
static int bk_nested2root(int stand){assert(!stand);if(no_root)longjmp(root_exit,1);return nested_mode;}
static char *proj_root(int zero){assert(!zero);return "/fixture";}
static void concat_path(char *out,const char *a,const char *b){char tmp[MAXPATH];int n=snprintf(tmp,sizeof(tmp),"%s%s",a,b);assert(n>0&&n<(int)sizeof(tmp));strcpy(out,tmp);}
static char *aprintf(const char *fmt,...){char *p;va_list ap;va_start(ap,fmt);assert(vasprintf(&p,fmt,ap)>0);va_end(ap);live++;return p;}
static search search_parse(char *p){assert(!strcmp(p,"^commit/"));return (search){copy("commit"),own(1)};}
static void __attribute__((unused)) search_free(search s){release(s.compiled);release(s.pattern);}
static comp one={1,"first"},two={1,"second"};
static comp *components[]={NULL,&one,&two,NULL};
static nested *nested_init(int a,int b,int c,int flags){assert(!a&&!b&&!c&&flags==NESTED_PENDING);nested *n=own(sizeof(*n));n->comps=components;return n;}
static void nested_free(nested *n){release(n);}
static int exists(char *path){return !missing_log||strncmp(path,"second/",7);}
static FILE *open_fixture(const char *path,const char *mode){assert(!strcmp(mode,"r"));if((!nested_mode&&missing_log)||(second_fail&&!strncmp(path,"second/",7))){errno=ENOENT;return NULL;}FILE *f=tmpfile();assert(f);streams++;if(!empty_log){fputs(!strncmp(path,"second/",7)?"2\n":"1\n",f);rewind(f);}return f;}
static FILE *files[2];
static int close_fixture(FILE *f){assert(f&&streams);streams--;for(int i=0;i<2;i++)if(files[i]==f)files[i]=NULL;return fclose(f);}
static char *fgetline(FILE *f){static char buffers[2][8];for(int i=0;i<2;i++){if(files[i]==f||!files[i]){files[i]=f;if(fgets(buffers[i],sizeof(buffers[i]),f)){buffers[i][strcspn(buffers[i],"\r\n")]=0;return buffers[i];}files[i]=NULL;return NULL;}}abort();}
static void parsePrint(Opts *opts,char *prefix,char *s){assert(plain_log?(!opts->pattern&&!opts->search.pattern):(opts->pattern&&opts->search.pattern));if(prefix&&!strcmp(prefix,"second"))assert(!strcmp(s,"2"));else assert(!strcmp(s,"1"));prints++;}
static void parseTimestamp(logmux *lmp){lmp->tv.tv_sec=atoi(lmp->buf);}
static int logmux_oldest(char **v){if(!v||!v[1])return 0;if(!v[2])return 1;return ((logmux*)v[1])->tv.tv_sec<((logmux*)v[2])->tv.tv_sec?1:2;}
#define new(type) own(sizeof(type))
#define free release
#define strdup copy
#define fopen open_fixture
#define fclose close_fixture
static void logmux_free(void *lmp);
#include "logfree.h"
#define getopt getopt_fixture
#pragma GCC diagnostic push
#pragma GCC diagnostic ignored "-Wparentheses"
#include "cmdlog.h"
#pragma GCC diagnostic pop
#undef getopt
#undef fclose
#undef fopen
#undef strdup
#undef free
int main(void){
 char *dirav[]={"getdir","fixture",NULL};char *keyav[]={"key2path",NULL};char *logav[]={"cmdlog","commit",NULL};char *plainav[]={"cmdlog",NULL};
 for(unsigned i=0;i<64;i++){
  for(directory_mode=-1;directory_mode<=1;directory_mode++){
   optind=1;prints=0;assert(getdir_main(2,dirav)==(directory_mode<0));assert(!live&&prints==(directory_mode>0?2u:0u));
  }
  for(lookup_md5=0;lookup_md5<=1;lookup_md5++)for(lookup_miss=0;lookup_miss<=2;lookup_miss++){
   lookup_count=2;lookups=consumed=prints=0;assert(key2path_main(1,keyav)==!!lookup_miss);assert(!dbs&&!live&&prints==(lookup_miss?(unsigned)lookup_miss-1:2u));
  }
  nested_mode=0;empty_log=second_fail=0;
  no_root=1;prints=0;optind=1;if(!setjmp(root_exit)){cmdlog_main(2,logav);abort();}
  assert(!live&&!streams&&!prints);no_root=0;
  for(missing_log=0;missing_log<=1;missing_log++){
   prints=0;optind=1;assert(cmdlog_main(2,logav)==missing_log);assert(!streams&&!live&&prints==(missing_log?0u:1u));
  }
  plain_log=1;missing_log=0;prints=0;optind=1;assert(cmdlog_main(1,plainav)==0);assert(!streams&&!live&&prints==1);plain_log=0;
  nested_mode=1;missing_log=0;
  for(empty_log=0;empty_log<=1;empty_log++){
   prints=0;optind=1;assert(cmdlog_main(2,logav)==0);assert(!streams&&!live&&prints==(empty_log?0u:2u));
  }
  empty_log=0;missing_log=1;prints=0;optind=1;assert(cmdlog_main(2,logav)==0);assert(!streams&&!live&&prints==1);
  /* A second stream cannot be opened, with the first still owned. */
  missing_log=0;second_fail=1;prints=0;optind=1;assert(cmdlog_main(2,logav)==1);assert(!streams&&!live&&!prints);
 }
 return 0;
}
C
case ${CLI_READ_SANITIZE:-0} in
 0) set --;; 1) set -- -fsanitize=undefined -fno-sanitize-recover=all;;
 2) set -- -fsanitize=address,undefined -fno-sanitize-recover=all;; *) exit 2;;
esac
"${CC:-cc}" -std=gnu99 -O2 -Wall -Wextra -Werror "$@" "$work/fixture.c" -o "$work/fixture"
"$work/fixture" >/dev/null 2>"$work/diag" || { tail -20 "$work/diag" >&2; exit 1; }
echo 'PASS: actual read-only directory, key lookup and command-log resource ownership'
# Actual local what mapping owner and key2rev query entry. mopen/mclose
# are the production mapping functions over real ordinary fixture files;
# only the key lookup graph is modeled with counted, local ownership.
awk '/^mopen\(char \*file, char \*mode\)/ {print "MMAP *";p=1;n++} /^mclose\(MMAP \*m\)/ {print "void";p=1;n++} p {print} p&&/^}/ {p=0} END{if(n!=2)exit 1}' src/libc/utils/mmap.c > "$work/mmaps.h"
awk '/^print_id\(char \*file\)/ {print "static int";p=1;n++} p {print} p&&/^}/ {exit} END{if(n!=1)exit 1}' src/what.c > "$work/what.h"
awk '/^key2rev_main\(int ac, char \*\*av\)/ {print "int";p=1;n++} p {print} p&&/^}/ {exit} END{if(n!=1)exit 1}' src/key2rev.c > "$work/key2rev.h"
cp src/libc/mmap.h "$work/bk-mmap.h"
cat > "$work/lookup.c" <<'C'
#define _GNU_SOURCE
#include <assert.h>
#include <ctype.h>
#include <errno.h>
#include <fcntl.h>
#include <setjmp.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <sys/stat.h>
#include <sys/types.h>
#include <unistd.h>
#include "bk-mmap.h"
#define unless(x) if(!(x))
#define MAXPATH 512
static unsigned live, lookups, graphFrees;
static void *own(size_t n){void *p=calloc(1,n);assert(p);live++;return p;}
static void release(void *p){if(p){assert(live);live--;free(p);}}
static char *copy(const char *s){size_t n=strlen(s)+1;char *p=own(n);memcpy(p,s,n);return p;}
#define new(type) ((type*)own(sizeof(type)))
#define free release
#include "mmaps.h"
#include "what.h"
typedef unsigned ser_t;
typedef struct {char *sfile;} sccs;
static int missingGraph, sequence, miss, exitCode;
static jmp_buf stopped;
static void usage(void){abort();}
static char *name2sccs(char *path){assert(!strcmp(path,"local.txt"));return copy("SCCS/s.local.txt");}
static sccs *sccs_init(char *path,int flags){assert(!flags&&!strcmp(path,"SCCS/s.local.txt"));if(missingGraph){errno=ENOENT;return NULL;}sccs *s=own(sizeof(*s));s->sfile=copy(path);return s;}
static int fnext(char *buf,FILE *f){assert(f==stdin);if(sequence>=2)return 0;strcpy(buf,sequence++==0?"ordinary present key\n":miss?"ordinary different key\n":"ordinary present key\n");return 1;}
static void chop(char *buf){buf[strcspn(buf,"\n")]=0;}
static ser_t sccs_findKey(sccs *s,char *key){assert(s&&s->sfile);lookups++;return !strcmp(key,"ordinary present key")?1:0;}
static void sccs_free(sccs *s){assert(s&&s->sfile);release(s->sfile);release(s);graphFrees++;}
#define REV(s,d) ((void)(s),assert((d)==1),"1.1")
static void __attribute__((noreturn)) exit_fixture(int rc){exitCode=rc;longjmp(stopped,1);}
#define exit exit_fixture
#include "key2rev.h"
#undef exit
#undef free
static int call_key(char **av){if(!setjmp(stopped))return key2rev_main(2,av);return -99;}
static void check_key(int missing,int absent,int expected,unsigned wantLookups,unsigned wantFrees){
 char *av[]={"key2rev","local.txt",NULL};missingGraph=missing;miss=absent;sequence=0;exitCode=-1;lookups=graphFrees=0;
 assert(!live);assert(call_key(av)==expected);assert(!live&&lookups==wantLookups&&graphFrees==wantFrees);
 assert(exitCode==(expected==-99?1:-1));
}
int main(void){
 FILE *f=fopen("ident.txt","w");assert(f);fputs("ordinary @(#) release 1.2\n",f);fclose(f);
 f=fopen("empty.txt","w");assert(f);fclose(f);assert(mkdir("directory",0700)==0);
 for(int i=0;i<64;i++){
  assert(print_id("ident.txt")==0&&!live);
  assert(print_id("empty.txt")==-1&&!live);
  assert(print_id("directory")==-1&&!live);
  assert(print_id("absent.txt")==-1&&!live);
  check_key(0,0,0,2,1);
  check_key(0,1,-99,2,1);
  check_key(1,0,1,0,0);
 }
 return 0;
}
C
"${CC:-cc}" -std=gnu99 -O2 -Wall -Wextra -Werror "$@" "$work/lookup.c" -o "$work/lookup"
(cd "$work" && ./lookup) >"$work/lookup-output" 2>"$work/lookup-diag" || { tail -20 "$work/lookup-diag" >&2; exit 1; }
test "$(grep -Fxc 'ident.txt:' "$work/lookup-output")" -eq 64
test "$(grep -Fxc "$(printf '\trelease 1.2')" "$work/lookup-output")" -eq 64
test "$(grep -Fxc '1.1' "$work/lookup-output")" -eq 192
test "$(grep -Fxc 'what: empty.txt not a file' "$work/lookup-diag")" -eq 64
test "$(grep -Fxc 'what: directory not a file' "$work/lookup-diag")" -eq 64
test "$(grep -Fxc "Can't find ordinary different key in SCCS/s.local.txt" "$work/lookup-diag")" -eq 64
echo 'PASS: actual what map and key2rev local read ownership (448 ordinary cases, exact output and status)'
