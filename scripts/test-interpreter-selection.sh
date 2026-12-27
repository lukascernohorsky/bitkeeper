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
probe() {
    env -u BK_TCLSH -u BK_WISH -u BK_GUI PATH="$tmp/path" "$tmp/probe" "$@"
}
for series in 8.6 9.1; do
    compile "-DBK_TCLSH_DEFAULT=\"tclsh$series\"" "-DBK_WISH_DEFAULT=\"wish$series\""
    test "$(probe wish 'two words' '' --help)" = "wish$series|YES|3|<two words>|<>|<--help>"
    test "$(probe tclsh 'two words' '')" = "tclsh$series||2|<two words>|<>"
    test "$(env -u BK_GUI PATH="$tmp/path" BK_WISH="$tmp/path/override" "$tmp/probe" wish 'a b')" = 'override|YES|1|<a b>'
    test "$(env -u BK_GUI PATH="$tmp/path" BK_TCLSH="$tmp/path/override" "$tmp/probe" tclsh 'a b')" = 'override||1|<a b>'
    status=0
    FIXTURE_EXIT=37 probe wish >/dev/null || status=$?
    test "$status" -eq 37
    for cmd in wish tclsh; do
        mv "$tmp/path/$cmd$series" "$tmp/missing"
        status=0
        probe "$cmd" > "$tmp/rejected" 2>&1 || status=$?
        test "$status" -eq 126
        grep -q 'Cannot find configured' "$tmp/rejected"
        mv "$tmp/missing" "$tmp/path/$cmd$series"
    done
done
# Generic, unconfigured development builds retain their original search order.
compile
test "$(probe wish)" = 'wish|YES|0'
test "$(probe tclsh)" = 'tclsh||0'
rm "$tmp/path/wish" "$tmp/path/tclsh"
test "$(probe wish)" = 'wish9.1|YES|0'
test "$(probe tclsh)" = 'tclsh9.1||0'
echo 'PASS: configured Tcl/Tk series, raw argv, exit, override, missing runtime and generic fallback'
