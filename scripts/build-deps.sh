#!/bin/sh
# Build explicitly requested dependencies in a private prefix, never /usr.
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd -P)
buildroot=${BK_BUILD_ROOT:-$root}
case "$buildroot" in /*) ;; *) echo "BK_BUILD_ROOT must be absolute" >&2; exit 2;; esac
# Explicit configure supplies its pending toolchain. Standalone make
# build-deps reuses the saved configuration, not the ambient host compiler.
if [ "${BK_CONFIGURE:-}" != 1 ] && [ -f "$buildroot/build/config.env" ]; then
    set -a
    . "$buildroot/build/config.env"
    set +a
fi
depsroot="$buildroot/build/deps"
runtime="$buildroot/build/runtime"
work="$buildroot/build/vendor"
if [ "$buildroot" != "$root" ]; then
    BK_VENDOR_SOURCES="$buildroot/build/sources"
else
    BK_VENDOR_SOURCES="$root/vendor/sources"
fi
export BK_VENDOR_SOURCES BK_VENDOR_ARCHIVES
make_cmd=${MAKE:-}
if [ -z "$make_cmd" ]; then
    if command -v gmake >/dev/null 2>&1; then make_cmd=gmake; else make_cmd=make; fi
fi
if [ "$#" -eq 0 ]; then
    set -- libtommath libtomcrypt pcre2 lz4 zlib
    if [ -z "${BK_DEP_HOST:-}" ]; then set -- "$@" tcl tk; fi
fi
for name do
    case "$name" in libtommath|libtomcrypt|pcre2|lz4|zlib|tcl|tk) ;; *) echo "Unsupported dependency: $name" >&2; exit 2;; esac
    version=$(awk -F '|' -v n="$name" '$1==n {print $2}' "$root/vendor/sources.lock")
    [ -n "$version" ] || exit 1
    sh "$root/scripts/vendor.sh" extract "$name"
    src="$BK_VENDOR_SOURCES/$name-$version"
    prefix="$depsroot/$name-$version"
    mkdir -p "$work" "$prefix/include" "$prefix/lib" "$runtime/bin"
    case "$name" in
        tcl) rm -rf "$runtime"; mkdir -p "$runtime/bin";;
        tk) rm -f "$runtime/.tk-version" "$runtime/.tk-toolchain";;
        *) rm -f "$prefix/.complete" "$prefix/.toolchain";;
    esac
    # Tk consumes Tcl's build-tree configuration and private headers.
    # Keep the Tcl build tree at a stable path until Tk has been built.
    if [ "$name" = tcl ]; then
        tmp="$work/tcl-$version"
        rm -rf "$tmp"
        mkdir -p "$tmp"
    else
        tmp=$(mktemp -d "$work/$name.XXXXXX")
    fi
    trap 'rm -rf "$tmp"' 0
    trap 'exit 1' HUP INT TERM
    cp -R "$src/." "$tmp/"
    (
        cd "$tmp"
        for patchfile in "$root/vendor/patches/$name-$version"/*.patch; do
            [ ! -f "$patchfile" ] || patch -p1 < "$patchfile"
        done
        # Autoconf needs both triplets to avoid executing target probes.
        set --
        if [ -n "${BK_DEP_HOST:-}" ]; then
            set -- "--build=$BK_DEP_BUILD" "--host=$BK_DEP_HOST"
        fi
        case "$name" in
            libtommath)
                "$make_cmd" CC="${CC:-cc}" AR="${AR:-ar}" RANLIB="${RANLIB:-ranlib}" libtommath.a
                cp libtommath.a "$prefix/lib/"
                cp tommath.h "$prefix/include/"
                ;;
            libtomcrypt)
                "$make_cmd" CC="${CC:-cc}" AR="${AR:-ar}" RANLIB="${RANLIB:-ranlib}" libtomcrypt.a
                cp libtomcrypt.a "$prefix/lib/"
                cp src/headers/*.h "$prefix/include/"
                ;;
            pcre2)
                ./configure "$@" --prefix="$prefix" --libdir="$prefix/lib" --disable-shared --enable-static --disable-pcre2-16 --disable-pcre2-32
                "$make_cmd"
                "$make_cmd" install
                ;;
            lz4)
                "$make_cmd" -C lib CC="${CC:-cc}" AR="${AR:-ar}" RANLIB="${RANLIB:-ranlib}" liblz4.a
                cp lib/liblz4.a "$prefix/lib/"
                cp lib/lz4*.h "$prefix/include/"
                ;;
            tcl)
                series=${version%.*}
                cd unix
                ./configure "$@" --prefix="$runtime" --libdir="$runtime/lib" --disable-shared --disable-zipfs
                if [ -n "${BK_DEP_HOST:-}" ]; then
                    : "${BUILD_TCLSH:?native Tcl required for cross compilation}"
                    "$make_cmd" NATIVE_TCLSH="$BUILD_TCLSH" binaries libraries
                    "$make_cmd" NATIVE_TCLSH="$BUILD_TCLSH" install-binaries install-libraries install-headers
                else
                    "$make_cmd"
                    "$make_cmd" install
                fi
                [ -x "$runtime/bin/tclsh$series" ]
                cat > "$runtime/bin/bk-tclsh" <<EOF
#!/bin/sh
root=\$(CDPATH= cd -- "\$(dirname -- "\$0")/.." && pwd)
TCL_LIBRARY="\$root/lib/tcl$series"
export TCL_LIBRARY
exec "\$root/bin/tclsh$series" "\$@"
EOF
                chmod +x "$runtime/bin/bk-tclsh"
                test -f "$runtime/lib/tcl$series/init.tcl"
                cat > "$tmp/check-tcl.tcl" <<'EOF'
if {[package vcompare [info patchlevel] 8.6] < 0} {exit 1}
if {![llength [info commands auto_load]]} {error "Tcl initialization failed"}
puts [info patchlevel]
EOF
                if [ -z "${BK_DEP_HOST:-}" ]; then
                    "$runtime/bin/bk-tclsh" "$tmp/check-tcl.tcl"
                fi
                ;;
            tk)
                series=${version%.*}
                [ -x "$runtime/bin/bk-tclsh" ] && [ -f "$runtime/.tcl-version" ] || { echo "Build bundled Tcl first." >&2; exit 1; }
                sh "$root/scripts/dependency-key.sh" > "$tmp/runtime-key"
                cmp -s "$tmp/runtime-key" "$runtime/.tcl-toolchain" || { echo "Tcl toolchain mismatch; rebuild Tcl." >&2; exit 1; }
                tclver=$(cat "$runtime/.tcl-version")
                [ "${tclver%.*}" = "$series" ] || { echo "Tcl/Tk series mismatch." >&2; exit 1; }
                tclbuild="$work/tcl-$tclver/unix"
                [ -f "$tclbuild/tclConfig.sh" ] || { echo "Missing Tcl build configuration; rebuild Tcl." >&2; exit 1; }
                cd unix
                ./configure "$@" --prefix="$runtime" --libdir="$runtime/lib" --with-tcl="$tclbuild" --disable-shared --disable-zipfs
                if [ -n "${BK_DEP_HOST:-}" ]; then
                    "$make_cmd" BUILD_TCLSH="$BUILD_TCLSH" binaries libraries
                    "$make_cmd" BUILD_TCLSH="$BUILD_TCLSH" install-binaries install-libraries
                else
                    "$make_cmd"
                    "$make_cmd" install
                fi
                [ -x "$runtime/bin/wish$series" ]
                cat > "$runtime/bin/bk-wish" <<EOF
#!/bin/sh
root=\$(CDPATH= cd -- "\$(dirname -- "\$0")/.." && pwd)
TCL_LIBRARY="\$root/lib/tcl$series"
TK_LIBRARY="\$root/lib/tk$series"
export TCL_LIBRARY TK_LIBRARY
exec "\$root/bin/wish$series" "\$@"
EOF
                chmod +x "$runtime/bin/bk-wish"
                test -f "$runtime/lib/tk$series/tk.tcl"
                ;;
            zlib)
                ./configure --prefix="$prefix" --static
                "$make_cmd"
                "$make_cmd" install
                ;;
        esac
    )
    case "$name" in tcl|tk) output="$runtime";; *) output="$prefix";; esac
    # Require the primary upstream notices before publishing completion markers.
    # README and headers alone are not substitutes for the license.
    case "$name" in
        libtommath|libtomcrypt) required=LICENSE;;
        zlib) required="LICENSE contrib/dotzlib/LICENSE_1_0.txt contrib/minizip/LICENSE.Info-Zip";;
        pcre2) required="LICENCE.md deps/sljit/LICENSE cmake/COPYING-CMAKE-SCRIPTS";;
        lz4) required="LICENSE lib/LICENSE contrib/djgpp/LICENSE examples/COPYING programs/COPYING tests/data/COPYING";;
        tcl) required="license.terms compat/zlib/LICENSE compat/zlib/contrib/dotzlib/LICENSE_1_0.txt compat/zlib/contrib/minizip/LICENSE.Info-Zip libtommath/LICENSE tests/unicodeTestVectors/license.txt tests/zipfiles/LICENSE-libzip utf8proc/LICENSE.md";;
        tk) required="license.terms unix/bidi/LICENSE_SHEENBIDI";;
    esac
    for notice in $required; do
        if [ ! -f "$src/$notice" ] || [ ! -s "$src/$notice" ]; then
            echo "$name $version: missing or empty required license: $notice" >&2
            exit 1
        fi
    done
    rm -rf "$output/licenses/$name"
    mkdir -p "$output/licenses/$name"
    for notice in $required LICENSE LICENSE.md LICENSE.txt LICENCE LICENCE.md COPYING README license.terms zlib.h; do
        if [ -f "$src/$notice" ]; then
            target="$output/licenses/$name/$(printf '%s' "$notice" | tr / _)"
            cp "$src/$notice" "$target"
            cmp "$src/$notice" "$target"
        fi
    done
    case "$name" in
        tcl|tk) sh "$root/scripts/dependency-key.sh" > "$runtime/.$name-toolchain"
                printf '%s\n' "$version" > "$runtime/.$name-version";;
        *) sh "$root/scripts/dependency-key.sh" > "$prefix/.toolchain"
           printf '%s\n' "$version" > "$prefix/.complete";;
    esac
    if [ "$name" != tcl ]; then rm -rf "$tmp"; fi
    trap - 0 HUP INT TERM
    echo "$name $version built in $output"
done
