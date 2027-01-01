#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
trap 'exit 1' HUP INT TERM
awk '/^shellSplit\(const char \*line\)/ {print "static char **"; p=1} p {print} p && /^}/ {n++;p=0} END {if(n!=1)exit 1}' src/libc/utils/lines.c > "$work/shellsplit.h"
awk '/^shellSplit_test_main\(/ {print "static int"; p=1} p {print} p && /^}/ {n++;p=0} END {if(n!=1)exit 1}' src/utils.c > "$work/shellcaller.h"
cat > "$work/test.c" <<'C'
#include <assert.h>
#include <ctype.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#define unless(x) if(!(x))
static unsigned live, used;
static void *track_alloc(size_t n) {void *p=malloc(n);assert(p);++live;return p;}
static void track_free(void *p) {if(p){assert(live);--live;free(p);}}
static char **addLine(char **v,char *a) {
    if(!v){v=track_alloc(8*sizeof *v);used=0;v[0]=NULL;}
    assert(used<6);v[++used]=a;v[used+1]=NULL;return v;
}
#define malloc track_alloc
#define free track_free
#include "shellsplit.h"
#undef malloc
#define EACH(v) for(i=1;(v)&&v[i];i++)
static void freeLines(char **v,void (*release)(void *)) {
    if(v){for(unsigned j=1;v[j];j++)release(v[j]);track_free(v);}
}
#include "shellcaller.h"
#undef EACH
#undef free
static void verify(const char *input,const char *expected,int second) {
    char **v=shellSplit(input);
    assert(v&&used==(unsigned)(1+second));
    assert(!strcmp(v[1],expected)&&v[1][strlen(v[1])+1]==0);
    if(second) assert(!strcmp(v[2],"tail")&&v[2][5]==0);
    for(unsigned i=1;i<=used;i++) track_free(v[i]);
    track_free(v);
    assert(live==0);
}
int main(void) {
    static const unsigned lens[]={1,126,127,128,255,256,511,512,1024,4096};
    char word[4097],input[4110];
    for(unsigned j=0;j<sizeof lens/sizeof lens[0];j++){
        unsigned n=lens[j];
        memset(word,'x',n);word[n]=0;
        for(unsigned repeat=0;repeat<16;repeat++){
            verify(word,word,0);
            snprintf(input,sizeof input,"'%s' tail",word);verify(input,word,1);
            snprintf(input,sizeof input,"\"%s\" tail",word);verify(input,word,1);
        }
    }
    char *args[]={"shellSplit_test","'one two' tail",NULL};
    assert(shellSplit_test_main(2,args)==0&&live==0);
    puts("PASS: actual shellSplit owns every temporary buffer and its CLI caller releases results");
    return 0;
}
C
case ${SHELLSPLIT_SANITIZE:-0} in
 0) set --;;
 1) set -- -fsanitize=undefined -fno-sanitize-recover=all;;
 2) set -- -fsanitize=address,undefined -fno-sanitize-recover=all;;
 *) exit 2;;
esac
"${CC:-cc}" -std=gnu99 -O2 -Wall -Wextra -Werror -Wno-unused-parameter "$@" "$work/test.c" -o "$work/test"
"$work/test"
