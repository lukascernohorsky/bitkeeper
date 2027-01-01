#!/bin/sh
# Exercise real path routines with ordinary temporary repository paths.
set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
trap 'exit 1' HUP INT TERM
awk '/^sccs_filetype\(/ { print "int"; emit=1; found++ } /^sccs2name\(/ { print "char *"; emit=1; found++ } /^mksccsdir\(/ { print "static void"; emit=1; found++ } /^name2sccs\(/ { print "char *"; emit=1; found++ } emit {print} emit && /^}/ {emit=0} END {if(found!=4)exit 1}' src/slib.c >"$work/paths.h"
awk '/^getxfile\(/ {print "static char *"; emit=1; found++} /^xfile_exists\(/ {print "int"; emit=1; found++} emit {print} emit && /^}/ {emit=0} END {if(found!=2)exit 1}' src/xfile.c >"$work/xfile.h"
cat >"$work/test.c" <<'C'
#define _GNU_SOURCE
#include <assert.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <unistd.h>
#define unless(x) if(!(x))
#define strneq(a,b,n) (!strncmp((a),(b),(n)))
#define pathneq(a,b,n) strneq(a,b,n)
#define BK_FS '|'
static const char *prog="path-test";
static int exists(const char *p) { return access(p,F_OK)==0; }
#include "paths.h"
#include "xfile.h"
static void touch(const char *path, mode_t mode) {
    FILE *f=fopen(path,"w");assert(f);assert(!fclose(f));assert(!chmod(path,mode));
}
static void check(char *g, char *s, char *p) {
    char *converted=name2sccs(g);assert(!strcmp(converted,s));
    assert(sccs_filetype(converted)=='s');
    char *back=sccs2name(converted);assert(!strcmp(back,g));free(back);
    mksccsdir(converted);free(converted);
    touch(g,0600);
    assert(xfile_exists(g,'p'));assert(xfile_exists(s,'p'));assert(!xfile_exists(g,'P'));
    assert(!chmod(g,0400));assert(!xfile_exists(g,'p'));assert(!xfile_exists(s,'p'));
    touch(p,0600);assert(xfile_exists(g,'p'));assert(xfile_exists(s,'p'));
    assert(xfile_exists(g,'P'));assert(!unlink(p));assert(!unlink(g));
}
int main(int argc,char **argv) {
    assert(argc==2 && !chdir(argv[1]));
    assert(!mkdir("a",0700));assert(!mkdir("subdir",0700));
    assert(!mkdir("subdir/nested",0700));
    for(unsigned n=0;n<16;n++) {
        check("file","SCCS/s.file","SCCS/p.file");
        check("a/file","a/SCCS/s.file","a/SCCS/p.file");
        check("subdir/file","subdir/SCCS/s.file","subdir/SCCS/p.file");
        check("subdir/nested/my file","subdir/nested/SCCS/s.my file","subdir/nested/SCCS/p.my file");
    }
    puts("PASS: actual SCCS path conversions and inferred/physical pfile checks");
    return 0;
}
C
case ${XFILE_PATH_SANITIZE:-0} in
 0) set --;;
 1) set -- -fsanitize=undefined -fno-sanitize-recover=all;;
 2) set -- -fsanitize=address,undefined -fno-sanitize-recover=all;;
 *) exit 2;;
esac
"${CC:-cc}" -std=gnu99 -O2 -Wall -Wextra -Werror "$@" "$work/test.c" -o "$work/test"
mkdir "$work/repo"
"$work/test" "$work/repo"
