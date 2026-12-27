#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Compare the actual parent/child record across two Unix in-tree builds.
set -eu
[ "$#" -eq 2 ] || { echo "usage: $0 REFERENCE_SRC CANDIDATE_SRC" >&2; exit 2; }
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
trap 'exit 1' HUP INT TERM
cat > "$work/record.c" <<'C'
#include <unistd.h>
#include <sys/wait.h>
#include <stdlib.h>
void rand_setSeed(int);
int rand_checkSeed(void);
int main(int argc, char **argv)
{
    int status;
    pid_t pid;
    if (argc == 1) return rand_checkSeed() != 0;
    rand_setSeed(1);
    pid = fork();
    if (pid < 0) return 2;
    if (!pid) {
        execl(argv[1], argv[1], (char *)0);
        _exit(3);
    }
    if (waitpid(pid, &status, 0) != pid || !WIFEXITED(status) ||
        WEXITSTATUS(status)) return 4;
    rand_setSeed(0);
    execl(argv[1], argv[1], (char *)0);
    return 5;
}
C
# Allow separate library search paths when comparing private archives.
for mode in reference candidate; do
    case "$mode" in
        reference) src=$1; libs="-ltomcrypt -ltommath";;
        candidate) src=$2; libs=-lcrypto;;
    esac
    ${CC:-cc} "$work/record.c" "$src/randseed.o" "$src/libc/libc.a" \
        ${LDFLAGS:-} $libs -llz4 -lz -o "$work/$mode"
done
"$work/reference" "$work/candidate"
"$work/candidate" "$work/reference"
echo 'PASS: parent-bound and detached RANDSEED records in both directions'
