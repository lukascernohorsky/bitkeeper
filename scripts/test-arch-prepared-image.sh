#!/bin/bash
# Test the actual Arch recipe's copy-only image validation with inert inputs.
set -euo pipefail
umask 022
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
source "$root/packaging/arch/PKGBUILD.in"
srcdir="$work"
cd "$work"
mkdir -p src/gui/images src/gui/lib src/tmp/bitkeeper/gui
for artifact in bk bk.script import git2bk; do
    printf '#!/bin/sh\nexit 0\n' > "src/$artifact"
    chmod 0755 "src/$artifact"
    cp -p "src/$artifact" "src/tmp/bitkeeper/$artifact"
done
printf 'help\n' > src/bkhelp.txt
cp -p src/bkhelp.txt src/tmp/bitkeeper/
printf 'logo\n' > src/gui/images/bklogo.gif
printf 'citool\n' > src/gui/lib/citool
cp -Rp src/gui/images src/gui/lib src/tmp/bitkeeper/gui/
ln -s bk src/tmp/bitkeeper/helper-link
count=0
pass() { "$@" || exit 1; count=$((count+1)); }
reject() {
    if "$@" > "$work/rejected" 2>&1; then
        echo "Unexpected acceptance of modified prepared image" >&2; exit 1
    fi
    count=$((count+1))
}
reject _check_prepared_image
_image_digest > "$srcdir/bk-prepared-image.sha256"
pass _check_prepared_image
image=src/tmp/bitkeeper
# Content, mode, existence, extra files and changed symlink targets are all bound.
printf x >> "$image/bk"
reject _check_prepared_image
cp -p src/bk "$image/bk"
chmod 0644 "$image/bk.script"
reject _check_prepared_image
chmod 0755 "$image/bk.script"
rm "$image/git2bk"
reject _check_prepared_image
ln -s ../../git2bk "$image/git2bk"
reject _check_prepared_image
rm "$image/git2bk"; cp -p src/git2bk "$image/git2bk"
printf x >> "$image/gui/images/bklogo.gif"
reject _check_prepared_image
cp -p src/gui/images/bklogo.gif "$image/gui/images/bklogo.gif"
printf x > "$image/gui/lib/extra"
reject _check_prepared_image
rm "$image/gui/lib/extra"
touch "$image/extra"; reject _check_prepared_image; rm "$image/extra"
chmod 0700 "$image/gui/lib"; reject _check_prepared_image
chmod --reference=src/gui/lib "$image/gui/lib"
ln -sfn bk.script "$image/helper-link"; reject _check_prepared_image
ln -sfn bk "$image/helper-link"
ln -sfn "$work/src/bk" "$image/helper-link"; reject _image_digest
ln -sfn bk "$image/helper-link"
ln -s ../../bk "$image/escape-link"; reject _image_digest; rm "$image/escape-link"
mkfifo "$image/special"; reject _image_digest; rm "$image/special"
chmod 0777 "$image/gui/lib"; reject _image_digest
chmod --reference=src/gui/lib "$image/gui/lib"
printf x >> src/bkhelp.txt; reject _check_prepared_image
cp -p "$image/bkhelp.txt" src/bkhelp.txt
pass _check_prepared_image
mv "$srcdir/bk-prepared-image.sha256" "$work/saved"
ln -s saved "$srcdir/bk-prepared-image.sha256"; reject _check_prepared_image
rm "$srcdir/bk-prepared-image.sha256"
printf 'not a checksum\n' > "$srcdir/bk-prepared-image.sha256"; reject _check_prepared_image
mv "$work/saved" "$srcdir/bk-prepared-image.sha256"
pass _check_prepared_image
printf 'PASS: %s actual prepared-image content, mode, symlink, inventory and digest checks\n' "$count"

# Exercise both actual make frontends using the real copying installer and
# an inert generator. The generator is intentionally a separate fake target;
# no BitKeeper executable or GUI code is executed.
fixture="$work/frontend"
mkdir -p "$fixture/src/gnu/diffutils" "$fixture/src/gnu/patch" "$fixture/scripts" "$fixture/build"
cp "$root/Makefile" "$root/Makefile.out" "$fixture/"
cp "$root/scripts/install.sh" "$fixture/scripts/"
cp "$root/LICENSE" "$root/NOTICE" "$fixture/"
cp "$root/src/gnu/diffutils/COPYING" "$fixture/src/gnu/diffutils/"
cp "$root/src/gnu/patch/COPYING" "$fixture/src/gnu/patch/"
cp -Rp "$image" "$fixture/input-image"
cat > "$fixture/build/config.mk" <<'MK'
BINDIR := /usr/bin
BKDIR := /usr/lib/bitkeeper
DATADIR := /usr/share/bitkeeper
MANDIR := /usr/share/man
DOCDIR := /usr/share/doc/bitkeeper
GUI_ENABLED := yes
MK
cat > "$fixture/src/Makefile" <<'MK'
.PHONY: installdir
installdir:
	printf 'generated\n' >> ../generator.log
	mkdir -p tmp
	rm -rf tmp/bitkeeper
	cp -Rp ../input-image tmp/bitkeeper
MK
makecmd=${MAKE:-make}
(
    cd "$fixture"
    if "$makecmd" install-prepared DESTDIR="$work/missing-stage" > "$work/log" 2>&1; then exit 1; fi
    test ! -e "$work/missing-stage"
    test ! -e generator.log
    "$makecmd" prepare-install
    test "$(cat generator.log)" = generated
    "$makecmd" install-prepared DESTDIR="$work/copy-only"
    test "$(cat generator.log)" = generated
    cmp input-image/bk "$work/copy-only/usr/lib/bitkeeper/bk"
    cmp input-image/gui/images/bklogo.gif "$work/copy-only/usr/share/bitkeeper/gui/images/bklogo.gif"
    cmp input-image/gui/lib/citool "$work/copy-only/usr/share/bitkeeper/gui/lib/citool"
    test "$(readlink "$work/copy-only/usr/bin/bk")" = ../lib/bitkeeper/bk
    test "$(readlink "$work/copy-only/usr/lib/bitkeeper/helper-link")" = bk
    "$makecmd" install DESTDIR="$work/normal"
    test "$(wc -l < generator.log)" -eq 2
    diff -r --no-dereference "$work/copy-only" "$work/normal"
)
obj="$work/object"
mkdir -p "$obj/src" "$obj/build"
cp "$fixture/Makefile.out" "$obj/Makefile"
cp "$fixture/build/config.mk" "$obj/build/config.mk"
printf 'BK_OBJECT_SOURCE := %s\n' "$fixture" >> "$obj/build/config.mk"
: > "$obj/src/conf.mk"
(
    cd "$obj"
    if "$makecmd" install-prepared DESTDIR="$work/missing-object" > "$work/log" 2>&1; then exit 1; fi
    test ! -e "$work/missing-object"
    cp -Rp "$fixture/input-image" image
    "$makecmd" install-prepared DESTDIR="$work/object-copy"
    diff -r --no-dereference "$work/copy-only" "$work/object-copy"
)
echo 'PASS: actual in-tree prepare/copy and normal install, actual object frontend copy-only, missing stage rejected'

# Validate the actual recipe against the CLI image, including a regenerated
# digest: metadata alone must never admit a GUI or private runtime tree.
_profile=cli
cd "$work"
rm -rf "$image/gui"
_image_digest > "$srcdir/bk-prepared-image.sha256"
pass _check_prepared_image
mkdir "$image/gui"
_image_digest > "$srcdir/bk-prepared-image.sha256"
reject _check_prepared_image
rmdir "$image/gui"
ln -s bk "$image/gui"
_image_digest > "$srcdir/bk-prepared-image.sha256"
reject _check_prepared_image
rm "$image/gui"
mkdir "$image/runtime"
_image_digest > "$srcdir/bk-prepared-image.sha256"
reject _check_prepared_image
rmdir "$image/runtime"
_image_digest > "$srcdir/bk-prepared-image.sha256"
pass _check_prepared_image
# Exercise actual copy-only CLI install, without running any staged code.
cp -Rp "$image" "$fixture/cli-image"
(
    cd "$fixture"
    sed -i 's/^GUI_ENABLED := yes$/GUI_ENABLED := no/' build/config.mk
    cp -Rp cli-image src/tmp/bitkeeper-cli
    rm -rf src/tmp/bitkeeper
    mv src/tmp/bitkeeper-cli src/tmp/bitkeeper
    "$makecmd" install-prepared DESTDIR="$work/cli-copy"
    cmp cli-image/bk "$work/cli-copy/usr/lib/bitkeeper/bk"
    test "$(wc -l < generator.log)" -eq 2
    sh "$root/scripts/check-package-runtime-profile.sh" cli \
        "$work/cli-copy/usr/lib/bitkeeper" "$work/cli-copy/usr/share/bitkeeper"
)
echo 'PASS: actual CLI prepared-image profile and copy-only install'
