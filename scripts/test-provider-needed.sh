#!/bin/sh
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cat > "$work/reader" <<'MOCK'
#!/bin/sh
[ "$1" = -W ] || exit 2
if [ "$2" = -h ]; then
    case "$3" in different) echo '  Class: ELF32';; *) echo '  Class: ELF64';; esac
    echo '  Machine: Advanced Micro Devices X86-64'
    exit 0
fi
[ "$2" = -d ] || exit 2
emit() { printf ' 0x1 (NEEDED) Shared library: [%s]\n' "$1"; }
case "$3" in
    absent) exit 0;;
    malformed) echo ' 0x1 (NEEDED) Shared library: invalid'; exit 0;;
    removed) emit libc.so.6; emit libcrypto.so.3; exit 0;;
esac
emit libc.so.6
emit libz.so.1
case "$3" in
    default) emit libtomcrypt.so.1; emit libtommath.so.1 ;;
    leftover) emit libtomcrypt.so.1; emit libcrypto.so.3 ;;
    good|different) emit libcrypto.so.3 ;;
    ssl) emit libcrypto.so.3; emit libssl.so.3 ;;
    other) emit liblz4.so.1 ;;
    duplicate) emit libcrypto.so.3; emit libcrypto.so.3 ;;
    partial) emit libcrypto.so.3; exit 7 ;;
    *) exit 2;;
esac
MOCK
chmod +x "$work/reader"
sh "$root/scripts/check-provider-needed.sh" "$work/reader" default good > "$work/report"
for bad in leftover absent malformed removed ssl other duplicate partial default different; do
    if sh "$root/scripts/check-provider-needed.sh" "$work/reader" default "$bad" > "$work/rejected" 2>&1; then
        echo "Unexpected acceptance: $bad" >&2; exit 1
    fi
done
if sh "$root/scripts/check-provider-needed.sh" "$work/reader" good good > "$work/rejected" 2>&1; then exit 1; fi
echo 'PASS: provider dependency comparison and eleven rejected cases'
