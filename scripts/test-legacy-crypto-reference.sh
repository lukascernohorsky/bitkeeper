#!/bin/sh
# Optional POSIX-host qualification against the installed system libcrypto.
# No downloads, network, installation, or runtime dependency changes.
set -eu
[ "$#" -eq 1 ] || { echo "usage: $0 PATH_TO_BUILT_BK" >&2; exit 2; }
bkdir=$(CDPATH= cd -- "$(dirname -- "$1")" && pwd -P)
test "$(basename -- "$1")" = bk && test -x "$bkdir/bk"
bk="$bkdir/bk"
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd -P)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
trap 'exit 1' HUP INT TERM
export LC_ALL=C BK_NONET=YES BK_DOTBK="$work/dotbk"
mkdir "$BK_DOTBK"
cd "$work"
pc=${PKG_CONFIG:-pkg-config}
"$pc" --exists libcrypto
"${CC:-cc}" -std=c99 -O2 -Wall -Wextra -Werror -pedantic ${CFLAGS:-} \
    $("$pc" --cflags libcrypto) "$root/scripts/legacy-crypto-reference.c" \
    $("$pc" --libs libcrypto) -o reference

# Independent known values ensure that the alphabet and padding checks
# do not silently become ordinary base64url with the future provider.
printf 'foo' > foo
printf 'acbd18db4cc2f85cedef654fccc4a4d8\n' > want
./reference md5 hex < foo > got
cmp want got
printf 'rL0Y20zC_Fzt72VPzMSk2A\n' > want
./reference md5 bk64 < foo > got
cmp want got
printf '0beec7b5ea3f0fdbc95d0dd47f3c5bc275da8a33\n' > want
./reference sha1 hex < foo > got
cmp want got
printf 'C_7Hteo-D9vJXQ3UfzxbwnXaijM\n' > want
./reference sha1 bk64 < foo > got
cmp want got

: > empty
printf 'test' > ascii
printf 'Příliš žluťoučký kůň\n' > unicode
printf '\000\001\177\200\377ordinary\n' > binary
for length in 1 2 3 47 48 49 96 8191 8192 8193; do
    awk -v n="$length" 'BEGIN { for (i=0;i<n;i++) printf "%c", 65+i%26 }' > "bytes-$length"
    test "$(wc -c < "bytes-$length")" -eq "$length"
done

count=0
for f in empty foo ascii unicode binary bytes-*; do
    ./reference md5 hex < "$f" > want
    "$bk" crypto -Xh - < "$f" > got
    cmp want got
    ./reference md5 bk64 < "$f" > want
    "$bk" crypto -h - < "$f" > got
    cmp want got
    ./reference sha1 hex < "$f" > want
    "$bk" crypto -SXh - < "$f" > got
    cmp want got
    ./reference sha1 bk64 < "$f" > want
    "$bk" crypto -Sh - < "$f" > got
    cmp want got
    ./reference base64 < "$f" > want
    "$bk" base64 < "$f" > got
    cmp want got
    "$bk" base64 -d < want > decoded
    cmp "$f" decoded
    count=$((count + 1))
done

# Preserve compatible line handling outside the native canonical fast path.
# Normal CRLF, final-line, blank-line, and spaced legacy inputs decode
# exactly as they did before the native decoder was introduced.
printf 'foo' > line-want
for f in lf crlf final spaced tabs blank whitespace; do
    case "$f" in
        lf) printf 'Zm9v\n' > line;;
        crlf) printf 'Zm9v\r\n' > line;;
        final) printf 'Zm9v' > line;;
        spaced) printf 'Z m 9 v\n' > line;;
        tabs) printf '\tZ\tm9\tv\r\n' > line;;
        blank) printf '\nZm9v\n' > line;;
        whitespace) printf ' \t\r\nZm9v\n' > line;;
    esac
    "$bk" base64 -d < line > decoded
    cmp line-want decoded
done
# A full native-width line remains canonical after horizontal formatting.
./reference base64 < bytes-48 | awk '{for (i=1;i<=length;i++) printf "%s ",substr($0,i,1); printf "\n"}' > line
"$bk" base64 -d < line > decoded
cmp bytes-48 decoded
# A wider ordinary line must keep the same bytes across providers.
./reference base64 < bytes-96 | tr -d '\r\n' > line
"$bk" base64 -d < line > decoded
cmp bytes-96 decoded
# A full CLI-width input, no separators except final newline.
awk 'BEGIN { for (i=0;i<3069;i++) printf "%c", 65+i%26 }' > bytes-wide
./reference base64 < bytes-wide | tr -d '\r\n' > line
printf '\n' >> line
"$bk" base64 -d < line > decoded
cmp bytes-wide decoded
echo 'PASS: ten ordinary compatibility line layouts'
# Historical unpadded ordinary Base64: compare actual bytes to independent
# encoder output, including both final-group lengths and a wide line.
for length in 1 2 47 49 8191; do
    ./reference base64 < "bytes-$length" | tr -d '=' > line
    "$bk" base64 -d < line > decoded
    cmp "bytes-$length" decoded
    ./reference base64 < "bytes-$length" | tr -d '=' | awk '{for (i=1;i<=length;i++) printf "%s ",substr($0,i,1); printf "\n"}' > line
    "$bk" base64 -d < line > decoded
    cmp "bytes-$length" decoded
done
echo 'PASS: ten ordinary unpadded line layouts'
# Historical text transfers may leave a CR or ASCII formatting separator
# in an otherwise ordinary Base64 line. Verify the actual prior bytes.
printf 'foo' > line-want
for form in cr finalcr vt ff mixed; do
    case "$form" in
        cr) printf 'Z\rm9v\n' > line;;
        finalcr) printf 'Zm9v\r' > line;;
        vt) printf 'Z\vm9v\n' > line;;
        ff) printf 'Z\fm9v\n' > line;;
        mixed) printf 'Z\r m\v9\fv\t\r\n' > line;;
    esac
    "$bk" base64 -d < line > decoded
    cmp line-want decoded
done
echo 'PASS: five ordinary ASCII formatting line layouts'

# Positional text must match the corresponding byte stream.
for f in empty foo ascii; do
    text=$(cat "$f")
    for mode in -Xh -h -SXh -Sh; do
        "$bk" crypto "$mode" "$text" > got
        "$bk" crypto "$mode" - < "$f" > want
        cmp want got
    done
done
printf 'PASS: %s ordinary byte fixtures, six checks each, and 12 positional hash checks\n' "$count"
