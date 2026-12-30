#!/bin/sh
# Actual benign ELF inputs; no target or synthetic fixture is executed.
set -eu
[ "$#" -le 1 ] || exit 2
shell=${1:-sh}
case "$shell" in sh|dash|bash) ;; *) exit 2;; esac
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
reader=$(command -v readelf)
cc_cmd=$(command -v cc)
work=$(mktemp -d)
trap 'rm -rf "$work"' 0
trap 'exit 1' HUP INT TERM
mkdir "$work/libs"
# Small local libraries with explicit standard identities, only used for
# structural ELF qualification. None is a real cryptographic library.
for item in 'libcrypto.so.3 a security/openssl' 'libpcre2-8.so.0 b devel/pcre2' 'liblz4.so.1 c archivers/lz4' 'libz.so.1 d devel/zlib' 'libcrypto.so.4 e security/openssl' 'libtomcrypt.so.1 f security/other'; do
    set -- $item
    printf 'int %s(void) {return 1;}\n' "$2" > "$work/$2.c"
    "$cc_cmd" -fPIC -shared "-Wl,-soname,$1" "$work/$2.c" -o "$work/libs/$1"
    case "$2" in a|b|c|d) printf '%s\t%s\t%s\n' "$1" "$work/libs/$1" "$3" >> "$work/good";; esac
done
printf 'int a(void),b(void),c(void),d(void); int main(void){return a()+b()+c()+d();}\n' > "$work/main.c"
"$cc_cmd" "$work/main.c" "$work/libs/libcrypto.so.3" "$work/libs/libpcre2-8.so.0" \
    "$work/libs/liblz4.so.1" "$work/libs/libz.so.1" -o "$work/bk"
probe="$root/scripts/check-pkgsrc-elf-map.sh"
run() { "$shell" "$probe" "$reader" "$1" "$2" >"$work/out" 2>"$work/err"; }
reject() {
    label=$1; binary=$2; list=$3; expected=$4
    if run "$binary" "$list"; then echo "unexpected success: $label" >&2; exit 1; fi
    [ ! -s "$work/out" ]
    ! grep -Fx BK_PKGSRC_ELF_IDENTITIES_COMPLETE "$work/err"
    grep -F "$expected" "$work/err" >/dev/null || { cat "$work/err"; exit 1; }
    printf 'PASS %s\n' "$label"
}
run "$work/bk" "$work/good"
cmp "$work/out" "$work/good"
grep -Fx BK_PKGSRC_ELF_IDENTITIES_COMPLETE "$work/err"
printf 'PASS actual four direct SONAMEs and architecture\n'
head -n 3 "$work/good" >"$work/short"
reject short "$work/bk" "$work/short" 'expected four distinct'
cat "$work/good" "$work/good" >"$work/duplicate"
reject duplicate "$work/bk" "$work/duplicate" 'expected four distinct'
sed 's@security/openssl@security/unknown@' "$work/good" >"$work/origin"
reject origin "$work/bk" "$work/origin" 'expected four distinct'
sed 's@libcrypto.so.3@libcrypto.so.4@' "$work/good" >"$work/abi"
reject abi "$work/bk" "$work/abi" 'expected four distinct'
sed 's@libs/libcrypto.so.3@libs/missing@' "$work/good" >"$work/missing"
reject missing "$work/bk" "$work/missing" 'missing real library file'
ln -s "$work/libs/libcrypto.so.3" "$work/libs/alias"
sed 's@libs/libcrypto.so.3@libs/alias@' "$work/good" >"$work/link"
reject symlink "$work/bk" "$work/link" 'missing real library file'
sed 's@libs/libcrypto.so.3@libs/../libs/libcrypto.so.3@' "$work/good" >"$work/path"
reject noncanonical "$work/bk" "$work/path" 'expected four distinct'
sed 's@libs/libcrypto.so.3@libs/libcrypto.so.4@' "$work/good" >"$work/soname"
reject soname "$work/bk" "$work/soname" 'ELF SONAME mismatch'
sed 's@libs/libcrypto.so.3@main.c@' "$work/good" >"$work/text"
reject not-elf "$work/bk" "$work/text" 'ELF header reader failed'
reject shared-object "$work/libs/libcrypto.so.3" "$work/good" 'no ELF interpreter'
printf 'int main(void){return 0;}\n' >"$work/plain.c"
"$cc_cmd" "$work/plain.c" -o "$work/plain"
reject missing-needed "$work/plain" "$work/good" 'missing or ambiguous direct'
printf 'int a(void),b(void),c(void),d(void),e(void); int main(void){return a()+b()+c()+d()+e();}\n' > "$work/ambiguous.c"
"$cc_cmd" "$work/ambiguous.c" "$work/libs/libcrypto.so.3" "$work/libs/libcrypto.so.4" \
    "$work/libs/libpcre2-8.so.0" "$work/libs/liblz4.so.1" "$work/libs/libz.so.1" -o "$work/ambiguous"
reject ambiguous "$work/ambiguous" "$work/good" 'missing or ambiguous direct'
printf 'int a(void),b(void),c(void),d(void),f(void); int main(void){return a()+b()+c()+d()+f();}\n' > "$work/retired.c"
"$cc_cmd" "$work/retired.c" "$work/libs/libcrypto.so.3" "$work/libs/libtomcrypt.so.1" \
    "$work/libs/libpcre2-8.so.0" "$work/libs/liblz4.so.1" "$work/libs/libz.so.1" -o "$work/retired"
reject retired "$work/retired" "$work/good" 'unexpected direct SSL or retired'
# Shared object without DT_SONAME and a mismatched reported architecture.
"$cc_cmd" -fPIC -shared "$work/a.c" -o "$work/libs/no-soname.so"
sed 's@libs/libcrypto.so.3@libs/no-soname.so@' "$work/good" >"$work/no-soname"
reject no-soname "$work/bk" "$work/no-soname" 'invalid or absent SONAME'
real_reader=$reader; export real_reader
cat >"$work/reader-arch" <<'MOCK'
#!/bin/sh
if [ "$2" = -h ] && [ "${3##*/}" = libcrypto.so.3 ]; then
    "$real_reader" "$@" >"$3.header-fixture" || exit 1
    sed 's/^ *Machine:.*/  Machine: Fixture foreign machine/' "$3.header-fixture"
else exec "$real_reader" "$@"; fi
MOCK
chmod +x "$work/reader-arch"; reader=$work/reader-arch
reject architecture "$work/bk" "$work/good" 'ELF architecture mismatch'
reader=$real_reader
# A failed or partial reader must not emit successful inventory data.
printf '#!/bin/sh\nprintf "partial\\n"\nexit 7\n' > "$work/reader-failure"
chmod +x "$work/reader-failure"
reader=$work/reader-failure
reject reader-failure "$work/bk" "$work/good" 'ELF header reader failed'
echo BK_PKGSRC_ELF_MAP_FIXTURE_TESTS_OK
