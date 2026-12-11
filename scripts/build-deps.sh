#!/bin/sh
# Build explicitly requested C dependencies in a private prefix, never /usr.
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
prefix="$root/build/deps"
work="$root/build/vendor"
make_cmd=${MAKE:-}
if [ -z "$make_cmd" ]; then
    if command -v gmake >/dev/null 2>&1; then make_cmd=gmake; else make_cmd=make; fi
fi
if [ "$#" -eq 0 ]; then set -- libtommath libtomcrypt pcre2 lz4 zlib; fi
for name do
    case "$name" in libtommath|libtomcrypt|pcre2|lz4|zlib) ;; *) echo "Unsupported C dependency: $name" >&2; exit 2;; esac
    version=$(awk -F '|' -v n="$name" '$1==n {print $2}' "$root/vendor/sources.lock")
    [ -n "$version" ] || exit 1
    sh "$root/scripts/vendor.sh" extract "$name"
    src="$root/vendor/sources/$name-$version"
    mkdir -p "$work" "$prefix/include" "$prefix/lib"
    tmp=$(mktemp -d "$work/$name.XXXXXX")
    trap 'rm -rf "$tmp"' 0
    trap 'exit 1' HUP INT TERM
    cp -R "$src/." "$tmp/"
    (
        cd "$tmp"
        case "$name" in
            libtommath)
                "$make_cmd" libtommath.a
                cp libtommath.a "$prefix/lib/"
                cp tommath.h "$prefix/include/"
                ;;
            libtomcrypt)
                "$make_cmd" libtomcrypt.a
                cp libtomcrypt.a "$prefix/lib/"
                cp src/headers/*.h "$prefix/include/"
                ;;
            pcre2)
                ./configure --prefix="$prefix" --libdir="$prefix/lib" --disable-shared --enable-static --disable-pcre2-16 --disable-pcre2-32
                "$make_cmd"
                "$make_cmd" install
                ;;
            lz4)
                "$make_cmd" -C lib liblz4.a
                cp lib/liblz4.a "$prefix/lib/"
                cp lib/lz4*.h "$prefix/include/"
                ;;
            zlib)
                ./configure --prefix="$prefix" --static
                "$make_cmd"
                "$make_cmd" install
                ;;
        esac
    )
    rm -rf "$tmp"
    trap - 0 HUP INT TERM
    echo "$name $version built in $prefix"
done
