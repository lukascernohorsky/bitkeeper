#!/bin/sh
# Verify explicitly supplied local release files against a trusted TSV.
# No repository checkout, artifact extraction, execution or network required.
set -eu
export LC_ALL=C
[ "$#" -ge 3 ] || { echo "usage: $0 MANIFEST EXPECTED_REVISION FILE ..." >&2; exit 2; }
manifest=$1
revision=$2
shift 2
test -f "$manifest" && test -s "$manifest" || exit 2
work=$(mktemp -d)
trap 'rm -rf "$work"' 0
trap 'exit 1' HUP INT TERM
awk -F '\t' -v revision="$revision" '
    function hex(s,n) {return length(s)==n && s ~ /^[0-9a-f]+$/}
    NR==1 {if (NF!=2 || $1!="BK-RELEASE" || $2!="1") exit 1; next}
    NR==2 {if (NF!=2 || $1!="revision" || $2!=revision || !(hex($2,40)||hex($2,64))) exit 1; next}
    NR==3 {if (NF!=2 || $1!="epoch" || $2!~/^(0|[1-9][0-9]*)$/) exit 1; next}
    NR==4 {if (NF!=2 || $1!="version" || $2!~/^[A-Za-z0-9.+_~-]+$/) exit 1; next}
    NR==5 {if (NF!=3 || $1!="file" || $2!="bytes" || $3!="sha256") exit 1; next}
    {if (NF!=3 || $1!~/^[A-Za-z0-9_][A-Za-z0-9.+_~-]*$/ || $2!~/^[1-9][0-9]*$/ || !hex($3,64) || seen[$1]++) exit 1; print}
    END {if (NR<6) exit 1}
' "$manifest" > "$work/expected" || { echo 'Invalid manifest or revision mismatch' >&2; exit 1; }
test -s "$work/expected"
for file do
    name=${file##*/}
    case "$name" in ''|.*|*[!A-Za-z0-9.+_~-]*) exit 2;; esac
    case "$name" in
        bitkeeper*.tar.gz|bitkeeper-*.tgz|bitkeeper*.tar.xz|bitkeeper*.tar.zst|bitkeeper*.pkg|bitkeeper*.rpm|bitkeeper*.deb|bitkeeper*.ddeb|bitkeeper*.changes|bitkeeper*.buildinfo|bitkeeper*.dsc|bitkeeper*.apk|bitkeeper*.gpkg.tar|BitKeeper-Setup-*.exe|BitKeeper-Portable-*.zip) ;;
        *) echo 'Unsupported release artifact' >&2; exit 2;;
    esac
    test -f "$file" && test -s "$file" && test ! -L "$file" || exit 2
    if command -v sha256sum >/dev/null 2>&1; then
        hash=$(sha256sum < "$file")
        hash=${hash%% *}
    elif command -v sha256 >/dev/null 2>&1; then
        hash=$(sha256 -q < "$file")
    elif command -v shasum >/dev/null 2>&1; then
        hash=$(shasum -a 256 < "$file")
        hash=${hash%% *}
    else
        echo 'No SHA-256 checksum command available (sha256sum, sha256, shasum)' >&2
        exit 2
    fi
    case "$hash" in ''|*[!0-9a-f]*) echo 'Invalid SHA-256 checksum output' >&2; exit 2;; esac
    test "${#hash}" -eq 64 || { echo 'Invalid SHA-256 checksum length' >&2; exit 2; }
    # Keep wc's status separate from normalization (a pipeline can mask it).
    raw_size=$(wc -c < "$file") || exit "$?"
    size=$(printf '%s\n' "$raw_size" | awk '
        NR!=1 || NF!=1 || $1 !~ /^[1-9][0-9]*$/ {bad=1}
        NR==1 {value=$1}
        END {if(NR!=1 || bad) exit 1; print value}
    ') || { echo 'Invalid artifact byte count' >&2; exit 2; }
    printf '%s\t%s\t%s\n' "$name" "$size" "$hash" >> "$work/actual"
done
sort "$work/actual" > "$work/sorted"
if ! cmp -s "$work/expected" "$work/sorted"; then
    echo 'Artifact list, size or digest does not match manifest' >&2
    exit 1
fi
count=$(awk 'END {print NR}' "$work/sorted")
printf 'PASS: verified %s release artifacts for revision %s\n' "$count" "$revision"
