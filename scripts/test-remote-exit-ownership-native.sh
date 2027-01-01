#!/bin/sh
# Compile the production ownership paths with no actual transport connection.
set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
trap 'exit 1' HUP INT TERM
awk '/if \(bkd_connect\(r, \(opts & REMOTE_BKDERRS\)/ {p=1;n++} p {print} p&&/u = remote_unparse\(r\);/ {exit} END {if(n!=1)exit 1}' src/remote.c > "$work/connect.h"
awk '/^out:[[:space:]]*if \(zin\) fclose\(zin\);/ {p=1;n++;sub(/^out:/,"")} p {print} p&&/return \(i\);/ {exit} END {if(n!=1)exit 1}' src/remote.c > "$work/out.h"
for file in connect out; do test -s "$work/$file.h"; done
cat > "$work/test.c" <<'C'
#include <assert.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#define REMOTE_BKDERRS 1
#define SILENT 2
typedef struct {int connected;} remote;
static int fails, live, waits, disconnects;
static void *own(size_t sz){void *p=calloc(1,sz);assert(p);live++;return p;}
static void release(void *p){if(p){assert(live>0);live--;free(p);}}
static int bkd_connect(remote *r,int flags){assert(flags==0||flags==SILENT);r->connected=!fails;return fails;}
static char *remote_unparse(remote *r){assert(r->connected);return own(16);}
static void remote_free(remote *r){assert(!r->connected);release(r);}
static void wait_eof(remote *r,int ignored){assert(r->connected&&!ignored);waits++;}
static void disconnect(remote *r){assert(r->connected);r->connected=0;disconnects++;}
#define free release
static int test_path(int failed,int opts,int code,int compressed){
    remote *r=own(sizeof(*r));
    char *u=0;
    int i=code;
    FILE *zin=0;
    fails=failed;
#include "connect.h"
    if(compressed){zin=tmpfile();assert(zin);}
#include "out.h"
}
int main(void){
    for(int i=0;i<64;i++){
      int prior=waits;
      assert(test_path(1,0,0,0)==(1<<3)&&!live&&waits==prior);
      assert(test_path(0,REMOTE_BKDERRS,7,0)==7&&!live&&waits==prior+1);
      assert(test_path(0,0,1,1)==1&&!live&&waits==prior+2&&waits==disconnects);
    }
    puts("PASS: actual remote ownership on refused connection and all completed command exits");
}
C
case "${REMOTE_EXIT_SANITIZE:-0}" in
  0) set --;;
  1) set -- -fsanitize=undefined -fno-sanitize-recover=all;;
  2) set -- -fsanitize=address,undefined -fno-sanitize-recover=all -fno-omit-frame-pointer;;
  *) exit 2;;
esac
"${CC:-cc}" -std=gnu99 -O2 -g -D_FORTIFY_SOURCE=2 -Wall -Wextra -Werror "$@" "$work/test.c" -o "$work/test"
"$work/test"
