#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
trap 'exit 1' HUP INT TERM
awk '/^getmsg_main\(int ac, char \*\*av\)/ {print "static int"; emit=1} emit {print} emit && /^}$/ {n++;emit=0} END {if(n!=1)exit 1}' src/gethelp.c > "$work/help.h"
awk '/^get_rollback\(sccs \*s,/ {print "static int"; emit=1} emit {print} emit && /^}$/ {n++;emit=0} END {if(n!=1)exit 1}' src/get.c > "$work/rollback.h"
cat > "$work/test.c" <<'C'
#include <assert.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#define unless(x) if(!(x))
typedef unsigned ser_t;
typedef unsigned char u8;
typedef struct {char *gfile;} sccs;
static unsigned live, count, got, graphcalls; static int status, set_fail, graph_fail;
static char **addLine(char **v,char *a) {
    if(!v){v=calloc(8,sizeof *v);assert(v);++live;count=0;}
    assert(count<7);v[count++]=a;return v;
}
static void freeLines(char **v,void (*freep)(void *)) {
    assert(!freep);if(v){assert(live);--live;free(v);}
}
static void usage(void){abort();}
static int getMsgv(char *tag,char **v,char *prefix,char border,FILE *out) {
    assert(!strcmp(tag,"tag")&&!prefix&&out==stdout);assert(border==0||border=='#');
    ++got;if(v){assert(!strcmp(v[0],"one"));if(v[1])assert(!strcmp(v[1],"two"));}
    return status;
}
static ser_t sccs_findrev(sccs *s,char *r){assert(s);return !strcmp(r,"present")?1:0;}
static u8 *sccs_set(sccs *s,ser_t d,ser_t m,char *inc,char *exc){assert(s&&d==1&&m<=1&&!inc&&!exc);if(set_fail)return NULL;u8 *p=calloc(4,1);assert(p);++live;return p;}
static ser_t sccs_top(sccs *s){assert(s);return 2;}
static int sccs_graph(sccs *s,ser_t d,u8 *map,char **inc,char **exc){assert(s&&d==2&&map&&!*inc&&!*exc);++graphcalls;return graph_fail;}
static void release(void *p){if(p){assert(live);--live;free(p);}}
#define free release
#include "help.h"
#include "rollback.h"
#undef free
int main(void){
    char *a[]={"getmsg","tag",NULL},*b[]={"getmsg","tag","one",NULL},*c[]={"getmsg","-#","tag","one","two",NULL};
    sccs s={"file"};
    for(int rep=0;rep<16;rep++){
        for(status=0;status<=1;status++){
            got=0;assert(getmsg_main(2,a)==!status&&!live&&got==1);
            assert(getmsg_main(3,b)==!status&&!live&&got==2);
            assert(getmsg_main(5,c)==!status&&!live&&got==3);
        }
        for(set_fail=0;set_fail<=1;set_fail++)for(graph_fail=0;graph_fail<=1;graph_fail++){
            char *inc=NULL,*exc=NULL;graphcalls=0;
            assert(get_rollback(&s,"present",rep%2?"present":NULL,&inc,&exc,"fixture")==!!(set_fail||graph_fail));
            assert(!live&&graphcalls==(unsigned)!set_fail&&!inc&&!exc);
        }
    }
    return 0;
}
C
case ${CLI_VECTORS_SANITIZE:-0} in
  0) set --;;
  1) set -- -fsanitize=undefined -fno-sanitize-recover=all;;
  2) set -- -fsanitize=address,undefined -fno-sanitize-recover=all;;
  *) exit 2;;
esac
"${CC:-cc}" -std=gnu99 -O2 -Wall -Werror -Wno-parentheses "$@" "$work/test.c" -o "$work/test"
rc=0; "$work/test" 2>"$work/diagnostics" || rc=$?
if [ "$rc" -ne 0 ]; then cat "$work/diagnostics" >&2; exit "$rc"; fi
echo 'PASS: actual message argument and rollback map ownership (160 ordinary cases)'
