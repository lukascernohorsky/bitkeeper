#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
trap 'exit 1' HUP INT TERM
awk '/^dbexplode\(char \*file, char \*dir, char \*rev, u32 flags\)/ {print "static int"; emit=1}
     emit {print} emit && /^}$/ {n++;emit=0} END {if(n!=1)exit 1}' src/dbfile.c > "$work/db.h"
awk '/^#define[[:space:]]+hdcmp/ {print; getline; print}
     /^do_hashmerge\(Opts \*opts, char \*files\[3\]\)/ {print "static int"; emit=1}
     emit {print} emit && /^}$/ {n++;emit=0} END {if(n!=1)exit 1}' src/merge.c > "$work/hash.h"
awk '/^conflct_free\(conflct \*c\)/ {print "static void"; emit=1}
     /^diff_conflicts_free\(conflct \*first\)/ {print "static void"; emit=1}
     emit {print} emit && /^}$/ {n++;emit=0} END {if(n!=2)exit 1}' src/smerge.c > "$work/conf.h"
cat > "$work/fixture.c" <<'C'
#define _POSIX_C_SOURCE 200809L
#include <assert.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <stdarg.h>
typedef unsigned u32;
typedef struct { int dummy; } MDBM;
typedef struct { int n; size_t vlen,klen; char *vptr,*kptr; } hash;
typedef struct { unsigned setmerge:1, hashmerge:1; } Opts;
typedef struct conflct {char **algos;struct conflct *next;} conflct;
#define unless(x) if(!(x))
#define streq(a,b) (!strcmp(a,b))
#define HASH_MEMHASH 1
#define EACH_HASH(h) for(int n=0;n<(h)->n;n++)
static const char *prog="fixture";
static unsigned live,opened,closed,output,exploded,loads;
static int missing_db,explode_status;
static void *own(size_t n){void *p=calloc(1,n);assert(p);++live;return p;}
static void release(void *p){if(p){assert(live);--live;free(p);}}
static char *copy(const char *s){char *p=own(strlen(s)+1);strcpy(p,s);return p;}
static char sccs_filetype(char *file){return file[0]=='s'?'s':'g';}
static char *sccs2name(char *file){assert(file[0]=='s');return copy(file+1);}
static MDBM *db_load(char *g,int a,char *rev,int b){(void)g;assert(!a&&!b&&!rev);++loads;return missing_db?NULL:own(sizeof(MDBM));}
static void mdbm_close(MDBM *db){++closed;release(db);}
static char *aprintf(const char *fmt,char *str){char *p=own(strlen(str)+32);sprintf(p,fmt,str);return p;}
static int do_explode(char *g,char *d,int mode,MDBM *db,u32 flags){assert(g&&d&&db&&flags==0);assert(mode>=0);++exploded;return explode_status;}
static hash *hash_new(int type){assert(type==HASH_MEMHASH);++opened;return own(sizeof(hash));}
static void hash_fromStream(hash *h,FILE *f){assert(h&&f);h->n=0;}
static void hash_free(hash *h){++closed;release(h);}
static void *hash_fetchStr(hash *h,char *k){(void)h;(void)k;abort();}
static void hash_store(hash *h,char *k,size_t kl,char *v,size_t vl){(void)h;(void)k;(void)kl;(void)v;(void)vl;abort();}
static void hash_storeStr(hash *h,char *k,char *v){(void)h;(void)k;(void)v;abort();}
static void hash_deleteStr(hash *h,char *k){(void)h;(void)k;abort();}
static char *merge_strings(Opts *o,char *l,char *g,char *r){(void)o;(void)l;(void)g;(void)r;abort();}
static void hash_toStream(hash *h,FILE *f){assert(h&&f==stdout);++output;}
static void freeLines(char **v,int ignored){assert(v&&!ignored&&v[0]&&streq(v[0],"borrowed"));release(v);}
#define free release
#include "db.h"
#include "hash.h"
#include "conf.h"
#undef free
int main(int ac,char **av){
    assert(ac==3);char *normal=av[1],*absent=av[2];Opts opts={0};
    for(int rep=0;rep<16;rep++){
        for(int variant=0;variant<6;variant++){
            missing_db=(variant==4);explode_status=(variant==5)?-1:0;
            char *file=(variant==2)?"sinput":"input";
            char *dir=(variant==0)?"explicit":(variant==3)?"input":NULL;
            closed=exploded=loads=0;
            int want=(variant==3||variant==4)?1:explode_status;
            assert(dbexplode(file,dir,NULL,0)==want);
            assert(!live&&loads==1&&closed==(unsigned)!missing_db);
            assert(exploded==(unsigned)(variant!=3&&variant!=4));
        }
        for(int bad=-1;bad<3;bad++){
            char *files[3]={normal,normal,normal};
            if(bad>=0)files[bad]=absent;
            opened=closed=output=0;
            assert(do_hashmerge(&opts,files)==(bad<0?0:2));
            assert(!live&&opened==(unsigned)(bad<0?4:bad)&&closed==opened&&output==(unsigned)(bad<0));
        }
        for(int splits=0;splits<4;splits++){
            conflct root={0},*end=&root;
            root.algos=own(sizeof(char *));root.algos[0]="borrowed";
            for(int i=0;i<splits;i++){end->next=own(sizeof(conflct));end=end->next;end->algos=own(sizeof(char *));end->algos[0]="borrowed";}
            diff_conflicts_free(&root);
            assert(!live&&!root.algos&&!root.next);
        }
    }
    return 0;
}
C
case ${MERGE_DB_SANITIZE:-0} in
  0) set --;;
  1) set -- -fsanitize=undefined -fno-sanitize-recover=all;;
  2) set -- -fsanitize=address,undefined -fno-sanitize-recover=all;;
  *) exit 2;;
esac
"${CC:-cc}" -std=gnu99 -D_DEFAULT_SOURCE -O2 -Wall -Werror -Wno-parentheses "$@" "$work/fixture.c" -o "$work/fixture"
: >"$work/input"
rc=0
"$work/fixture" "$work/input" "$work/absent" 2>"$work/diagnostics" || rc=$?
if [ "$rc" -ne 0 ]; then cat "$work/diagnostics" >&2; exit "$rc"; fi
echo 'PASS: actual merge hash, database extraction and conflict cleanup ownership (224 cases)'
