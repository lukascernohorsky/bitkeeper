#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
trap 'exit 1' HUP INT TERM
awk '
  /^mapRev\(sccs / {print "static int"; emit=1}
  /^sccs_diffs\(sccs / {print "static int"; emit=1}
  emit {print}
  emit && /^}$/ {count++; emit=0}
  END {if(count!=2) exit 1}
' src/slib.c > "$work/actual.h"
cat > "$work/fixture.c" <<'C'
#define _GNU_SOURCE
#include <assert.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
typedef struct { int pfile, writable, gfile; char *gfile_name; } sccs;
typedef struct { char *oldrev, *mRev; } pfile;
typedef struct { int force_working; } df_opt;
static unsigned live;
static int merge, missing_parent, diff_rc, diff_count;
static const char *want_left, *want_merge, *want_right;
static char *own(const char *text) {
    char *p=strdup(text); assert(p); ++live; return p;
}
static void release(void *p) {
    if(p){assert(live); --live; free(p);}
}
static int sccs_parent_revs(sccs *s,char *rev,char **p,char **m) {
    (void)s; assert(!strcmp(rev,"1.3"));
    *p=own(missing_parent?"missing":"1.2");
    if(merge) *m=own("1.1");
    return 0;
}
static int sccs_findrev(sccs *s,char *rev) {
    (void)s; return !rev || strcmp(rev,"missing");
}
#define findrev(s,x) ((void)(s),(void)(x),1)
#define REV(s,d) ((void)(s),(void)(d),"1.3")
#define HAS_PFILE(s) ((s)->pfile)
#define WRITABLE(s) ((s)->writable)
#define HAS_GFILE(s) ((s)->gfile)
#define streq(a,b) (!strcmp((a),(b)))
#define unless(x) if(!(x))
#define GOODSCCS(s) assert(s)
#define T_SCCS(...) ((void)0)
static int sccs_read_pfile(sccs *s,pfile *pf) {
    (void)s; pf->oldrev=own("1.2"); pf->mRev=own("1.1"); return 0;
}
static void free_pfile(pfile *pf) {release(pf->oldrev);release(pf->mRev);}
static int normal_diff(sccs *s,char *l,char *m,char *r,df_opt *d,FILE *out,pfile *pf) {
    (void)s;(void)d;(void)out;(void)pf;
    assert(!strcmp(l,want_left) && !strcmp(r,want_right));
    assert((!m&&!want_merge)||(m&&want_merge&&!strcmp(m,want_merge)));
    ++diff_count; return diff_rc;
}
#define free release
#include "actual.h"
int main(void) {
    sccs s={0,0,1,"file"}; df_opt o={0};
    want_left="1.2"; want_right="1.3";
    assert(sccs_diffs(&s,"1.3","1.3",&o,stdout)==0 && !live);
    merge=1;want_merge="1.1";
    assert(sccs_diffs(&s,"1.3","1.3",&o,stdout)==0 && !live);
    diff_rc=7;
    assert(sccs_diffs(&s,"1.3","1.3",&o,stdout)==7 && !live);
    diff_rc=0; missing_parent=1;
    assert(sccs_diffs(&s,"1.3","1.3",&o,stdout)==-2 && !live);
    missing_parent=0;merge=0;want_merge=NULL;
    assert(sccs_diffs(&s,"1.2","1.3",&o,stdout)==0 && !live);
    s.pfile=1;want_merge="1.1";want_right="edited";
    assert(sccs_diffs(&s,NULL,NULL,&o,stdout)==0 && !live);
    assert(diff_count==5);
    return 0;
}
C
case "${DIFF_PARENT_SANITIZE:-0}" in
  0) set --;;
  1) set -- -fsanitize=undefined -fno-sanitize-recover=all;;
  2) set -- -fsanitize=address,undefined -fno-sanitize-recover=all;;
  *) exit 2;;
esac
"${CC:-cc}" -std=gnu99 -O2 -Wall -Wextra -Werror "$@" "$work/fixture.c" -o "$work/fixture"
"$work/fixture"
echo 'PASS: actual diff parent ownership, merge parents, error and borrowed revision paths'
# Actual comment collection/printing callback; no repository mutation.
awk '/^set_comments\(sccs / {print "static void";p=1;n++} /^diffComments\(FILE / {print "static void";p=1;n++} p {print} p&&/^}/ {p=0} END{if(n!=2)exit 1}' src/slib.c > "$work/comments.h"
cat > "$work/comments.c" <<'C'
#define _GNU_SOURCE
#include <assert.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#define unless(x) if(!(x))
#define streq(a,b) (!strcmp((a),(b)))
#define EACH(v) for(i=1;i<=nLines(v);i++)
typedef struct {int count;} sccs;
typedef unsigned ser_t;
static unsigned live;
static char **h;
static void *own(size_t n){void *p=calloc(1,n);assert(p);live++;return p;}
static void release(void *p){if(p){assert(live);live--;free(p);}}
static char *copy(const char *s){size_t n=strlen(s)+1;char *p=own(n);memcpy(p,s,n);return p;}
static int nLines(char **v){return v?(int)(uintptr_t)v[0]:0;}
static char **addLine(char **v,char *s){int n=nLines(v);if(!v)live++;v=realloc(v,(n+2)*sizeof(*v));assert(v);v[0]=(void*)(uintptr_t)(n+1);v[n+1]=s;return v;}
static void freeLines(char **v,void(*fn)(void*)){if(v){if(fn)for(int i=1;i<=nLines(v);i++)fn(v[i]);release(v);}}
static char *sccs_prsbuf(sccs *s,ser_t d,int flags,char *spec){assert(s&&!flags&&spec);switch(d){case 1:return copy("ordinary header\n   ordinary comment\n");case 2:return copy("ordinary header\n   Auto merged\n");case 3:return copy("ordinary header with no comment newline");default:return NULL;}}
static void *set_get(sccs *s,char *rev){assert(s&&rev);return own(1);}
static void set_diff(sccs *s,void *a,void *b,void(*fn)(sccs *,ser_t)){for(int i=1;i<=s->count;i++)fn(s,(ser_t)i);release(a);release(b);}
#define free release
#include "comments.h"
#undef free
int main(void){for(int i=0;i<64;i++){
 sccs s={4};char buf[128]={0};FILE *f=tmpfile();assert(f);diffComments(f,&s,"1.1","1.2");assert(!h&&!live);rewind(f);size_t n=fread(buf,1,sizeof(buf)-1,f);assert(n==strlen("ordinary header\n   ordinary comment\n\n")&&!strcmp(buf,"ordinary header\n   ordinary comment\n\n"));fclose(f);
 s.count=0;f=tmpfile();assert(f);diffComments(f,&s,"1.1","edited");assert(!h&&!live);rewind(f);assert(fgetc(f)==EOF);fclose(f);
 }return 0;}
C
"${CC:-cc}" -std=gnu99 -O2 -Wall -Wextra -Werror "$@" "$work/comments.c" -o "$work/comments"
"$work/comments"
echo 'PASS: actual diff comment ownership transfer, filtered auto-merge and empty output (128 ordinary ranges)'
