#!/bin/sh
# Validate the actual two short ownership paths without external processes.
set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
trap 'exit 1' HUP INT TERM
awk '/cmd = aprintf\("bk changes -SBv/ {p=1;n++} p{print} p&&/assert\(f\);/{p=0;exit} END{if(n!=1)exit 1}' src/bkd_bam.c > "$work/bam.h"
awk '/buf = strdup\(proj_cwd\(\)\);/ {p=1;n++} p{print} p&&/rstate->graphDB = mdbm_mem\(\);/{p=0;exit} END{if(n!=1)exit 1}' src/changes.c > "$work/changes.h"
cat > "$work/test.c" <<'C'
#define _GNU_SOURCE
#include <assert.h>
#include <stdarg.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#define unless(x) if(!(x))
static unsigned live, calls;
static char *owned(const char *s){char *p=strdup(s);assert(p);++live;return p;}
static char *aprintf(const char *fmt,...){char *p=NULL;va_list ap;va_start(ap,fmt);assert(vasprintf(&p,fmt,ap)>0);va_end(ap);++live;return p;}
static FILE *mock_popen(const char *s,const char *m){assert(s&&*s&&!strcmp(m,"r"));calls++;return stdout;}
static void release(void *p){assert(p&&live);--live;free(p);}
static const char *proj_cwd(void){return "fixture-home";}
static const char *proj_root(void *p){assert(p);return "fixture-component";}
static int mock_chdir(const char *s){assert(!strcmp(s,"fixture-home")||!strcmp(s,"fixture-component"));calls++;return 0;}
static void *loadDB(int a,int b,int c){(void)a;(void)b;(void)c;return (void *)1;}
static void *mdbm_mem(void){return (void *)1;}
#define popen mock_popen
#define chdir mock_chdir
#define strdup owned
#define free release
static void bam(int ret){char *range="fixture",*cmd;FILE *f;
#include "bam.h"
}
static void changes(void){enum{IDCACHE,GONE,DB_IDCACHE,DB_GONE};struct {void *idDB,*goneDB,*graphDB;} state={0},*rstate=&state;struct {void *proj;} s={(void *)1},*sc=&s;char *buf;
#include "changes.h"
}
#undef free
int main(void){for(int i=0;i<64;i++){bam(1);bam(2);changes();assert(live==0);}assert(calls==256);puts("PASS: actual BAM command and component working-directory ownership (64 cycles)");}
C
case "${SHELL_REPO_UBSAN:-0}" in 0) set --;; 1) set -- -fsanitize=undefined -fno-sanitize-recover=all;; *) exit 2;; esac
"${CC:-cc}" -std=c11 -O2 -Wall -Wextra -Werror "$@" "$work/test.c" -o "$work/test"
"$work/test"
