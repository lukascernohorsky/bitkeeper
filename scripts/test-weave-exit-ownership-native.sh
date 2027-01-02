#!/bin/sh
# Actual last-use cleanup of ordinary temporary revision weave data.
set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
trap 'exit 1' HUP INT TERM
awk '/^fastCsetWeave\(/ {p=1} p&&/weave_set\(s, w->d, w->keys\);/ {q=1;next} q&&/^\t}/ {if(!close_seen){close_seen=1;next}} q&&close_seen{print} q&&/hash_free\(h\);/{exit}' src/cweave.c > "$work/actual.h"
# Keep the real per-row cleanup separate from the final container cleanup.
awk '/^fastCsetWeave\(/ {p=1} p&&/weave_set\(s, w->d, w->keys\);/ {q=1;next} q&&/^\t}/ {exit} q{print}' src/cweave.c > "$work/row.h"
test -s "$work/actual.h";test -s "$work/row.h"
cat > "$work/test.c" <<'C'
#include <assert.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
static unsigned live;
static void *own(size_t n){void *p=calloc(1,n);assert(p);live++;return p;}
static void release(void *p){if(p){assert(live);live--;free(p);}}
static char **lines(void){char **v=own(4*sizeof(*v));v[1]=own(8);v[2]=own(8);return v;}
static void freeLines(char **v,void (*f)(void *)){if(v){for(int i=1;v[i];i++)f(v[i]);release(v);}}
static void hash_free(void *p){release(p);}
#define free release
static void fixture(int partial){
    struct row {char **keys;} *weave=own(3*sizeof(*weave)),*w;
    char **keys=partial?lines():NULL;void *h=own(1);(void)keys;
    weave[1].keys=lines();weave[2].keys=lines();
    for(w=weave+1;w<=weave+2;w++){
#include "row.h"
    }
#include "actual.h"
    assert(!live);
}
int main(void){
    for(int i=0;i<64;i++){fixture(0);fixture(1);}
    puts("PASS: actual weave row, pending keys and container ownership (128 repetitions)");
}
C
case "${WEAVE_EXIT_SANITIZE:-0}" in
  0) set --;;
  1) set -- -fsanitize=undefined -fno-sanitize-recover=all;;
  2) set -- -fsanitize=address,undefined -fno-sanitize-recover=all -fno-omit-frame-pointer;;
  *) exit 2;;
esac
"${CC:-cc}" -std=gnu99 -O2 -Wall -Wextra -Werror "$@" "$work/test.c" -o "$work/test"
"$work/test"
