#!/bin/sh
# Exercise the actual -G option and output-directory selection snippets.
set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
trap 'exit 1' HUP INT TERM
source_file=${GET_OUTPUT_SOURCE:-src/get.c}
awk '/int[ \t]+Gname = 0;/ {emit=1} /char[ \t]+realname\[MAXPATH\]/ {emit=0; found++} emit {print} END {if(found!=1) exit 1}' "$source_file" > "$work/decl.h"
awk '/case '\''G'\'':/ {emit=1; found++} emit && /break;/ {emit=0} emit && !/case '\''G'\'':/ {print} END {if(found!=1) exit 1}' "$source_file" > "$work/opt.h"
awk '/if \(Gname && isdir\(Gout\)\)/ {emit=1; found++} emit {print} emit && /^\t}/ {emit=0} END {if(found!=1) exit 1}' "$source_file" > "$work/dir.h"
cat > "$work/fixture.c" <<'C'
#define _GNU_SOURCE
#include <assert.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#define MAXPATH 1024
static unsigned live;
static int dirs;
static int isdir(const char *text) { return dirs && strcmp(text, "filename") != 0; }
static __attribute__((unused)) char *tracked_strdup(const char *s) {
    char *p = strdup(s); assert(p); ++live; return p;
}
#define strdup tracked_strdup
static void check(char **options, size_t count, int directory) {
#include "decl.h"
    dirs=directory;
    for (size_t i=0; i<count; ++i) {
        char *optarg=options[i];
#include "opt.h"
    }
#include "dir.h"
    if (!count) { assert(!Gname && !gdir && !live); return; }
    char *last=options[count-1];
    if (directory) {
        assert(!strcmp(gdir,last) && !Gout[0]);
        /* The buffer is reused for every output file. */
        assert(snprintf(Gout,sizeof Gout,"%s/%s",gdir,"one")>0);
        assert(!strcmp(gdir,last));
        assert(snprintf(Gout,sizeof Gout,"%s/%s",gdir,"two")>0);
        assert(!strcmp(gdir,last));
        assert(!live && gdir==last);
    } else {
        assert(!gdir && !strcmp(Gout,last) && !live);
    }
}
int main(void) {
    char a[]="subdir", b[]="other directory", f[]="filename";
    char *one[]={a}, *repeat[]={a,b}, *file[]={f};
    for(unsigned i=0;i<64;++i) {
        check(NULL,0,0);
        check(one,1,1);
        check(repeat,2,1);
        check(file,1,0);
    }
    return 0;
}
C
case ${GET_OUTPUT_SANITIZE:-0} in
 0) set --;;
 1) set -- -fsanitize=undefined -fno-sanitize-recover=all;;
 2) set -- -fsanitize=address,undefined -fno-sanitize-recover=all;;
 *) exit 2;;
esac
"${CC:-cc}" -std=gnu99 -O2 -Wall -Wextra -Werror "$@" "$work/fixture.c" -o "$work/fixture"
"$work/fixture"
echo 'PASS: actual get -G option and directory ownership, repeated file output buffer reuse'
