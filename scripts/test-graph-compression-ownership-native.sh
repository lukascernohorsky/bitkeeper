#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
trap 'exit 1' HUP INT TERM
awk '
  /^comp\(sccs / {print "static void"; emit=1}
  emit {print}
  emit && /^}$/ {count++; emit=0}
  END {if(count!=1) exit 1}
' src/libgraph.c > "$work/actual.h"
cat > "$work/fixture.c" <<'C'
#include <assert.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
typedef uint32_t ser_t;
typedef uint32_t u32;
typedef uint8_t u8;
typedef struct { u32 index; char result[80]; const char *old; } sccs;
#define HIBIT UINT32_C(0x80000000)
/* Assignable form matches the actual metadata field. */
#define CLUDES_INDEX(s,d) ((s)->index)
#define HEAP(s,n) ((void)(n),(s)->old)
static unsigned live, scenario;
static void append(ser_t **p,ser_t v) {
    unsigned n=*p?(*p)[0]:0;
    if(!*p) ++live;
    *p=realloc(*p,(n+2)*sizeof(**p)); assert(*p);
    (*p)[0]=n+1; (*p)[n+1]=v;
}
static void release(void *p) {if(p){assert(live);--live;free(p);}}
#define addArrayV(p,v) append(p,v)
#define EACH(p) for(i=1;(p)&&i<=(int)(p)[0];++i)
#define FREE(p) release(p)
#define streq(a,b) (!strcmp(a,b))
static void setcludes(sccs *s,const char *p) {
    s->index=p?2:0;
    if(p){assert(strlen(p)<sizeof(s->result));strcpy(s->result,p);}
    else s->result[0]=0;
}
#define CLUDES_SET(s,d,p) setcludes(s,p)
static int symdiff(sccs *s,ser_t *left,ser_t right,ser_t **cludes,ser_t **dups,u8 *list,u32 *other,int count) {
    (void)s;(void)left;(void)right;(void)list;(void)count;
    assert(!dups&&!other);
    if(scenario){append(cludes,1);append(cludes,3);append(cludes,HIBIT|2);}
    return 0;
}
static int serial_sortrev(const void *a,const void *b) {
    ser_t x=*(const ser_t *)a,y=*(const ser_t *)b;
    return x>y?-1:x<y?1:0;
}
#define sortArray(p,cmp) do {if(p)qsort((p)+1,(p)[0],sizeof(*(p)),cmp);} while(0)
static FILE *fmem(void) {FILE *f=tmpfile();assert(f);return f;}
static char *fmem_peek(FILE *f,int unused) {
    static char buf[80];size_t n;
    (void)unused;assert(!fflush(f));rewind(f);n=fread(buf,1,sizeof(buf)-1,f);buf[n]=0;return buf;
}
static void sccs_saveNum(FILE *f,ser_t v,int sign) {fprintf(f,"%c%u ",sign>0?'+':'-',v);}
#define free release
#include "actual.h"
int main(void) {
    sccs s={.index=1,.old="+3 +1 -2 "}; u8 scratch=0;
    ser_t extra[]={2,5,HIBIT|4};ser_t *borrowed=extra;
    scenario=0; comp(&s,NULL,1,NULL,&scratch,0); assert(!live&&s.index==0);
    scenario=1;s.index=1;comp(&s,NULL,1,NULL,&scratch,3);assert(!live&&s.index==1);
    s.index=1;comp(&s,NULL,1,&borrowed,&scratch,3);
    assert(!live&&s.index==2&&!strcmp(s.result,"+5 +3 +1 -4 -2 "));
    assert(borrowed==extra&&extra[0]==2&&extra[1]==5&&extra[2]==(HIBIT|4));
    for(unsigned k=0;k<64;++k){s.index=1;comp(&s,NULL,1,&borrowed,&scratch,3);assert(!live);}
    return 0;
}
C
case "${GRAPH_COMP_SANITIZE:-0}" in
  0) set --;;
  1) set -- -fsanitize=undefined -fno-sanitize-recover=all;;
  2) set -- -fsanitize=address,undefined -fno-sanitize-recover=all;;
  *) exit 2;;
esac
"${CC:-cc}" -std=gnu99 -O2 -Wall -Wextra -Werror "$@" "$work/fixture.c" -o "$work/fixture"
"$work/fixture"
echo 'PASS: actual graph compression frees temporary serials, preserves borrowed duplicates and output'
