#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Real host tools plus isolated, inert command-output rejection fixtures.
set -eu
test "$#" -le 1 || { echo "usage: $0 [sh|dash|bash]" >&2; exit 2; }
probe_shell=${1:-sh}
case "$probe_shell" in sh|dash|bash) ;; *) echo "unsupported test shell" >&2; exit 2;; esac
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
probe="$root/scripts/check-pkgsrc-bootstrap-toolchain.sh"
work=$(mktemp -d)
trap 'rm -rf "$work"' 0
trap 'exit 1' HUP INT TERM
mkdir "$work/bin"
tools="sh dirname mktemp rm mkdir cat uname grep cc gmake tclsh pkg-config"
# GCC may launch assembler/linker by name. Clang can use an integrated
# assembler; do not make a separate as binary a new prerequisite.
if [ "$probe_shell" != sh ]; then tools="$tools $probe_shell"; fi
for optional in as ld; do
    if command -v "$optional" >/dev/null 2>&1; then tools="$tools $optional"; fi
done
if [ "$(uname -s)" = FreeBSD ]; then tools="$tools freebsd-version"; fi
for tool in $tools; do
    path=$(command -v "$tool")
    case "$path" in /*) ;; *) echo "not an absolute host tool: $tool" >&2; exit 1;; esac
    test -f "$path" && test -x "$path"
    ln -s "$path" "$work/bin/$tool"
done
real_cc=$(command -v cc)
export real_cc
run() { PATH="$work/bin" "$probe_shell" "$probe" > "$work/out" 2> "$work/err"; }
reject() {
    expected=$1
    if run; then echo "unexpected accepted bootstrap fixture: $expected" >&2; exit 1; fi
    if grep -F 'BK_PKGSRC_BOOTSTRAP_TOOLCHAIN_OK' "$work/out"; then exit 1; fi
    grep -F "$expected" "$work/err" >/dev/null || { cat "$work/err" >&2; exit 1; }
}
# Real compiler, make, Tcl and pkg-config, not just version strings.
run || { cat "$work/err" >&2; exit 1; }
grep -Fx 'BK_PKGSRC_BOOTSTRAP_TOOLCHAIN_OK' "$work/out"
awk -F '\t' '
 /^BOOTSTRAP_HOST=/ {host=NR; next}
 NR==host+1 && host {if ($0!="tool\tpath\tversion")bad=1}
 host && NR>=host+2 && NR<=host+5 {if (NF!=3 || $2 !~ /^\// || $3=="") bad=1; names=names " " $1}
 END{exit bad || !host || NR!=host+6 || names!=" cc gmake pkg-config tclsh"}
' "$work/out"
for tool in cc gmake tclsh pkg-config; do
    mv "$work/bin/$tool" "$work/saved"
    reject "missing executable $tool"
    mv "$work/saved" "$work/bin/$tool"
done
fake() {
    tool=$1
    mv "$work/bin/$tool" "$work/saved"
    cat > "$work/bin/$tool"
    chmod +x "$work/bin/$tool"
}
restore() { rm "$work/bin/$1"; mv "$work/saved" "$work/bin/$1"; }
fake cc <<'SH'
#!/bin/sh
if [ "$1" = --version ]; then printf '%s\n' 'cc C11 test fixture'; exit 0; fi
exec "$real_cc" "$@" -std=c11
SH
reject 'strict C17 native compile/link failed'
restore cc
fake cc <<'SH'
#!/bin/sh
if [ "$1" = --version ]; then printf '%s\n' 'cc test fixture'; fi
exit 0
SH
reject 'compiler did not produce link output'
restore cc
fake gmake <<'SH'
#!/bin/sh
printf '%s\n' 'Other make'
SH
reject 'GNU make required'
restore gmake
fake gmake <<'SH'
#!/bin/sh
if [ "$1" = --version ]; then printf '%s\n' 'GNU Make 4.4 test fixture'; fi
exit 0
SH
reject 'GNU make fixture output mismatch'
restore gmake
fake tclsh <<'SH'
#!/bin/sh
printf '%s\n' '8.5.19' TCL_BOOTSTRAP_PROBE_OK
SH
reject 'Tcl 8.6 or newer required'
restore tclsh
fake tclsh <<'SH'
#!/bin/sh
printf '%s\n' '8.6.16'
SH
reject 'missing Tcl fixture marker'
restore tclsh
fake pkg-config <<'SH'
#!/bin/sh
case "$1" in
--version) printf '%s\n' 1.8.1;;
--exists) exit 0;;
--modversion) printf '%s\n' 1.2.3;;
--cflags) printf '%s\n' -DBK_BOOTSTRAP_FIXTURE=1; exit 1;;
--libs) printf '%s\n' -lbk_bootstrap_fixture;;
esac
SH
reject 'pkg-config fixture output mismatch'
restore pkg-config
fake pkg-config <<'SH'
#!/bin/sh
case "$1" in
--version) printf '%s\n' 1.8.1;;
--exists) exit 0;;
--modversion) printf '%s\n' 1.2.3;;
--cflags) printf '%s\n' '-DBK_BOOTSTRAP_FIXTURE=1 -DEXTRA=1';;
--libs) printf '%s\n' -lbk_bootstrap_fixture;;
esac
SH
reject 'pkg-config fixture output mismatch'
restore pkg-config
run
grep -Fx 'BK_PKGSRC_BOOTSTRAP_TOOLCHAIN_OK' "$work/out"
printf '%s\n' 'PASS: four missing tools, C11 mode, absent output, wrong make, false make, old Tcl, absent marker and two pkg-config rejection cases'
