#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' 0
cat > "$work/reader" <<'MOCK'
#!/bin/sh
case "$2" in
    clean) printf '%s\n' 'NEEDED libc.so.6';;
    forbidden) printf '%s\n' 'NEEDED libtommath.so.1';;
    broken) exit 7;;
    partial) printf '%s\n' 'NEEDED libc.so.6'; exit 7;;
esac
MOCK
chmod +x "$work/reader"
sh scripts/check-no-private-needed.sh "$work/reader" clean
for fixture in forbidden broken partial; do
    if sh scripts/check-no-private-needed.sh "$work/reader" "$fixture" >/dev/null 2>&1; then exit 1; fi
done
echo 'PASS: dynamic reader failure, partial output and forbidden shared dependency are rejected'
