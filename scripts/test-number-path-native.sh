#!/bin/sh
# Ordinary path/revision/date semantics on the actual production functions.
set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
trap 'exit 1' HUP INT TERM
awk '/^basenm\(char \*s\)/ {print "static char *"; emit=1; found++} emit {print} emit && /^}/ {emit=0} END {if(found!=1)exit 1}' src/libc/utils/cleanpath.c >"$work/base.h"
awk '/^scanrev\(char \*s, ser_t \*a, ser_t \*b, ser_t \*c, ser_t \*d\)/ {print "static int"; emit=1; found++} emit {print} emit && /^}/ {emit=0} END {if(found!=1)exit 1}' src/slib.c >"$work/rev.h"
# Extract the original decimal helpers too, so checking an older scanner
# exercises its actual implementation rather than a stand-in.
awk '/^atoi\(const u8 \*s\)/ {print "static inline int"; emit=1; found++} emit {print} emit && /^}/ {emit=0} END {if(found!=1)exit 1}' src/slib.c >"$work/atoi.h"
awk '/^atoi_p\(char \*\*sp\)/ {print "static inline int"; emit=1; found++} emit {print} emit && /^}/ {emit=0} END {if(found!=1)exit 1}' src/slib.c >"$work/atoi-p.h"
cat >"$work/test.c" <<'C'
#include <assert.h>
#include <limits.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <ctype.h>
typedef uint32_t ser_t;
typedef uint8_t u8;
#define atoi bk_atoi
#include "atoi.h"
#include "atoi-p.h"
#include "base.h"
#include "rev.h"
int main(void){
    char empty[1]={0}, path[]="ordinary/dir/file", trailing[]="ordinary/", root[]="/", plain[]="file";
    assert(basenm(empty)==empty);
    assert(!strcmp(basenm(path),"file")&&basenm(path)==path+13);
    assert(basenm(trailing)==trailing+strlen(trailing)&&!*basenm(trailing));
    assert(basenm(root)==root+1&&!*basenm(root));
    assert(basenm(plain)==plain);
    ser_t a=0,b=0,c=0,d=0;
    assert(scanrev("1.2.3.4",&a,&b,&c,&d)==4&&a==1&&b==2&&c==3&&d==4);
    assert(scanrev("65535",&a,&b,&c,&d)==1&&a==65535);
    assert(scanrev("12.34",&a,&b,&c,&d)==2&&a==12&&b==34);
    ser_t x=17;
    assert(scanrev("1.2.3.4",&x,&x,&x,&x)==4&&x==4);
    /* Plain long numeric dates are not revisions. No arithmetic wrap or
     * partial revision publication may occur in date disambiguation. */
    assert(scanrev("20270101000000",&x,&x,&x,&x)==0&&x==4);
    assert(scanrev("180130174500",&x,&x,&x,&x)==0&&x==4);
    char max[32];snprintf(max,sizeof(max),"%d",INT_MAX);
    assert(scanrev(max,&a,&b,&c,&d)==1&&a==(ser_t)INT_MAX);
    a=1;b=2;c=3;d=4;
    assert(scanrev("1.2.3.4.5",&a,&b,&c,&d)==0&&a==1&&b==2&&c==3&&d==4);
    assert(scanrev("1.2.invalid",&a,&b,&c,&d)==0&&a==1&&b==2&&c==3&&d==4);
    puts("PASS: actual empty basename and ordinary revision/date parsing");
    return 0;
}
C
case ${NUMBER_PATH_SANITIZE:-0} in
 0) set --;;
 1) set -- -fsanitize=undefined -fno-sanitize-recover=all;;
 2) set -- -fsanitize=address,undefined -fno-sanitize-recover=all;;
 *) exit 2;;
esac
"${CC:-cc}" -std=gnu99 -O2 -Wall -Wextra -Werror "$@" "$work/test.c" -o "$work/test"
"$work/test"
