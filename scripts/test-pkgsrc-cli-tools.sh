#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Probe contract regression. Use existing host system tools and inert
# shell test doubles; never launch a BitKeeper image.
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' 0
trap 'exit 1' HUP INT TERM
mkdir "$work/bin"
tools="sh dirname mktemp rm mkdir cmp cat uname grep diff patch gzip tar"
if [ "$(uname -s)" = FreeBSD ]; then tools="$tools freebsd-version"; fi
for tool in $tools; do
    path=$(command -v "$tool")
    case "$path" in /*) ;; *) echo "not an absolute host tool: $tool" >&2; exit 1;; esac
    test -f "$path" && test -x "$path"
    ln -s "$path" "$work/bin/$tool"
done
probe="$root/scripts/check-pkgsrc-cli-tools.sh"
run() { PATH="$work/bin" sh "$probe" > "$work/out" 2> "$work/err"; }
reject() {
    expected=$1
    if run; then echo "unexpected accepted tool fixture: $expected" >&2; exit 1; fi
    if grep -F 'BK_PKGSRC_CLI_TOOLS_OK' "$work/out"; then exit 1; fi
    grep -F "$expected" "$work/err" >/dev/null
}
run
grep -Fx 'BK_PKGSRC_CLI_TOOLS_OK' "$work/out"
awk -F '\t' '
 /^CLI_TOOL_HOST=/ {host=NR; next}
 NR==host+1 && host {if ($0!="tool\tpath\tversion")bad=1}
 host && NR>=host+2 && NR<=host+5 {if (NF!=3 || $2 !~ /^\// || $3=="") bad=1; names=names " " $1}
 END{exit bad || !host || NR!=host+6 || names!=" diff patch gzip tar"}
' "$work/out"
for tool in diff patch gzip tar; do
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
fake diff <<'SH'
#!/bin/sh
printf '%s\n' 'Other diff'
SH
reject 'GNU diffutils required'
restore diff
fake diff <<'SH'
#!/bin/sh
if [ "$1" = --version ]; then printf '%s\n' 'diff (GNU diffutils) test fixture'; fi
exit 0
SH
reject 'diff -u did not report an ordinary change'
restore diff
fake patch <<'SH'
#!/bin/sh
if [ "$1" = --version ]; then printf '%s\n' 'GNU patch test fixture'; fi
exit 0
SH
reject 'patch output differs from expected text'
restore patch
fake gzip <<'SH'
#!/bin/sh
if [ "$1" = --version ]; then printf '%s\n' 'gzip test fixture'; fi
exit 0
SH
reject 'gzip produced no stream'
restore gzip
fake tar <<'SH'
#!/bin/sh
if [ "$1" = --version ]; then printf '%s\n' 'tar test fixture'; fi
exit 0
SH
reject 'tar member inventory mismatch'
restore tar
run
grep -Fx 'BK_PKGSRC_CLI_TOOLS_OK' "$work/out"
printf '%s\n' 'PASS: four missing tools, wrong implementation, four false-success cases rejected'
