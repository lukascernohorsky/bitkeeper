#!/bin/sh
# Actual uniqdb warning/retry bodies, inert lock fixtures; never touch a lock.
set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
trap 'exit 1' HUP INT TERM
for name in uniqdb_lock_warning uniqdb_lock; do
    awk -v name="$name" '$0 ~ "^" name "\\(" {print (name=="uniqdb_lock_warning" ? "static void" : "static int");p=1;n++} p {print} p&&/^}/ {exit} END{if(n!=1)exit 1}' src/info.c > "$work/$name.h"
done
cat > "$work/fixture.c" <<'C'
#define _POSIX_C_SOURCE 200809L
#include <assert.h>
#include <stdarg.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/types.h>
#include <time.h>
#include <unistd.h>
#define streq(a,b) (!strcmp(a,b))
typedef struct {int fixture; } Opts;
static unsigned live, warnings, probes, attempts, acquired_at;
static pid_t owner_pid, probe_result;
static int read_fail;
static char *hostname, *owner_host;
static char note[1024];
static char *copy(const char *s){char *p=strdup(s);assert(p);live++;return p;}
static void release(void *p){if(p){assert(live);live--;free(p);}}
static char *sccs_realhost(void){return hostname;}
static int isLocalHost(char *s){return s&&(!strcmp(s,"localhost")||!strcmp(s,"localhost.localdomain")||!strncmp(s,"127.",4));}
static int sccs_readlockf(char *lock,pid_t *pid,char **host,time_t *t){assert(streq(lock,"fixture.lock"));if(read_fail)return -1;*pid=owner_pid;*host=owner_host?copy(owner_host):NULL;*t=1;return 0;}
static pid_t findpid(pid_t pid){assert(pid>0&&pid==owner_pid);probes++;return probe_result;}
static void startsock_printf(Opts *opts,const char *fmt,...){assert(opts->fixture==1);va_list ap;va_start(ap,fmt);int rc=vsnprintf(note,sizeof(note),fmt,ap);va_end(ap);assert(rc>0&&rc<(int)sizeof(note));warnings++;assert(!strncmp(note,"WARNING-waiting for lock fixture.lock",strlen("WARNING-waiting for lock fixture.lock")));}
static char *uniqdb_lock_path(void){return copy("fixture.lock");}
static void mkdirf(char *p){assert(streq(p,"fixture.lock"));}
static int sccs_lockfile(char *p,int timeout,int quiet){assert(streq(p,"fixture.lock")&&quiet==1&&attempts<3);assert(timeout==(5<<attempts));attempts++;return attempts==acquired_at?0:-1;}
#define free release
#include "uniqdb_lock_warning.h"
#include "uniqdb_lock.h"
#undef free
static void check(Opts *o,char *current,char *recorded,pid_t pid,pid_t result,int fail,unsigned expected_probes,const char *detail){hostname=current;owner_host=recorded;owner_pid=pid;probe_result=result;read_fail=fail;probes=warnings=0;uniqdb_lock_warning(o,"fixture.lock");assert(warnings==1&&probes==expected_probes&&!live&&strstr(note,detail));assert(strstr(note,current));if(recorded&&!fail&&*recorded)assert(strstr(note,recorded));}
int main(void){
 Opts o={1};
 for(unsigned i=0;i<64;i++){
  check(&o,"host.example.invalid","host",42,0,0,0,"recorded hostname differs; local PID cannot identify owner");
  check(&o,"host","host.example.invalid",42,42,0,0,"recorded hostname differs");
  check(&o,"host.example.invalid","host.other.invalid",42,0,0,0,"recorded hostname differs");
  check(&o,"host.example.invalid","localhost",42,0,0,0,"ambiguous loopback hostname");
  check(&o,"127.0.0.1","127.0.0.1",42,0,0,0,"ambiguous loopback hostname");
  check(&o,"host.example.invalid",NULL,42,0,1,0,"owner record unavailable");
  check(&o,"host.example.invalid","",42,0,0,0,"owner record unavailable");
  check(&o,"host.example.invalid","host.example.invalid",0,0,0,0,"invalid owner PID");
  check(&o,"host.example.invalid","host.example.invalid",42,42,0,1,"local PID is present");
  check(&o,"host.example.invalid","host.example.invalid",42,0,0,1,"local PID is absent");
  check(&o,"host.example.invalid","host.example.invalid",42,-1,0,1,"local PID status unknown");
  owner_host="host";hostname="host.example.invalid";read_fail=0;owner_pid=42;
  for(acquired_at=0;acquired_at<=3;acquired_at++){
   attempts=warnings=probes=0;assert(uniqdb_lock(&o)==(acquired_at?0:-1));assert(attempts==(acquired_at?acquired_at:3));assert(warnings==(acquired_at?acquired_at-1:3));assert(!live&&!probes);if(warnings)assert(strstr(note,"recorded hostname differs"));
  }
 }
 return 0;
}
C
case ${UNIQDB_DIAG_SANITIZE:-0} in
 0) set --;; 1) set -- -fsanitize=undefined -fno-sanitize-recover=all;;
 2) set -- -fsanitize=address,undefined -fno-sanitize-recover=all;; *) exit 2;;
esac
"${CC:-cc}" -std=gnu99 -O2 -Wall -Wextra -Werror "$@" "$work/fixture.c" -o "$work/fixture"
"$work/fixture"
echo 'PASS: actual uniqdb warning host/PID distinction and unchanged retry schedule'
