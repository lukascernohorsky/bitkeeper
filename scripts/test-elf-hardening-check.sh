#!/bin/sh
# Validate report and failure propagation without executing any target binary.
set -eu
root=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' 0
trap 'exit 1' HUP INT TERM
cat > "$work/reader" <<'MOCK'
#!/bin/sh
case "$3" in
    broken) exit 7;;
    partial) printf '%s\n' 'Type: DYN'; exit 7;;
    empty) exit 0;;
esac
case "$2" in
    -h) echo 'Type: DYN (Position-Independent Executable file)';;
    -l)
        [ "$3" = nointerp ] || echo '  INTERP 0x10'
        [ "$3" = norelro ] || echo '  GNU_RELRO 0x20'
        if [ "$3" = execstack ]; then
            echo '  GNU_STACK 0x0 0x0 0x0 0x0 0x0 RWE 0x10'
        else
            echo '  GNU_STACK 0x0 0x0 0x0 0x0 0x0 RW  0x10'
        fi;;
    -d)
        [ "$3" = nopie ] && echo '  (FLAGS_1) Flags: NOW' ||
            echo '  (FLAGS_1) Flags: NOW PIE';;
    -s) echo '  12: 0 0 FUNC GLOBAL DEFAULT UND __stack_chk_fail@GLIBC_2.4 (2)';;
    *) exit 2;;
esac
MOCK
chmod +x "$work/reader"
sh "$root/scripts/check-elf-hardening.sh" "$work/reader" clean > "$work/report"
test "$(grep -c '^PASS:' "$work/report")" -eq 5
grep -qx 'OBSERVED: immediate binding' "$work/report"
grep -qx 'OBSERVED: stack protector runtime reference' "$work/report"
for fixture in broken partial empty nointerp norelro execstack nopie; do
    if sh "$root/scripts/check-elf-hardening.sh" "$work/reader" "$fixture" > "$work/report" 2>&1; then
        echo "FAIL: accepted $fixture" >&2
        exit 1
    fi
done
echo 'PASS: ELF hardening report and seven unsuccessful inspection/qualification cases'
