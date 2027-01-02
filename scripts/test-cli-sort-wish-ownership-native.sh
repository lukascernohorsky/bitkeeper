#!/bin/sh
# Test actual production ordinary ownership paths with local inert fixtures.
set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
trap 'exit 1' HUP INT TERM
sed '1,/^#include "sccs.h"$/d' src/sort.c > "$work/sort.inc"
awk '/^launch_wish\(char \*script, char \*\*av\)/{print "int";p=1;n++} p{print} p&&/^}$/{p=0;exit} END{if(n!=1)exit 1}' src/bk.c > "$work/wish.inc"
cat > "$work/test.c" <<'C'
#define _POSIX_C_SOURCE 200809L
#include <assert.h>
#include <errno.h>
#include <setjmp.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/types.h>
#include <sys/wait.h>
#define private static
#define unless(x) if(!(x))
#define streq(a,b) (!strcmp((a),(b)))
#define MAXKEY 64
#define MAXPATH 256
#define MAXARGS 64
#define _P_NOWAIT 1
static unsigned live, allocs, fail_at, line_count;
static int display_ok=0, script_exists=1, invalid_option, spawn_tcl;
/* Record the real launcher's call into the separately tested repository
 * scope helper.  This fixture models only admission, not filesystem scans. */
static int guard_calls, guard_block;
static const char *guard_expected;
static int bk_implicit_root_guard(const char *command){
    assert(guard_expected && streq(command,guard_expected));
    ++guard_calls;
    return guard_block;
}
static int optind; static char *optarg;
static char *bk_data="fixture-data";
static jmp_buf escaped;
static void *owned(size_t n){if(++allocs==fail_at){errno=ENOMEM;return NULL;}void *p=calloc(1,n);assert(p);++live;return p;}
static void release(void *p){if(p){assert(live);--live;free(p);}}
static void die(int n){assert(n==1);longjmp(escaped,1);}
static char **allocLines(int n){line_count=0;return owned((n+2)*sizeof(char *));}
static char **addLine(char **v,char *s){assert(line_count<50000);v[++line_count]=s;return v;}
#define EACH(v) for(i=1;i<=(int)line_count;++i)
#define nLines(v) ((int)line_count)
static void reverseLines(char **v){for(unsigned i=1,j=line_count;i<j;++i,--j){char *p=v[i];v[i]=v[j];v[j]=p;}}
static int string_sort(const void *a,const void *b){return strcmp(*(char *const*)a,*(char *const*)b);}
static int number_sort(const void *a,const void *b){return string_sort(a,b);}
static void chomp(char *s){size_t n=strlen(s);if(n&&s[n-1]=='\n')s[n-1]=0;}
typedef struct {char *name; int value;} longopt;
static int opt(int ac,char **av,const char *s,longopt *l){(void)ac;(void)av;(void)s;(void)l;return invalid_option?'?':-1;}
static void bk_badArg(int c,char **av){(void)c;(void)av;die(1);}
static char *bk_findInterpreter(int gui){assert(gui);char *s=owned(10);assert(s);strcpy(s,"fake-wish");return s;}
static int gui_useDisplay(void){return display_ok;}
static void sig_ignore(void){}
static int exists(const char *p){assert(p&&*p);return script_exists;}
static int set_gui(char *s){(void)s;return 0;}
static pid_t spawnvp(int m,const char *p,char **av){(void)m;(void)p;(void)av;assert(!"must not launch interpreter in failure fixture");return -1;}
static void upgrade_maybeNag(int x){(void)x;}
#define new(t) owned(sizeof(t))
#define malloc owned
#define free release
#define exit die
#define getopt opt
#define putenv set_gui
#include "sort.inc"
#include "wish.inc"
#undef free
#undef malloc
#undef exit
static void reset(void){assert(live==0);allocs=fail_at=0;optind=1;invalid_option=0;guard_calls=guard_block=0;guard_expected=NULL;}
static void test_scope(char *tool,const char *name){
 char *none[]={NULL};
 reset();guard_expected=name;guard_block=1;
 assert(launch_wish(tool,none)==1);
 assert(guard_calls==1&&allocs==0&&live==0);
 reset();guard_expected=name;display_ok=0;
 if(!setjmp(escaped)){launch_wish(tool,none);assert(0);}
 assert(guard_calls==1&&allocs==1&&live==0);
}
static void test_unscoped(char *tool,char **args){
 reset();display_ok=0;
 if(!setjmp(escaped)){launch_wish(tool,args);assert(0);}
 assert(guard_calls==0&&allocs==1&&live==0);
}
int main(void){
 char *missing[]={"sort","missing-local-sort-fixture",NULL};
 char *bad[]={"sort","--bad",NULL};
 char *none[]={NULL}; char *lots[MAXARGS+2];
 reset(); invalid_option=1; if(!setjmp(escaped)){sort_main(2,bad);assert(0);} assert(live==0&&allocs==0);
 reset(); assert(sort_main(2,missing)==1);assert(live==0);
 reset(); fail_at=3;assert(sort_main(2,missing)==1);assert(live==0);
 FILE *f=fopen("large-local-sort-fixture","w");assert(f);for(int i=0;i<40000;i++){for(int j=0;j<125;j++)fputc('a',f);fputc('\n',f);}assert(!fclose(f));
 char *large[]={"sort","large-local-sort-fixture",NULL};reset();fail_at=5;assert(sort_main(2,large)==1);assert(live==0);
 f=fopen("small-local-sort-fixture","w");assert(f);fputs("two\none\n",f);assert(!fclose(f));char *small[]={"sort","small-local-sort-fixture",NULL};reset();assert(sort_main(2,small)==0);assert(live==0);
 /* Bare real tool names must respect the normal scope decision before any
  * interpreter allocation. Positive admission still exercises cleanup on
  * the ordinary no-display path. */
 const char *tools[]={"citool","difftool","revtool","csettool"};
 const char *names[]={"Citool","Diff Tool","Revision Tool","ChangeSet Tool"};
 assert(!unsetenv("BK_GUI_LEVEL"));
 for(unsigned i=0;i<sizeof(tools)/sizeof(tools[0]);++i)
     test_scope((char *)tools[i],names[i]);
 char *explicit_args[]={"ordinary-local-file",NULL};
 test_unscoped("citool",explicit_args);
 assert(!setenv("BK_GUI_LEVEL","1",1));
 test_unscoped("citool",none);
 assert(!unsetenv("BK_GUI_LEVEL"));
 reset();display_ok=0;if(!setjmp(escaped)){launch_wish("fixture",none);assert(0);}assert(live==0&&guard_calls==0);
 reset();display_ok=1;script_exists=0;assert(launch_wish("fixture",none)==1);assert(live==0);script_exists=1;
 for(int i=0;i<MAXARGS+1;i++){lots[i]="-sync";}lots[MAXARGS+1]=NULL;reset();if(!setjmp(escaped)){launch_wish("fixture",lots);assert(0);}assert(live==0);
 for(int i=0;i<MAXARGS+1;i++){lots[i]="ordinary";}reset();if(!setjmp(escaped)){launch_wish("fixture",lots);assert(0);}assert(live==0);
 puts("PASS: actual sort allocation/open/option cleanup and GUI no-display/argument cleanup and scope admission");return 0;
}
C
case "${CLI_SORT_WISH_UBSAN:-0}" in 0) set --;; 1) set -- -fsanitize=undefined -fno-sanitize-recover=all;; *) exit 2;; esac
"${CC:-cc}" -std=c17 -O2 -Wall -Wextra -Werror -Wno-parentheses "$@" "$work/test.c" -o "$work/test"
(cd "$work"; ./test)
