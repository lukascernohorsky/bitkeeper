#!/bin/sh
# Compile the production Unix interpreter selector and raw dispatch against inert
# local executables. No X display, native Tcl/Tk installation, or network needed.
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' 0
trap 'exit 1' HUP INT TERM
cp "$root/src/tclsh.c" "$tmp/selector.c"
mkdir "$tmp/path"
cat > "$tmp/system.h" <<'H'
#define _POSIX_C_SOURCE 200809L
#define _XOPEN_SOURCE 700
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <sys/types.h>
#include <sys/wait.h>
#define unless(x) if (!(x))
#define _P_NOWAIT 1
extern int spawn_tcl;
char *which(const char *);
pid_t spawnvp(int, const char *, char **);
H
: > "$tmp/sccs.h"
cat > "$tmp/harness.c" <<'C'
#include "system.h"
int spawn_tcl;
int tclsh_main(int, char **);
int wish_main(int, char **);
char *
which(const char *name)
{
    const char *path = getenv("PATH");
    char *result = malloc(strlen(path) + strlen(name) + 2);
    if (!result) exit(99);
    sprintf(result, "%s/%s", path, name);
    if (access(result, X_OK) == 0) return result;
    free(result);
    return NULL;
}
pid_t
spawnvp(int mode, const char *cmd, char **av)
{
    pid_t pid;
    if (mode != _P_NOWAIT || !spawn_tcl) exit(99);
    pid = fork();
    if (pid == 0) {
        execv(cmd, av);
        _exit(126);
    }
    return pid;
}
int
main(int ac, char **av)
{
    int ret;
    if (ac < 2) return 99;
    if (!strcmp(av[1], "wish")) ret = wish_main(ac-1, av+1);
    else ret = tclsh_main(ac-1, av+1);
    if (spawn_tcl || (strcmp(av[1], "wish") && strcmp(av[1], "tclsh"))) return 99;
    return ret;
}
C
cat > "$tmp/fixture" <<'SH'
#!/bin/sh
printf '%s|%s|%s' "${0##*/}" "${BK_GUI:-}" "$#"
for arg do printf '|<%s>' "$arg"; done
printf '\n'
exit "${FIXTURE_EXIT:-0}"
SH
for name in wish wish8.6 wish9.1 tclsh tclsh8.6 tclsh9.1 override; do
    cp "$tmp/fixture" "$tmp/path/$name"
    chmod +x "$tmp/path/$name"
done
compile() {
    "${CC:-cc}" -std=c99 -Wall -Wextra -Werror -I"$tmp" "$@" \
        "$tmp/selector.c" "$tmp/harness.c" -o "$tmp/probe"
}
# Never rely on assignments preceding shell functions reaching a child
# process; FreeBSD sh differs from other common sh implementations.
# Start every probe from the same controlled environment.
probe() {
    env -u BK_TCLSH -u BK_WISH -u BK_GUI -u FIXTURE_EXIT PATH="$tmp/path" "$tmp/probe" "$@"
}
fail() { printf '%s\n' "Interpreter fixture failed: $*" >&2; exit 1; }
expect_output() {
    label=$1
    expected=$2
    shift 2
    if actual=$("$@"); then :; else
        status=$?
        fail "$label: exit $status (expected 0); output [$actual]"
    fi
    [ "$actual" = "$expected" ] || fail "$label: expected [$expected], got [$actual]"
}
for series in 8.6 9.1; do
    compile "-DBK_TCLSH_DEFAULT=\"tclsh$series\"" "-DBK_WISH_DEFAULT=\"wish$series\""
    expect_output "$series raw Wish argv" "wish$series|YES|3|<two words>|<>|<--help>" probe wish 'two words' '' --help
    expect_output "$series raw Tcl argv" "tclsh$series||2|<two words>|<>" probe tclsh 'two words' ''
    expect_output "$series Wish override" 'override|YES|1|<a b>' \
        env -u BK_GUI -u BK_TCLSH -u FIXTURE_EXIT PATH="$tmp/path" BK_WISH="$tmp/path/override" "$tmp/probe" wish 'a b'
    expect_output "$series Tcl override" 'override||1|<a b>' \
        env -u BK_GUI -u BK_WISH -u FIXTURE_EXIT PATH="$tmp/path" BK_TCLSH="$tmp/path/override" "$tmp/probe" tclsh 'a b'
    status=0
    env -u BK_TCLSH -u BK_WISH -u BK_GUI PATH="$tmp/path" FIXTURE_EXIT=37 "$tmp/probe" wish > "$tmp/exit-output" 2>&1 || status=$?
    [ "$status" -eq 37 ] || fail "$series Wish exit propagation: expected 37, got $status; output [$(cat "$tmp/exit-output")]"
    for cmd in wish tclsh; do
        mv "$tmp/path/$cmd$series" "$tmp/missing"
        status=0
        probe "$cmd" > "$tmp/rejected" 2>&1 || status=$?
        [ "$status" -eq 126 ] || fail "$series missing $cmd: expected 126, got $status; output [$(cat "$tmp/rejected")]"
        grep -q 'Cannot find configured' "$tmp/rejected" || fail "$series missing $cmd: unexpected diagnostic [$(cat "$tmp/rejected")]"
        mv "$tmp/missing" "$tmp/path/$cmd$series"
    done
    printf '%s\n' "PASS: $series exact configured selection, raw argv, overrides, exit 37 and missing runtime"
done
# Generic, unconfigured development builds retain their original search order.
compile
expect_output 'generic Wish' 'wish|YES|0' probe wish
expect_output 'generic Tcl' 'tclsh||0' probe tclsh
rm "$tmp/path/wish" "$tmp/path/tclsh"
expect_output 'generic Wish fallback' 'wish9.1|YES|0' probe wish
expect_output 'generic Tcl fallback' 'tclsh9.1||0' probe tclsh
echo 'PASS: configured Tcl/Tk series, raw argv, exit, override, missing runtime and generic fallback'
