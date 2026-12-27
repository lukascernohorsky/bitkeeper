#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Compile the actual revision-selection routine against inert file metadata.
# This is not a native repository/keyword-engine test; t.diffs covers that.
set -eu
root=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
source_file=${1:-"$root/src/slib.c"}
work=$(mktemp -d)
trap 'rm -rf "$work"' 0
trap 'exit 1' HUP INT TERM
sed -n '/^mapRev(sccs /,/^}/p' "$source_file" > "$work/body"
test -s "$work/body"
cat > "$work/test.c" <<'C'
#include <stdio.h>
#include <string.h>
#define unless(x) if (!(x))
#define streq(a,b) (!strcmp((a),(b)))
typedef struct { int gfile,writable,pfile; } sccs;
typedef struct { char *oldrev,*mRev; } pfile;
#define HAS_GFILE(s) ((s)->gfile)
#define HAS_PFILE(s) ((s)->pfile)
#define WRITABLE(s) ((s)->writable)
#define REV(s,d) ((void)(s),(char *)(d))
static char *findrev(sccs *s,char *r)
{ (void)s; return r?r:"1.10"; }
static char *sccs_findrev(sccs *s,char *r)
{ return findrev(s,r); }
static int sccs_read_pfile(sccs *s,pfile *pf)
{ (void)s; pf->oldrev="1.8"; pf->mRev=0; return 0; }
static int sccs_parent_revs(sccs *s,char *r,char **l,char **m)
{ (void)s;(void)r;*l="1.7";*m=0;return 0; }
static int
C
cat "$work/body" >> "$work/test.c"
if grep -q 'int force_working' "$work/body"; then
    echo '#define MAP(s,l,r,f,a,b,c,p) mapRev(s,l,r,f,a,b,c,p)' >> "$work/test.c"
else
    echo '#define MAP(s,l,r,f,a,b,c,p) ((void)(f),mapRev(s,l,r,a,b,c,p))' >> "$work/test.c"
fi
cat >> "$work/test.c" <<'C'
static int check(const char *label,sccs s,char *left,char *right,int force,
    int wanted,const char *wl,const char *wr)
{
    char *l=0,*m=0,*r=0;
    pfile p={0};
    int rc=MAP(&s,left,right,force,&l,&m,&r,&p);
    if(rc!=wanted || (!rc && (!l || !r || strcmp(l,wl) || strcmp(r,wr)))) {
        fprintf(stderr,"FAIL %s: rc=%d left=%s right=%s\n",label,rc,l?l:"",r?r:"");
        return 1;
    }
    printf("PASS: actual mapRev %s\n",label);
    return 0;
}
int main(void)
{
    int bad=0;
    sccs ro={1,0,0}, no={0,0,0}, rw={1,1,0}, ed={1,1,1};
    bad+=check("read-only tip without force",ro,"1.10",0,0,-3,0,0);
    bad+=check("read-only non-tip without force",ro,"1.8",0,0,0,"1.8","1.10");
    bad+=check("forced read-only tip",ro,"1.10",0,1,0,"1.10","?");
    bad+=check("forced read-only non-tip",ro,"1.8",0,1,0,"1.8","?");
    bad+=check("forced missing working file",no,"1.8",0,1,0,"1.8","1.10");
    bad+=check("forced missing file at tip",no,"1.10",0,1,-3,0,0);
    bad+=check("forced two stored revisions",ro,"1.7","1.8",1,0,"1.7","1.8");
    bad+=check("forced parent revision",ro,"1.8","1.8",1,0,"1.7","1.8");
    bad+=check("existing writable gfile",rw,"1.8",0,0,0,"1.8","?");
    bad+=check("existing edited file",ed,"1.8",0,1,0,"1.8","edited");
    bad+=check("forced default read-only",ro,0,0,1,0,"1.10","?");
    return bad?1:0;
}
C
"${CC:-cc}" -std=c17 -Wall -Wextra -Werror -pedantic "$work/test.c" -o "$work/test"
"$work/test"
