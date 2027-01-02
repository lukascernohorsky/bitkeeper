#!/bin/sh
# Exercise the real mkdirp traversal, smartMkdir and setup error formatting
# with ordinary directories created under this test's private directory.
set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'chmod u+rwx "$work/blocked parent" 2>/dev/null || :; rm -rf "$work"' EXIT
trap 'exit 1' HUP INT TERM
awk '/^mkdirp\(char \*dir\)/ {p=1;print "int"} p {print} p&&/^}$/ {if(++m==2)exit} END{if(m!=2)exit 1}' src/libc/utils/mkdir.c > "$work/mkdirp.h"
# Extract explicitly by function boundary; includes the diagnostic wrapper.
sed -n '/^smartMkdir(char \*dir, mode_t mode)/,$p' src/libc/utils/smartrename.c | sed -n '1,/^}/p' > "$work/smart.h"
awk '/^\tif \(mkdirp_path\(package_path, &failed\)\)/{p=1;n++} p {print} p&&/^\t}/{m++;exit} END{if(n!=1||m!=1)exit 1}' src/setup.c > "$work/setup.h"
cat > "$work/test.c" <<'C'
#define _POSIX_C_SOURCE 200809L
#include <assert.h>
#include <errno.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#define unless(x) if(!(x))
static int isdir_follow(const char *p){struct stat st;return !stat(p,&st)&&S_ISDIR(st.st_mode);}
static int
#include "smart.h"
#define mkdir smartMkdir
int mkdirp_path(char *,size_t *);
#include "mkdirp.h"
#undef mkdir
static char *package_path,*original;
static void check_restore(void){assert(!strcmp(package_path,original));free(original);}
int main(int argc,char **argv){
 size_t failed=99;
 assert(argc==3);
 package_path=argv[2];original=strdup(package_path);assert(original);
 assert(!atexit(check_restore));
 if(!strcmp(argv[1],"setup")){
#include "setup.h"
  return 0;
 }
 int result=mkdirp_path(package_path,&failed),saved=errno;
 assert(!strcmp(package_path,original));
 if(!strcmp(argv[1],"success"))assert(!result&&!failed&&isdir_follow(package_path));
 else if(!strcmp(argv[1],"permission"))assert(result==-1&&saved==EACCES&&failed==strlen("blocked parent/new folder"));
 else if(!strcmp(argv[1],"file"))assert(result==-1&&(saved==ENOTDIR||saved==EEXIST)&&failed==strlen(package_path));
 else assert(0);
 return 0;
}
C
case ${SETUP_DIRECTORY_SANITIZE:-0} in
 0) set --;; 1) set -- -fsanitize=undefined -fno-sanitize-recover=all;; *) exit 2;;
esac
"${CC:-cc}" -std=gnu99 -Wall -Wextra -Werror -O2 "$@" "$work/test.c" -o "$work/test"
cd "$work"
mkdir 'existing parent' 'blocked parent'
./test success 'existing parent'
./test success 'new parent/new folder/child'
./test setup 'new parent/new folder/child'
./test setup 'new parent/another folder/child'
test -d 'new parent/another folder/child'
touch 'plain file'
./test file 'plain file/child'
if ./test setup 'plain file/child' 2>err; then exit 1; fi
grep -Fq "setup: cannot create directory 'plain file/child':" err
# Unprivileged test run validates an ordinary read-only parent. Privileged
# environments may legitimately create despite mode bits; don't claim EACCES.
chmod 555 'blocked parent'
if mkdir 'blocked parent/probe' 2>/dev/null; then
 rmdir 'blocked parent/probe'
 echo 'NOTE: permission case skipped: current identity can create in mode 0555'
else
 ./test permission 'blocked parent/new folder/child'
 if ./test setup 'blocked parent/new folder/child' 2>err; then exit 1; fi
 grep -Fq "setup: cannot create directory 'blocked parent/new folder' for repository 'blocked parent/new folder/child':" err
 test ! -e 'blocked parent/new folder'
fi
echo 'PASS: actual mkdirp traversal and setup directory diagnostics'
