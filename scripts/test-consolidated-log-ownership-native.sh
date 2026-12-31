#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
trap 'exit 1' HUP INT TERM
awk '/^db2line\(MDBM \*db\)/ {print "static char **"; emit=1} emit {print} emit && /^}$/ {n++;emit=0} END {if(n!=1)exit 1}' src/sccslog.c > "$work/actual.h"
cat > "$work/fixture.c" <<'C'
#define _POSIX_C_SOURCE 200809L
#include <assert.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
typedef struct { char *dptr; int dsize; } datum;
typedef struct { datum key,val; } kvpair;
typedef struct { kvpair items[6]; unsigned count,index; } MDBM;
static unsigned live;
static void *own(size_t n) {void *p=malloc(n);assert(p);++live;return p;}
static char *copy(const char *s) {size_t n=strlen(s)+1;char *p=own(n);memcpy(p,s,n);return p;}
static void release(void *p){if(p){assert(live);--live;free(p);}}
static kvpair mdbm_first(MDBM *d){d->index=0;return d->count?d->items[0]:(kvpair){0};}
static kvpair mdbm_next(MDBM *d){return ++d->index<d->count?d->items[d->index]:(kvpair){0};}
#define EACH_KV(d) for(kv=mdbm_first(d);kv.key.dsize;kv=mdbm_next(d))
#define streq(a,b) (!strcmp(a,b))
static char **addLine(char **lines,char *value){unsigned n=0;if(lines)while(lines[n])++n;else ++live;lines=realloc(lines,(n+2)*sizeof(*lines));assert(lines);lines[n]=value;lines[n+1]=NULL;return lines;}
static char **str2line(char **lines,const char *prefix,const char *comment){size_t n=strlen(prefix)+strlen(comment)+1;char *v=own(n);snprintf(v,n,"%s%s",prefix,comment);return addLine(lines,v);}
#define malloc own
#define strdup copy
#define free release
#include "actual.h"
#undef malloc
#undef strdup
#undef free
static void clear(char **lines){if(lines){for(unsigned n=0;lines[n];n++)release(lines[n]);release(lines);}assert(!live);}
static void group(MDBM *d,char *name){d->count=1;d->items[0].key=(datum){name,(int)strlen(name)+1};}
static void comment(MDBM *d,char *name,MDBM **files){unsigned n=d->count++;d->items[n].key=(datum){name,(int)strlen(name)+1};d->items[n].val=(datum){(char *)files,(int)sizeof(*files)};}
int main(void){
    MDBM root={0},one={0},edge={0},over={0};MDBM *a=&one,*b=&edge,*c=&over;
    char exact[77],longname[78];memset(exact,'a',76);exact[76]=0;memset(longname,'b',77);longname[77]=0;
    group(a,"file");group(b,exact);group(c,longname);
    comment(&root,"first",&a);comment(&root,"second",&a);
    comment(&root,"at limit",&b);comment(&root,"above",&c);comment(&root,"above again",&c);
    for(unsigned i=0;i<64;i++){char **l=db2line(&root);assert(!strcmp(l[0],"file:")&&!strcmp(l[1],"  first")&&!strcmp(l[2],"  second"));assert(strlen(l[3])==77&&l[3][76]==':');assert(!strcmp(l[4],"  at limit")&&!strcmp(l[5],"Many files:")&&!strcmp(l[6],"  above")&&!strcmp(l[7],"  above again")&&!l[8]);clear(l);}
    root.count=0;clear(db2line(&root));return 0;
}
C
case ${CONSOLIDATED_LOG_SANITIZE:-0} in
  0) set --;;
  1) set -- -fsanitize=undefined -fno-sanitize-recover=all;;
  2) set -- -fsanitize=address,undefined -fno-sanitize-recover=all;;
  *) exit 2;;
esac
"${CC:-cc}" -std=gnu99 -O2 -Wall -Wextra -Werror "$@" "$work/fixture.c" -o "$work/fixture"
"$work/fixture"
echo 'PASS: actual consolidated log header ownership, duplicate and 80-byte length boundary'
