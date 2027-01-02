#!/bin/sh
# Offline unit/smoke tests for the build infrastructure.
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
sh "$root/scripts/check-freebsd-test-release.sh" --if-freebsd
sh "$root/scripts/test-freebsd-release.sh"
sh "$root/scripts/test-rpm-gui-profile.sh"
sh "$root/scripts/test-arch-gui-profile.sh"
sh "$root/scripts/test-gentoo-gui-profile.sh"
sh "$root/scripts/test-alpine-gui-profile.sh"
sh "$root/scripts/test-private-needed-check.sh"
sh "$root/scripts/test-elf-hardening-check.sh"
sh "$root/scripts/test-staged-permissions.sh"
sh "$root/scripts/test-pkgsrc-notices.sh"
sh "$root/scripts/test-pkgsrc-stage-plist.sh"
sh "$root/scripts/test-shell-syntax.sh"
sh "$root/scripts/test-gui-regression-log.sh"
sh "$root/scripts/check-shell-syntax.sh" "$root/configure" "$root"/scripts/*.sh
"$root/configure" --help >/dev/null
if "$root/configure" --not-a-valid-option >/dev/null 2>&1; then exit 1; fi
for option in --with-legacy-digest=invalid --with-legacy-digest=tomcrypt --with-tommath=system --with-tomcrypt=bundled; do
    if "$root/configure" "$option" >/dev/null 2>&1; then exit 1; fi
done
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' 0
trap 'exit 1' HUP INT TERM
# Both configure frontends must report the digest implementation alongside
# the C dependency origins; Tcl's provider remains a separate setting.
makecmd=${MAKE:-}
if [ -z "$makecmd" ]; then
    makecmd=$(command -v gmake || command -v make)
fi
mkdir -p "$tmp/summary/build" "$tmp/summary/src"
printf '%s\n' 'TCL_ORIGIN := system' > "$tmp/summary/build/config.mk"
cp "$root/Makefile" "$tmp/summary/Makefile"
cp "$root/Makefile.out" "$tmp/summary/Makefile.out"
for provider in cng libcrypto; do
    cat > "$tmp/summary/src/conf.mk" <<SUMMARY
LEGACY_DIGEST_PROVIDER=$provider
LZ4_ORIGIN=bundled
PCRE_ORIGIN=system
SUMMARY
    cat "$tmp/summary/build/config.mk" "$tmp/summary/src/conf.mk" > "$tmp/summary-want"
    for frontend in Makefile Makefile.out; do
        (cd "$tmp/summary"; "$makecmd" --no-print-directory -s -f "$frontend" config-summary) > "$tmp/summary-got"
        cmp "$tmp/summary-want" "$tmp/summary-got"
    done
done
printf '%s\n' 'PASS: both config-summary frontends expose configured digest provider independently of dependency origins'
mkdir -p "$tmp/scripts" "$tmp/vendor/archives" "$tmp/fixture-1"
cp "$root/scripts/vendor.sh" "$root/scripts/install.sh" "$tmp/scripts/"
cp "$root/LICENSE" "$root/NOTICE" "$tmp/"
for component in diffutils patch; do
    mkdir -p "$tmp/src/gnu/$component"
    cp "$root/src/gnu/$component/COPYING" "$tmp/src/gnu/$component/"
done
echo fixture > "$tmp/fixture-1/data"
tar -czf "$tmp/vendor/archives/fixture.tar.gz" -C "$tmp" fixture-1
file="$tmp/vendor/archives/fixture.tar.gz"
if command -v sha256sum >/dev/null 2>&1; then
    digest=$(sha256sum "$file" | awk '{print $1}')
elif command -v sha256 >/dev/null 2>&1; then
    digest=$(sha256 -q "$file")
else
    digest=$(shasum -a 256 "$file" | awk '{print $1}')
fi
printf 'fixture|1|fixture.tar.gz|%s|https://example.invalid/fixture.tar.gz\n' "$digest" > "$tmp/vendor/sources.lock"
sh "$tmp/scripts/vendor.sh" check fixture
sh "$tmp/scripts/vendor.sh" extract fixture
test "$(cat "$tmp/vendor/sources/fixture-1/data")" = fixture
if sh "$tmp/scripts/vendor.sh" check unknown; then exit 1; fi
printf x >> "$file"
if sh "$tmp/scripts/vendor.sh" check fixture; then exit 1; fi
mkdir -p "$tmp/image/man/man1" "$tmp/image/gui/lib"
printf "help fixture\n" > "$tmp/image/bkhelp.txt"
printf "GUI fixture\n" > "$tmp/image/gui/lib/citool"
printf '#!/bin/sh\nexit 0\n' > "$tmp/image/bk"
chmod +x "$tmp/image/bk"
touch "$tmp/image/man/man1/bk.1" "$tmp/image/man/man1/diff.1"
sh "$tmp/scripts/install.sh" "$tmp/image" "$tmp/stage" /usr/bin /usr/lib/bitkeeper /usr/share/bitkeeper /usr/share/man /usr/share/doc/bitkeeper
test "$(readlink "$tmp/stage/usr/bin/bk")" = ../lib/bitkeeper/bk
test -x "$tmp/stage/usr/bin/bk"
test -f "$tmp/stage/usr/share/man/man1/bk.1"
test ! -f "$tmp/stage/usr/share/man/man1/diff.1"
cmp "$root/LICENSE" "$tmp/stage/usr/share/doc/bitkeeper/LICENSE"
cmp "$root/NOTICE" "$tmp/stage/usr/share/doc/bitkeeper/NOTICE"
test ! -e "$tmp/stage/usr/lib/bitkeeper/runtime"
test -L "$tmp/stage/usr/lib/bitkeeper/gui"
test "$(cat "$tmp/stage/usr/lib/bitkeeper/.bk-data-path")" = ../../share/bitkeeper
test -f "$tmp/stage/usr/share/bitkeeper/gui/lib/citool"
cmp "$tmp/stage/usr/lib/bitkeeper/bkhelp.txt" "$tmp/stage/usr/share/bitkeeper/bkhelp.txt"
sh "$tmp/scripts/install.sh" "$tmp/image" "$tmp/stage" /usr/bin /usr/lib/bitkeeper /usr/share/bitkeeper /usr/share/man /usr/share/doc/bitkeeper
mv "$tmp/stage" "$tmp/relocated"
test -f "$tmp/relocated/usr/lib/bitkeeper/gui/lib/citool"
"$tmp/relocated/usr/bin/bk"
mv "$tmp/relocated" "$tmp/stage"
"$tmp/stage/usr/bin/bk"
sh "$tmp/scripts/install.sh" "$tmp/image" "$tmp/direct" /usr/bin /usr/lib/bitkeeper /usr/share/bitkeeper /usr/share/man /usr/share/doc/bitkeeper no
test ! -e "$tmp/direct/usr/lib/bitkeeper/gui"
test ! -L "$tmp/direct/usr/lib/bitkeeper/gui"
test -f "$tmp/direct/usr/share/bitkeeper/gui/lib/citool"
test "$(cat "$tmp/direct/usr/lib/bitkeeper/.bk-data-path")" = ../../share/bitkeeper
cmp "$root/LICENSE" "$tmp/direct/usr/share/doc/bitkeeper/LICENSE"
cmp "$root/NOTICE" "$tmp/direct/usr/share/doc/bitkeeper/NOTICE"
# A native cursor extension belongs in the architecture-dependent private
# runtime. Both data-link layouts survive relocation and explicit fallback.
cp -R "$tmp/image" "$tmp/cursor-image"
mkdir -p "$tmp/cursor-image/gui/lib/nativeui"
printf 'ordinary module fixture\n' > "$tmp/cursor-image/gui/lib/nativeui/nativecursor.so"
sh "$root/scripts/stage-nativecursor.sh" "$tmp/cursor-image"
test ! -e "$tmp/cursor-image/gui/lib/nativeui/nativecursor.so"
test -f "$tmp/cursor-image/nativeui/nativecursor.so"
for compat in yes no; do
    cstage="$tmp/cursor-stage-$compat"
    sh "$tmp/scripts/install.sh" "$tmp/cursor-image" "$cstage" /usr/bin /usr/lib/bitkeeper /usr/share/bitkeeper /usr/share/man /usr/share/doc/bitkeeper "$compat"
    test -f "$cstage/usr/lib/bitkeeper/nativeui/nativecursor.so"
    test -L "$cstage/usr/share/bitkeeper/gui/lib/nativeui/nativecursor.so"
    cmp "$tmp/cursor-image/nativeui/nativecursor.so" "$cstage/usr/share/bitkeeper/gui/lib/nativeui/nativecursor.so"
    mv "$cstage" "$cstage-relocated"
    cmp "$tmp/cursor-image/nativeui/nativecursor.so" "$cstage-relocated/usr/share/bitkeeper/gui/lib/nativeui/nativecursor.so"
    sh "$tmp/scripts/install.sh" "$tmp/image" "$cstage-relocated" /usr/bin /usr/lib/bitkeeper /usr/share/bitkeeper /usr/share/man /usr/share/doc/bitkeeper "$compat"
    test ! -e "$cstage-relocated/usr/share/bitkeeper/gui/lib/nativeui/nativecursor.so"
    test ! -L "$cstage-relocated/usr/share/bitkeeper/gui/lib/nativeui/nativecursor.so"
done
badcursor="$tmp/cursor-wrong-link"
mkdir -p "$badcursor/usr/share/bitkeeper/gui/lib/nativeui"
ln -s unrelated.so "$badcursor/usr/share/bitkeeper/gui/lib/nativeui/nativecursor.so"
if sh "$tmp/scripts/install.sh" "$tmp/cursor-image" "$badcursor" /usr/bin /usr/lib/bitkeeper /usr/share/bitkeeper /usr/share/man /usr/share/doc/bitkeeper; then exit 1; fi
test "$(readlink "$badcursor/usr/share/bitkeeper/gui/lib/nativeui/nativecursor.so")" = unrelated.so
test ! -e "$badcursor/usr/lib/bitkeeper/bk"
# Private dependency notices must survive both installation layouts.
mkdir -p "$tmp/image/runtime/licenses/tcl" "$tmp/image/licenses/lz4"
printf '%s\n' 'fixture Tcl notice' > "$tmp/image/runtime/licenses/tcl/license.terms"
printf '%s\n' 'fixture library notice' > "$tmp/image/licenses/lz4/LICENSE"
for layout in yes no; do
    sh "$tmp/scripts/install.sh" "$tmp/image" "$tmp/private-$layout" /usr/bin /usr/lib/bitkeeper /usr/share/bitkeeper /usr/share/man /usr/share/doc/bitkeeper "$layout"
    cmp "$tmp/image/runtime/licenses/tcl/license.terms" "$tmp/private-$layout/usr/lib/bitkeeper/runtime/licenses/tcl/license.terms"
    cmp "$tmp/image/licenses/lz4/LICENSE" "$tmp/private-$layout/usr/lib/bitkeeper/licenses/lz4/LICENSE"
done
# Verify tracked GNU notices in both installation layouts.
for layout in stage direct; do
    for component in diffutils patch; do
        cmp "$root/src/gnu/$component/COPYING" "$tmp/$layout/usr/share/doc/bitkeeper/licenses/$component/COPYING"
    done
done
# Missing or empty GNU notices must fail before installation.
for component in diffutils patch; do
    notice="$tmp/src/gnu/$component/COPYING"
    rm "$notice"
    if sh "$tmp/scripts/install.sh" "$tmp/image" "$tmp/no-gnu" /usr/bin /usr/lib/bitkeeper /usr/share/bitkeeper /usr/share/man /usr/share/doc/bitkeeper; then exit 1; fi
    test ! -e "$tmp/no-gnu"
    touch "$notice"
    if sh "$tmp/scripts/install.sh" "$tmp/image" "$tmp/no-gnu" /usr/bin /usr/lib/bitkeeper /usr/share/bitkeeper /usr/share/man /usr/share/doc/bitkeeper; then exit 1; fi
    test ! -e "$tmp/no-gnu"
    cp "$root/src/gnu/$component/COPYING" "$notice"
done
# Required notices must be present before creating an installation tree.
rm "$tmp/NOTICE"
if sh "$tmp/scripts/install.sh" "$tmp/image" "$tmp/no-notice" /usr/bin /usr/lib/bitkeeper /usr/share/bitkeeper /usr/share/man /usr/share/doc/bitkeeper; then exit 1; fi
test ! -e "$tmp/no-notice"
# An inert installer fixture verifies profile transitions and preflight atomicity.
sh "$root/scripts/test-install-profile.sh"
sh "$root/scripts/test-install-preflight.sh"
# Native Tcl filters must preserve bytes and match the legacy formats.
tcl=${BUILD_TCLSH:-${TCLSH:-}}
if [ -z "$tcl" ]; then
    tcl=$(command -v tclsh || command -v tclsh9.1 || command -v tclsh9.0 || command -v tclsh8.6)
fi
TCLSH="$tcl" sh "$root/scripts/test-smoke-layout.sh"
MAKE="$makecmd" "$tcl" "$root/scripts/test-version-metadata.tcl"
sh "$root/scripts/test-gui-probe.sh"
sh "$root/scripts/test-version-capture.sh"
sh "$root/scripts/test-clone-capture.sh"
sh "$root/scripts/test-parent-capture.sh"
sh "$root/scripts/test-pull-push-capture.sh"
sh "$root/scripts/test-gui-repository-isolation.sh"
sh "$root/scripts/test-ci-checkout-evidence.sh"
"$tcl" "$root/scripts/test-regression-evidence.tcl"
"$tcl" "$root/scripts/test-workflow-evidence.tcl"
sh "$root/scripts/test-provider-needed.sh"
sh "$root/scripts/test-freebsd-package-profile.sh"
CC="${BUILD_CC:-cc}" sh "$root/scripts/test-dependency-key.sh"
CC="${BUILD_CC:-cc}" sh "$root/scripts/test-interpreter-selection.sh"
# Test the production arithmetic helper with the native compiler and Tcl oracle.
CC="${BUILD_CC:-cc}" TCLSH="$tcl" sh "$root/scripts/test-rootid-native.sh"
CC="${BUILD_CC:-cc}" TCLSH="$tcl" sh "$root/scripts/test-crc32c-native.sh"
CC="${BUILD_CC:-cc}" TCLSH="$tcl" sh "$root/scripts/test-data-native.sh"
CC="${BUILD_CC:-cc}" TCLSH="$tcl" sh "$root/scripts/test-fread-native.sh"
CC="${BUILD_CC:-cc}" sh "$root/scripts/test-graph-compression-ownership-native.sh"
CC="${BUILD_CC:-cc}" sh "$root/scripts/test-consolidated-log-ownership-native.sh"
CC="${BUILD_CC:-cc}" sh "$root/scripts/test-bam-pull-ownership-native.sh"
CC="${BUILD_CC:-cc}" sh "$root/scripts/test-clean-pfile-ownership-native.sh"
CC="${BUILD_CC:-cc}" sh "$root/scripts/test-merge-db-ownership-native.sh"
CC="${BUILD_CC:-cc}" sh "$root/scripts/test-cli-owned-vectors-native.sh"
CC="${BUILD_CC:-cc}" sh "$root/scripts/test-query-owned-options-native.sh"
CC="${BUILD_CC:-cc}" sh "$root/scripts/test-shellsplit-growth-native.sh"
CC="${BUILD_CC:-cc}" sh "$root/scripts/test-get-output-ownership-native.sh"
CC="${BUILD_CC:-cc}" sh "$root/scripts/test-xfile-path-native.sh"
CC="${BUILD_CC:-cc}" sh "$root/scripts/test-resolve-ownership-native.sh"
CC="${BUILD_CC:-cc}" sh "$root/scripts/test-number-path-native.sh"
CC="${BUILD_CC:-cc}" sh "$root/scripts/test-cli-owned-values-native.sh"
CC="${BUILD_CC:-cc}" sh "$root/scripts/test-exit-maps-ownership-native.sh"
CC="${BUILD_CC:-cc}" sh "$root/scripts/test-commit-args-ownership-native.sh"
CC="${BUILD_CC:-cc}" sh "$root/scripts/test-cli-local-cleanup-native.sh"
CC="${BUILD_CC:-cc}" sh "$root/scripts/test-cli-sccs-exit-native.sh"
CC="${BUILD_CC:-cc}" sh "$root/scripts/test-cli-exit-ownership-native.sh"
CC="${BUILD_CC:-cc}" sh "$root/scripts/test-cli-read-ownership-native.sh"
CC="${BUILD_CC:-cc}" sh "$root/scripts/test-cli-preflight-ownership-native.sh"
CC="${BUILD_CC:-cc}" sh "$root/scripts/test-cli-compat-ownership-native.sh"
CC="${BUILD_CC:-cc}" TCLSH="$tcl" sh "$root/scripts/test-digestfmt.sh"
printf 'a\r\nb\r\rc\r\032ignored' | "$tcl" "$root/scripts/native-tool.tcl" undos > "$tmp/actual"
printf 'a\nb\nc\n' > "$tmp/expected"
cmp "$tmp/actual" "$tmp/expected"
printf '\000\377\001' | "$tcl" "$root/scripts/native-tool.tcl" base64 > "$tmp/actual"
printf 'AP8B\n' > "$tmp/expected"
cmp "$tmp/actual" "$tmp/expected"
# Windows integration staging needs no VCS, shell utilities or network.
dllsrc="$tmp/dll source"
mkdir -p "$dllsrc/scc/lib" "$dllsrc/shellx/bin" "$dllsrc/shellx/lib/Icons"
for f in scc/lib/bkscc.dll shellx/bin/shellx shellx/bin/bkshellx_cmd.sh shellx/lib/BkShellX.dll shellx/lib/BkShellX64.dll 'shellx/lib/Icons/test icon.ico'; do
    printf 'fixture\000\377\n' > "$dllsrc/$f"
done
stage_tcl=$(command -v "$tcl")
case "$stage_tcl" in
    /*) ;;
    *) stage_tcl="$(pwd)/$stage_tcl";;
esac
stage_helper="$root/src/win32/stage-dll.tcl"
PATH= "$stage_tcl" "$stage_helper" "$dllsrc"
PATH= "$stage_tcl" "$stage_helper" "$dllsrc" "$tmp/dll dest"
for f in bkscc.dll shellx bkshellx_cmd.sh BkShellX.dll BkShellX64.dll 'Icons/test icon.ico'; do
    cmp "$dllsrc/scc/lib/bkscc.dll" "$tmp/dll dest/$f"
done
rm "$dllsrc/scc/lib/bkscc.dll"
if PATH= "$stage_tcl" "$stage_helper" "$dllsrc" "$tmp/dll rejected" > "$tmp/dll.log" 2>&1; then exit 1; fi
test ! -e "$tmp/dll rejected"
touch "$dllsrc/scc/lib/bkscc.dll"
if PATH= "$stage_tcl" "$stage_helper" "$dllsrc" "$tmp/dll rejected" > "$tmp/dll.log" 2>&1; then exit 1; fi
test ! -e "$tmp/dll rejected"
printf 'fixture' > "$dllsrc/scc/lib/bkscc.dll"
rm "$dllsrc/shellx/lib/Icons/test icon.ico"
if PATH= "$stage_tcl" "$stage_helper" "$dllsrc" "$tmp/dll rejected" > "$tmp/dll.log" 2>&1; then exit 1; fi
test ! -e "$tmp/dll rejected"
# Actual no-installed-bk bootstrap on POSIX host builds.
case $(uname -s) in Linux|FreeBSD|NetBSD|OpenBSD|Darwin) BUILD_TCLSH="$tcl" sh "$root/scripts/test-source-bootstrap.sh";; esac
# Exercise mandatory dependency notices using the real build script.
sh "$root/scripts/test-dependency-licenses.sh"
sh "$root/scripts/test-master-memory-fixes.sh" 0
CC="${BUILD_CC:-cc}" sh "$root/scripts/test-uniqdb-lock-diagnostic-native.sh"
CC="${BUILD_CC:-cc}" sh "$root/scripts/test-setup-host-preflight-native.sh"
CC="${BUILD_CC:-cc}" sh "$root/scripts/test-setup-receipt-native.sh"
CC="${BUILD_CC:-cc}" sh "$root/scripts/test-setup-directory-native.sh"
"$tcl" "$root/scripts/test-setuptool-native.tcl" "$tmp/setuptool-fixture"
"$tcl" "$root/scripts/test-bk-appearance-native.tcl" "$tmp/appearance-stage"
"$tcl" "$root/scripts/test-bk-appearance-chrome-native.tcl"
"$tcl" "$root/scripts/test-bk-system-icons-native.tcl" "$tmp/system-icons"
sh "$root/scripts/test-nativecursor-build.sh"
"$tcl" "$root/scripts/test-bk-nativecursor-native.tcl"
echo "Offline build infrastructure tests passed."
