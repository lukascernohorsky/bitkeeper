#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Real production compile/link probes and inert metadata rejection cases.
# Requires actual host system development libraries; no target image runs.
set -eu
test "$#" -le 1 || { echo "usage: $0 [sh|dash|bash]" >&2; exit 2; }
probe_shell=${1:-sh}
case "$probe_shell" in sh|dash|bash) ;; *) echo "unsupported test shell" >&2; exit 2;; esac
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
probe="$root/scripts/check-pkgsrc-system-linkage.sh"
work=$(mktemp -d)
trap 'rm -rf "$work"' 0
trap 'exit 1' HUP INT TERM
mkdir "$work/bin"
real_pkg_config=$(command -v pkg-config)
case "$real_pkg_config" in /*) ;; *) echo "not an absolute pkg-config" >&2; exit 1;; esac
export real_pkg_config
cat > "$work/bin/pkg-config" <<'SH'
#!/bin/sh
case "$mode:$1:$2" in
missing-pcre:--exists:libpcre2-8|missing-lz4:--exists:liblz4|missing-zlib:--exists:zlib)
    exit 1;;
missing-crypto:--exists:libcrypto*) exit 1;;
version-fail:--modversion:libpcre2-8) printf '%s\n' fake; exit 1;;
version-multiline:--modversion:libpcre2-8) printf '%s\n' one two; exit 0;;
cflags-fail:--cflags:liblz4) printf '%s\n' '-I/unused'; exit 1;;
libs-fail:--libs:zlib) printf '%s\n' '-lz'; exit 1;;
libs-empty:--libs:zlib) exit 0;;
libs-space:--libs:zlib) printf '%s\n' ' '; exit 0;;
# Actual compiler/linker must refuse these flags. No fallback to a
# working default library or to bundled dependencies is permitted.
bad-header:--cflags:libpcre2-8) printf '%s\n' '-include bk_pkgsrc_fixture_missing_header.h'; exit 0;;
bad-library:--libs:zlib) printf '%s\n' '-lbk_pkgsrc_fixture_missing_library'; exit 0;;
esac
exec "$real_pkg_config" "$@"
SH
chmod +x "$work/bin/pkg-config"
run() { mode=$1 PATH="$work/bin:$PATH" "$probe_shell" "$probe" > "$work/out" 2> "$work/err"; }
reject() {
    if run "$1"; then echo "unexpected accepted metadata fixture: $1" >&2; exit 1; fi
    if grep -F 'BK_PKGSRC_SYSTEM_LINKAGE_OK' "$work/out"; then exit 1; fi
    grep -F "$2" "$work/err" >/dev/null || { cat "$work/err" >&2; exit 1; }
}
run normal || { cat "$work/err" >&2; exit 1; }
grep -Fx 'BK_PKGSRC_SYSTEM_LINKAGE_OK' "$work/out"
awk -F '\t' '
 /^SYSTEM_LINKAGE_HOST=/ {host=NR; next}
 NR==host+1 && host {if ($0!~/^CC=\//)bad=1}
 NR==host+2 && host {if ($0!~/^PKG_CONFIG=\//)bad=1}
 NR==host+3 && host {if ($0!="module\tversion\tcflags\tlibs")bad=1}
 host && NR>=host+4 && NR<=host+7 {if (NF!=4 || $2=="" || $4=="")bad=1; names=names " " $1}
 END{exit bad || !host || NR!=host+8 || names!=" libcrypto libpcre2-8 liblz4 zlib"}
' "$work/out"
reject missing-pcre 'missing pkg-config module libpcre2-8'
reject missing-lz4 'missing pkg-config module liblz4'
reject missing-zlib 'missing pkg-config module zlib'
if [ "$(uname -s)" != FreeBSD ]; then
    reject missing-crypto 'system OpenSSL 3.x pkg-config module required'
fi
reject version-fail 'cannot read version for libpcre2-8'
reject version-multiline 'invalid multiline metadata or version for libpcre2-8'
reject cflags-fail 'cannot read compiler flags for liblz4'
reject libs-fail 'cannot read linker flags for zlib'
reject libs-empty 'empty linker flags for zlib'
reject libs-space 'empty linker flags for zlib'
reject bad-header 'production system dependency compile/link failed'
reject bad-library 'production system dependency compile/link failed'
run normal
grep -Fx 'BK_PKGSRC_SYSTEM_LINKAGE_OK' "$work/out"
printf '%s\n' 'PASS: actual production dependency probes, metadata failure/empty output, missing modules, and strict compile/link refusal without fallback'
