#!/bin/sh
# Actual cleanup fragments using inert local ownership, not actual daemon I/O.
set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
trap 'exit 1' HUP INT TERM
awk '/^out:[[:space:]]*freeLines\(ports, free\);/ {p=1;$0="freeLines(ports, free);"} p {print} p && /return \(fd\);/ {exit}' src/unique.c > "$work/uniq.h"
awk '/^out:[[:space:]]*unless \(tcpsock < 0\)/ {p=1;$0="unless (tcpsock < 0) closesocket(tcpsock);"} p {print} p && /return \(rc\);/ {exit}' src/info.c > "$work/info.h"
awk '/The saved arguments are only used by nested_each/ {p=1;next} p && /cmdlog_lock/ {exit} p {print}' src/commit.c > "$work/commit.h"
awk '/loadConfig\(\) is only used above/ {p=1;next} p && /if \(in_prod\)/ {exit} p {print}' src/setup.c > "$work/setup.h"
for h in uniq info commit setup; do test -s "$work/$h.h"; done
cat > "$work/test.c" <<'C'
#define _GNU_SOURCE
#include <assert.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#define unless(x) if(!(x))
static unsigned live,closed;
static void *own(size_t n){void *p=calloc(1,n);assert(p);live++;return p;}
static void release(void *p){if(p){assert(live);live--;free(p);}}
static char **lines(void){char **v=own(4*sizeof(*v));v[1]=own(8);v[2]=own(8);return v;}
static void freeLines(char **v,void (*f)(void *)){if(v){for(int i=1;v[i];i++)f(v[i]);release(v);}}
static void closesocket(int fd){assert(fd==3||fd==4);closed++;}
static void mdbm_close(void *p){assert(p);release(p);}
static void hash_free(void *p){assert(p);release(p);}
#define free release
static int uniq_test(int fd,int present){
    char **ports=present?lines():NULL;char *t=own(8),*portfile=own(8);
#include "uniq.h"
}
static int info_test(int rc,int active){
    int tcpsock=active?3:-1,udpsock=active?4:-1;char *portfile=own(8),*lockfile=own(8);
    struct {char *dir;int uniq_daemon;void *db;} opts={own(8),active,active?own(8):NULL};
#include "info.h"
}
static void commit_test(int present){
    char **nav=present?lines():NULL;
#include "commit.h"
    assert(!nav&&!live);
}
static void setup_test(void){
    void *m=own(8);
#include "setup.h"
    assert(!m&&!live);
}
int main(void){
    for(int i=0;i<64;i++){
        assert(uniq_test(3,1)==3&&!live);
        assert(uniq_test(-1,1)==-1&&!live);
        assert(uniq_test(-1,0)==-1&&!live);
        unsigned prev=closed;
        assert(info_test(0,1)==0&&!live&&closed==prev+2);
        assert(info_test(1,0)==1&&!live&&closed==prev+2);
        commit_test(1);commit_test(0);setup_test();
    }
    puts("PASS: actual uniqdb list, info exit, commit arguments and setup config ownership");
}
C
case "${MASTER_EXIT_SANITIZE:-0}" in
  0) set --;;
  1) set -- -fsanitize=undefined -fno-sanitize-recover=all;;
  2) set -- -fsanitize=address,undefined -fno-sanitize-recover=all -fno-omit-frame-pointer;;
  *) exit 2;;
esac
"${CC:-cc}" -std=gnu99 -O2 -g -D_FORTIFY_SOURCE=2 -Wall -Wextra -Werror "$@" "$work/test.c" -o "$work/test"
"$work/test"
