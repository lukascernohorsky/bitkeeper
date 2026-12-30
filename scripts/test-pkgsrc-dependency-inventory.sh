#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Offline model: real pkg-config on literal fixture .pc metadata, inert pkg_info DB.
set -eu
[ "$#" -le 1 ] || exit 2
probe_shell=$(command -v "${1:-sh}")
case "$probe_shell" in /*) ;; *) exit 2;; esac
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
sh "$root/scripts/check-freebsd-test-release.sh" --if-freebsd >&2
real_pc=$(command -v pkg-config)
case "$real_pc" in /*) ;; *) echo 'actual pkg-config required' >&2; exit 2;; esac
work=$(mktemp -d)
trap 'rm -rf "$work"' 0
trap 'exit 1' HUP INT TERM
mkdir "$work/bin" "$work/pc" "$work/lib" "$work/include"
printf "%s\n" inert > "$work/lib/libcrypto.so.3"
printf "%s\n" inert > "$work/include/pcre2.h"
ln -s "$work/lib/libcrypto.so.3" "$work/lib/libcrypto.so"
# Hermetic fixture PATH: only allow the read-only system utilities the probe uses.
tools="sh dirname uname grep awk mktemp rm"
if [ "$(uname -s)" = FreeBSD ]; then tools="$tools freebsd-version"; fi
for tool in $tools; do
    host_tool=$(command -v "$tool")
    case "$host_tool" in /*) ;; *) exit 2;; esac
    ln -s "$host_tool" "$work/bin/$tool"
done
# Placeholder command paths are never executed. Their contents would fail if invoked.
for tool in diff patch gzip tar tclsh gmake gperf bison flex groff perl; do
    printf '#!/bin/sh\nexit 99\n' > "$work/bin/$tool"
    chmod +x "$work/bin/$tool"
done
ln -s "$real_pc" "$work/bin/pkg-config"
for module in libcrypto libpcre2-8 liblz4 zlib; do
    cat > "$work/pc/$module.pc" <<PC
Name: $module
Description: inert local metadata fixture
Version: 3.1.0
Libs:
Cflags:
PC
done
cat > "$work/bin/pkg_info" <<'DB'
#!/bin/sh
# Fixture only: known local file-to-package records and declared metadata.
set -eu
[ -z "${PKG_PATH+x}" ] || exit 99
case "$1" in
-V) printf '%s\n' 20261228;;
-Fe)
    file=$2
    case "$file" in
      "$FIXTURE/bin/diff") owner=diffutils-3.10;;
      "$FIXTURE/bin/patch") owner=patch-2.8;;
      "$FIXTURE/bin/gzip") owner=gzip-1.13;;
      "$FIXTURE/bin/tar") owner=gtar-1.35;;
      "$FIXTURE/bin/tclsh") owner=tcl-8.6.16;;
      "$FIXTURE/bin/gmake") owner=gmake-4.4.1;;
      "$FIXTURE/bin/pkg-config") owner=pkgconf-2.4;;
      "$FIXTURE/bin/gperf") owner=gperf-3.1;;
      "$FIXTURE/bin/bison") owner=bison-3.8.2;;
      "$FIXTURE/bin/flex") owner=flex-2.6.4;;
      "$FIXTURE/bin/groff") owner=groff-1.23;;
      "$FIXTURE/bin/perl") owner=perl-5.40;;
      "$FIXTURE/pc/libcrypto.pc"|"$FIXTURE/lib/libcrypto.so.3") owner=openssl-3.1.0;;
      "$FIXTURE/include/pcre2.h") owner=pcre2-10.45;;
      "$FIXTURE/pc/libpcre2-8.pc") owner=pcre2-10.45;;
      "$FIXTURE/pc/liblz4.pc") owner=lz4-1.10;;
      "$FIXTURE/pc/zlib.pc") owner=zlib-1.3.1;;
      *) exit 1;;
    esac
    if [ "$owner" = diffutils-3.10 ]; then
        case "$CASE" in
            unowned) exit 1;;
            empty-owner) exit 0;;
            multiple-owner) printf '%s\n' "$owner" 'other-1.0'; exit 0;;
        esac
    fi
    printf '%s\n' "$owner"
    ;;
-e)
    if [ "$CASE" = stale-owner ] && [ "$2" = diffutils-3.10 ]; then exit 1; fi
    printf '%s\n' "$2";;
-Q)
    case "$2" in
    PKGPATH)
        case "$3" in
            diffutils-*) origin=devel/diffutils;;
            patch-*) origin=devel/patch;;
            gzip-*) origin=archivers/gzip;;
            gtar-*) origin=archivers/gtar;;
            tcl-*) origin=lang/tcl;;
            gmake-*) origin=devel/gmake;;
            pkgconf-*) origin=devel/pkgconf;;
            gperf-*) origin=devel/gperf;;
            bison-*) origin=devel/bison;;
            flex-*) origin=devel/flex;;
            groff-*) origin=textproc/groff;;
            perl-*) origin=lang/perl5;;
            openssl-*) origin=security/openssl;;
            pcre2-*) origin=devel/pcre2;;
            lz4-*) origin=archivers/lz4;;
            zlib-*) origin=devel/zlib;;
            *) exit 1;;
        esac
        if [ "$3" = openssl-3.1.0 ]; then
            case "$CASE" in
                wrong-origin) origin=security/other;;
                no-origin) exit 0;;
                invalid-origin) origin=openssl;;
            esac
        fi
        printf '%s\n' "$origin";;
    LICENSE)
        if [ "$3" = diffutils-3.10 ]; then
            case "$CASE" in
                no-license) exit 0;;
                multiline-license) printf '%s\n' 'one' 'two'; exit 0;;
            esac
        fi
        printf '%s\n' 'fixture-license';;
    *) exit 2;;
    esac;;
*) exit 2;;
esac
DB
chmod +x "$work/bin/pkg_info"
run_case() {
    case_name=$1; expected=$2
    rc=0
    PATH="$work/bin" FIXTURE="$work" CASE="$case_name" PKG_CONFIG_PATH= PKG_CONFIG_LIBDIR="$work/pc" \
        "$probe_shell" "$root/scripts/check-pkgsrc-dependency-inventory.sh" > "$work/$case_name.log" 2>&1 || rc=$?
    if [ "$expected" = OK ]; then
        [ "$rc" -eq 0 ] && grep -Fx BK_PKGSRC_DEPENDENCY_METADATA_COMPLETE "$work/$case_name.log" >/dev/null
        awk -F '\t' 'NF==8 && $1!="role" {if($8!="OK")bad=1; names=names " " $2;n++} END{exit bad || n!=16 || names!=" diff patch gzip tar tclsh gmake pkg-config gperf bison flex groff perl libcrypto libpcre2-8 liblz4 zlib"}' "$work/$case_name.log"
        grep -F "$work/pc/libcrypto.pc" "$work/$case_name.log" >/dev/null
    else
        [ "$rc" -eq 1 ] && grep -Fx BK_PKGSRC_DEPENDENCY_INVENTORY_REVIEW_REQUIRED "$work/$case_name.log" >/dev/null
        ! grep -Fx BK_PKGSRC_DEPENDENCY_METADATA_COMPLETE "$work/$case_name.log" >/dev/null
        awk -F '\t' -v wanted="$expected" '$8==wanted{found=1} END{exit !found}' "$work/$case_name.log"
    fi
    printf 'PASS %s (%s)\n' "$case_name" "$expected"
}
run_case complete OK
mv "$work/bin/tclsh" "$work/tclsh.saved"
run_case missing-tool MISSING_PATH
mv "$work/tclsh.saved" "$work/bin/tclsh"
for name in unowned empty-owner multiple-owner; do run_case "$name" OWNER_UNVERIFIED; done
run_case stale-owner OWNER_NOT_INSTALLED
run_case wrong-origin ORIGIN_MISMATCH
run_case no-origin ORIGIN_UNRECORDED
run_case invalid-origin ORIGIN_UNRECORDED
run_case no-license LICENSE_UNRECORDED
run_case multiline-license LICENSE_UNRECORDED
mv "$work/pc/zlib.pc" "$work/pc/zlib.saved"
run_case missing-module MODULE_UNAVAILABLE
mv "$work/pc/zlib.saved" "$work/pc/zlib.pc"
mv "$work/bin/pkg-config" "$work/real-pc"
cat > "$work/bin/pkg-config" <<'PC'
#!/bin/sh
if [ "$1" = --variable=pcfiledir ] && [ "$2" = zlib ]; then
    case "$CASE" in
        absolute-missing-pcfile) printf '%s\n' "$FIXTURE/missing";;
        *) printf '%s\n' relative;;
    esac
else
    exec "$FIXTURE/real-pc" "$@"
fi
PC
chmod +x "$work/bin/pkg-config"
run_case invalid-pcfile PCFILE_UNAVAILABLE
run_case absolute-missing-pcfile PCFILE_UNAVAILABLE
rm "$work/bin/pkg-config"; mv "$work/real-pc" "$work/bin/pkg-config"
cp "$work/pc/libcrypto.pc" "$work/libcrypto.saved"
sed 's/Version: 3.1.0/Version: 4.0.0/' "$work/libcrypto.saved" > "$work/pc/libcrypto.pc"
run_case new-libcrypto MODULE_VERSION_UNSUPPORTED
cp "$work/libcrypto.saved" "$work/pc/libcrypto.pc"
selected_run() {
    label=$1; expected=$2; input=$3; rc=0
    PATH="$work/bin" FIXTURE="$work" CASE=complete PKG_PATH=/not-a-real-local-package-dir \
        PKG_CONFIG_PATH= PKG_CONFIG_LIBDIR="$work/pc" \
        "$probe_shell" "$root/scripts/check-pkgsrc-dependency-inventory.sh" --selected-files "$input" \
        > "$work/selected-$label.log" 2>&1 || rc=$?
    case "$expected" in
        OK) [ "$rc" -eq 0 ]; grep -Fx BK_PKGSRC_SELECTED_FILES_COMPLETE "$work/selected-$label.log"; \
            awk -F '\t' '$1=="selected-file" {if($8!="OK")bad=1; n++} END{exit bad || n!=2}' "$work/selected-$label.log";;
        INVALID) [ "$rc" -eq 2 ]; ! grep -Fx BK_PKGSRC_DEPENDENCY_METADATA_COMPLETE "$work/selected-$label.log";;
        *) [ "$rc" -eq 1 ]; ! grep -Fx BK_PKGSRC_SELECTED_FILES_COMPLETE "$work/selected-$label.log"; \
            awk -F '\t' -v wanted="$expected" '$1=="selected-file" && $8==wanted{found=1} END{exit !found}' "$work/selected-$label.log";;
    esac
    printf 'PASS selected %s (%s)\n' "$label" "$expected"
}
printf 'crypto-library\t%s\tsecurity/openssl\npcre-header\t%s\tdevel/pcre2\n' \
    "$work/lib/libcrypto.so.3" "$work/include/pcre2.h" > "$work/selected-good"
selected_run complete OK "$work/selected-good"
sed 's@security/openssl@security/other@' "$work/selected-good" > "$work/selected-wrong"
selected_run origin ORIGIN_MISMATCH "$work/selected-wrong"
printf 'crypto-library\t%s\tsecurity/openssl\n' "$work/lib/libcrypto.so" > "$work/selected-link"
selected_run link SELECTED_LINK_UNVERIFIED "$work/selected-link"
printf 'crypto-library\t%s\tsecurity/openssl\n' "$work/lib/absent" > "$work/selected-missing"
selected_run missing MISSING_PATH "$work/selected-missing"
printf '%s\n' unowned > "$work/lib/unowned.so.3"
printf 'crypto-library\t%s\tsecurity/openssl\n' "$work/lib/unowned.so.3" > "$work/selected-unowned"
selected_run unowned OWNER_UNVERIFIED "$work/selected-unowned"
cat "$work/selected-good" "$work/selected-good" > "$work/selected-duplicate"
selected_run duplicate INVALID "$work/selected-duplicate"
printf 'name\trelative.so\tsecurity/openssl\n' > "$work/selected-relative"
selected_run relative INVALID "$work/selected-relative"
printf 'name\t%s\tsecurity/openssl\n' "$work/lib/../lib/libcrypto.so.3" > "$work/selected-noncanonical"
selected_run noncanonical INVALID "$work/selected-noncanonical"
printf 'name\t%s\tsecurity/openssl\tgarbage\n' "$work/lib/libcrypto.so.3" > "$work/selected-extra"
selected_run extra INVALID "$work/selected-extra"
: > "$work/selected-empty"
selected_run empty INVALID "$work/selected-empty"
sed 's/Version: 3.1.0/Version: 1.1.1/' "$work/libcrypto.saved" > "$work/pc/libcrypto.pc"
run_case old-libcrypto MODULE_VERSION_TOO_OLD
printf '%s\n' 'BK_PKGSRC_DEPENDENCY_FIXTURE_TESTS_OK'
