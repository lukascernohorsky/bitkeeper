#!/bin/sh
# Actual exit/return and longjmp cleanup fragments, inert local fixtures.
set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
trap 'exit 1' HUP INT TERM
awk '/case '\''r'\'':[[:space:]]*\/\* read lock the repository/ {p=1;n++} /case '\''l'\'':[[:space:]]*\/\* list lockers/ {p=0;exit} p {print} END{if(n!=1)exit 1}' src/lock.c > "$work/locks.h"
awk '/^freeStuff\(opts \*opts\)/ {print "static void";p=1;n++} p {print} p&&/^}/ {p=0;exit} END{if(n!=1)exit 1}' src/resolve.c > "$work/free.h"
awk '/fprintf\(stderr, "Aborting\\n"\);/ {p=1;n++} p {print} p&&/longjmp\(cleanup_jmp, 1000\+1\)/ {exit} END{if(n!=1)exit 1}' src/resolve.c > "$work/abort.h"
awk '/proj_restoreAllCO\(0, opts->idDB, 0, 0\);/ {prev=$0; p=1; next} p&&/rc = WIFEXITED\(rc\)/ {print prev;print; emit=1;n++;next} emit {print} emit&&/longjmp\(cleanup_jmp, 1000\+rc\)/ {exit} p {p=0} END{if(n!=1)exit 1}' src/resolve.c > "$work/manual.h"
awk '/See how many csets we ported/ {p=1;n++} p&&/csets_in = file2Lines/ {exit} p&&!/See how many csets we ported|\*\// {print} END{if(n!=1)exit 1}' src/pull.c > "$work/port.h"
awk '/^mail_main\(int ac, char \*\*av\)/ {print "int";p=1;n++} p {print} p&&/^}/ {exit} END{if(n!=1)exit 1}' src/mail.c > "$work/mail.h"
cat > "$work/test.c" <<'C'
#define _GNU_SOURCE
#include <assert.h>
#include <setjmp.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/wait.h>
#include <unistd.h>
#define unless(x) if(!(x))
static unsigned live, unlinks, logs, dbs;
static int caught, unlock_fail, leave, acquire_fail, wake, backtick_fail;
static char *own(const char *s){char *p=strdup(s);assert(p);live++;return p;}
static void release(void *p){if(p){assert(live);live--;free(p);}}
static char *nested_rdlock(int ignored){assert(!ignored);return acquire_fail?NULL:own("ordinary read");}
static char *nested_wrlock(int ignored){assert(!ignored);return acquire_fail?NULL:own("ordinary write");}
static const char *nested_errmsg(void){return "controlled error";}
static int nested_unlock(int ignored,const char *id){assert(!ignored&&id&&live);unlinks++;return unlock_fail;}
static int nested_mine(int ignored,const char *id,int flag){assert(!ignored&&id&&live&&!flag);return 0;}
static int repository_rdlock(int p){assert(!p);return 0;}
static int repository_wrlock(int p){assert(!p);return 0;}
static int repository_rdunlock(int p,int q){assert(!p&&!q);return 0;}
static int repository_wrunlock(int p,int q){assert(!p&&!q);return 0;}
static int repository_mine(int p,char c){assert(!p&&(c=='r'||c=='w'));return 0;}
static int repository_lockers(int p){assert(!p);return 0;}
static void tcpHandshake(int a,int b){assert(a==1&&b==2);wake++;}
static int tcp_accept(int a){assert(a==2);return 3;}
static int closesocket(int fd){assert(fd==2||fd==3);return 0;}
static int controlled_chdir(const char *path){assert(!strcmp(path,"/"));return 0;}
static int controlled_write(int fd,const void *data,size_t n){assert(fd==3&&data&&n==1);return 1;}
static int controlled_sleep(int n){assert(n==500000);return 0;}
static char *controlled_getenv(const char *name){assert(!strcmp(name,"_BK_LEAVE_LOCKED"));return leave?"1":NULL;}
static int controlled_putenv(const char *value){assert(!strcmp(value,"_BK_LOCK_INTERACTIVE=1"));return 0;}
#define free release
#define exit(n) return(n)
#define chdir controlled_chdir
#define write controlled_write
#define usleep controlled_sleep
#define getenv controlled_getenv
#define putenv controlled_putenv
static int lock_fixture(int choice,int nested,int tcp){
    int nsock,c=0,rc,locked,lockclient=1;
    char *nlid=0;
    switch(choice){
#include "locks.h"
    }
    abort();
}
#undef exit
#undef chdir
#undef write
#undef usleep
#undef getenv
#undef putenv
#undef free
typedef struct {int id;} MDBM;
typedef struct {FILE *log;MDBM *idDB,*rootDB,*goneDB;} opts;
static MDBM *newdb(void){MDBM *d=malloc(sizeof(*d));assert(d);d->id=1;dbs++;return d;}
static void mdbm_close(MDBM *d){assert(d&&d->id==1&&dbs);d->id=0;dbs--;free(d);}
static int fclose_tracked(FILE *f){assert(f&&logs);logs--;return fclose(f);}
#define fclose fclose_tracked
#include "free.h"
#undef fclose
static jmp_buf cleanup_jmp;
static void proj_restoreAllCO(int p,MDBM *d,int tick,int flags){assert(!p&&d&&d->id==1&&!tick&&!flags);}
static void freeLines(char **v,void (*cleanup)(void *)){if(v){if(cleanup)cleanup(v[0]);release(v);}}
static void sccs_free(void *v){release(v);}
static void nested_free(void *v){release(v);}
#define free release
#define FREE(x) do {if(x){free(x);x=0;}}while(0)
static void abort_fixture(opts *opts){
    char *compCset=own("cset"),*compCset2=own("other"),*resync=own("resync"),*cwd=own("cwd");
    char **unresolved=NULL,**revs=NULL;
    void *s=own("sccs"),*n=own("nested");
    (void)compCset;(void)compCset2;(void)resync;(void)cwd;(void)unresolved;(void)revs;(void)s;(void)n;(void)opts;
#include "abort.h"
}
static void manual_fixture(opts *opts,int rc){
#include "manual.h"
}
#undef free
static char *backtick(const char *cmd,void *status){
    assert(!strcmp(cmd,"bk changes -Sr+ -nd'$if(:MERGE:){1}$else{0}'")&&!status);
    return backtick_fail?NULL:own("12");
}
#define free release
static int port_fixture(int expect){
    int merged=0,rc=0;char *merges;
    (void)merges;
    do{
#include "port.h"
    }while(0);
    assert((backtick_fail&&rc==1)||(!backtick_fail&&merged==expect&&rc==0));return rc;
}
#undef free
/* An inert mail entry point: only argument ownership, never sending mail. */
#define CONFIG_MAIL_PROXY 1
static unsigned mail_calls, mail_allocs;
static int configured_proxy, mail_result;
static char *config_str(int p,int key){assert(!p&&key==CONFIG_MAIL_PROXY);return configured_proxy?"configured":NULL;}
static int mail_getopt(int ac,char **av,const char *options,int extra){assert(!strcmp(options,"s:u:")&&!extra);return getopt(ac,av,options);}
static char **mail_addLine(char **v,char *s){
    size_t n=0;if(v){while(v[n])n++;}else live++;
    v=realloc(v,(n+2)*sizeof(*v));assert(v);v[n]=s;v[n+1]=NULL;mail_allocs++;return v;
}
static void mail_freeLines(char **v,void (*cleanup)(void *)){if(v){for(size_t i=0;v[i];i++)cleanup(v[i]);release(v);}}
static int bkmail(char *url,char **to,char *subject,char *file){
    assert(!strcmp(url,configured_proxy?"configured":"explicit"));
    assert(!strcmp(to[0],"a@example.invalid")&&!strcmp(to[1],"b@example.invalid")&&!to[2]);
    assert(!strcmp(subject,"no subject")&&!strcmp(file,"-"));mail_calls++;return mail_result;
}
#define getopt mail_getopt
#define addLine mail_addLine
#define freeLines mail_freeLines
#define strdup own
#define free release
#define usage() abort()
#define bk_badArg(c,av) abort()
#include "mail.h"
#undef bk_badArg
#undef usage
#undef free
#undef strdup
#undef freeLines
#undef addLine
#undef getopt
static void mail_tests(void){
    char *missing[]={"mail","a@example.invalid","b@example.invalid",NULL};
    char *explicit[]={"mail","-u","explicit","a@example.invalid","b@example.invalid",NULL};
    configured_proxy=0;mail_calls=mail_allocs=0;optind=1;
    assert(mail_main(3,missing)==1&&!mail_calls&&!mail_allocs&&!live);
    for(mail_result=0;mail_result<2;mail_result++){
        optind=1;assert(mail_main(5,explicit)==mail_result&&!live);
        configured_proxy=1;optind=1;assert(mail_main(3,missing)==mail_result&&!live);
        configured_proxy=0;
    }
    assert(mail_calls==4&&mail_allocs==8);
}
static opts state;
static void setup_dbs(void){memset(&state,0,sizeof(state));state.idDB=newdb();state.rootDB=newdb();state.goneDB=newdb();state.log=tmpfile();assert(state.log);logs++;}
static void resolve_tests(void){
    setup_dbs();int rc=setjmp(cleanup_jmp);
    if(!rc)abort_fixture(&state);
    assert(rc==1001&&!dbs&&!logs&&!live);
    setup_dbs();rc=setjmp(cleanup_jmp);
    if(!rc)manual_fixture(&state,2<<8);
    assert(rc==1002&&!dbs&&!logs&&!live);
}
int main(void){
    for(unsigned i=0;i<64;i++){
        for(const char *c="rRwW";*c;c++){
            for(int tcp=0;tcp<=2;tcp+=2){
                for(caught=0;caught<=1;caught++){
                    leave=0;unlock_fail=0;acquire_fail=0;unlinks=0;
                    assert(lock_fixture(*c,1,tcp)==0&&!live);
                    unlock_fail=1;
                    int result=lock_fixture(*c,1,tcp);assert(result==((tcp||caught||*c=='w')?1:0)&&!live);
                    leave=1;unlock_fail=0;assert(lock_fixture(*c,1,tcp)==0&&!live);
                }
            }
        }
        caught=0;leave=0;unlock_fail=0;acquire_fail=0;
        assert(lock_fixture('r',0,0)==0&&!live);
        assert(lock_fixture('w',0,0)==0&&!live);
        acquire_fail=1;
        for(const char *c="rRwW";*c;c++)assert(lock_fixture(*c,1,0)==1&&!live);
        acquire_fail=0;
        resolve_tests();
        mail_tests();
        backtick_fail=0;assert(port_fixture(12)==0&&!live);
        backtick_fail=1;assert(port_fixture(12)==1&&!live);
    }
    puts("PASS: actual lock identifiers, direct resolve exits, port merge-count and mail recipient ownership");
    return 0;
}
C
case ${CLI_EXIT_SANITIZE:-0} in
 0) set --;; 1) set -- -fsanitize=undefined -fno-sanitize-recover=all;;
 2) set -- -fsanitize=address,undefined -fno-sanitize-recover=all;; *) exit 2;;
esac
"${CC:-cc}" -std=gnu99 -O2 -Wall -Wextra -Werror "$@" "$work/test.c" -o "$work/test"
"$work/test" >/dev/null 2>"$work/diag" || { tail -20 "$work/diag" >&2; exit 1; }
echo 'PASS: actual lock identifiers, direct resolve exits, port merge-count and mail recipient ownership'
