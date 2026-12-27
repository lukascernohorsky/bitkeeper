#!/bin/sh
# Native compiler and ordinary build toolchain inventory fixtures.
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' 0
trap 'exit 1' HUP INT TERM
cc=${CC:-cc}
target=$($cc -dumpmachine)
test -n "$target"
# Match the established stamp, including actual compiler version text.
{
    printf '%s\n' "cc=$cc" "target=$target" "ar=fixture-ar" \
        "ranlib=fixture-ranlib" "cflags=-O2 -g" "cppflags=-DTEST=1" \
        "ldflags=-Lfixture" "build=native" "host=target"
    $cc --version
} > "$tmp/expected"
CC="$cc" AR=fixture-ar RANLIB=fixture-ranlib CFLAGS='-O2 -g' \
    CPPFLAGS=-DTEST=1 LDFLAGS=-Lfixture BK_DEP_BUILD=native BK_DEP_HOST=target \
    sh "$root/scripts/dependency-key.sh" > "$tmp/actual"
cmp "$tmp/expected" "$tmp/actual"
# A compiler command which reports a version but fails target discovery
# must never issue an apparently successful empty-target stamp.
cat > "$tmp/fixture-cc" <<'CC'
#!/bin/sh
case "$1" in
    -dumpmachine) exit "${FIXTURE_TARGET_STATUS:-0}";;
    --version) echo 'fixture compiler version';;
    *) exit 2;;
esac
CC
chmod +x "$tmp/fixture-cc"
for status in 0 1; do
    if FIXTURE_TARGET_STATUS="$status" CC="$tmp/fixture-cc" \
        sh "$root/scripts/dependency-key.sh" > "$tmp/out" 2>"$tmp/error"; then
        echo 'Invalid compiler target accepted' >&2; exit 1
    fi
    test ! -s "$tmp/out"
    test -s "$tmp/error"
done
printf '%s\n' 'PASS: actual native compiler dependency key unchanged; failed and empty target probes rejected'
