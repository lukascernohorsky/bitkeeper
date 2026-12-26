#!/bin/sh
# Offline qualification of dynamically linked Linux CLI executables.
# No execution of the inspected file. Full RELRO and stack-protector
# symbol evidence are reported separately, not silently counted as PASS.
set -eu
[ "$#" -eq 2 ] || { echo "usage: $0 READELF EXECUTABLE" >&2; exit 2; }
export LC_ALL=C
work=$(mktemp -d)
trap 'rm -rf "$work"' 0
trap 'exit 1' HUP INT TERM
for option in h l d s; do
    "$1" -W "-$option" "$2" > "$work/$option"
    test -s "$work/$option"
done
fail=0
check() {
    label=$1; pattern=$2; input=$3
    if grep -Eq "$pattern" "$input"; then
        printf 'PASS: %s\n' "$label"
    else
        printf 'FAIL: %s\n' "$label"
        fail=1
    fi
}
check 'ELF executable type' 'Type:[[:space:]]+DYN([[:space:]]|$)' "$work/h"
check 'program interpreter present' '^[[:space:]]*INTERP[[:space:]]' "$work/l"
check 'PIE dynamic flag' '\(FLAGS_1\).*Flags:.*[[:space:]]PIE([[:space:]]|$)' "$work/d"
check 'non-executable stack' '^[[:space:]]*GNU_STACK[[:space:]].*[[:space:]]RW[[:space:]]+0x[[:xdigit:]]+[[:space:]]*$' "$work/l"
check 'RELRO segment' '^[[:space:]]*GNU_RELRO[[:space:]]' "$work/l"
if grep -Eq '\(BIND_NOW\)|\(FLAGS(_1)?\).*([[:space:]])(BIND_NOW|NOW)([[:space:]]|$)' "$work/d"; then
    echo 'OBSERVED: immediate binding'
else
    echo 'NOT VERIFIED: immediate binding (full RELRO)'
fi
if grep -Eq '[[:space:]]__stack_chk_fail(@[^[:space:]]*)?([[:space:]]|$)' "$work/s"; then
    echo 'OBSERVED: stack protector runtime reference'
else
    echo 'NOT VERIFIED: stack protector runtime reference'
fi
exit "$fail"
