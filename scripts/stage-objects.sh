#!/bin/sh
# Compose a complete native install image from the separate object tree.
set -eu
[ "$#" -eq 4 ] || exit 2
source=$1 obj=$2 img=$3 gui=$4
[ "$img" = "$obj/image" ] || exit 2
[ -x "$obj/src/bk" ] || exit 1
rm -rf "$img"
mkdir -p "$img/contrib" "$img/man/man1" "$obj/man-input/man1"
for name in bk bk.script import git2bk uuwrap unuuwrap gzip_uuwrap ungzip_uuwrap b64wrap unb64wrap gzip_b64wrap ungzip_b64wrap bkmsg.txt bkhelp.txt version; do
    cp "$obj/src/$name" "$img/"
done
cp -R -P "$source/src/www" "$source/src/lscripts" "$img/"
for f in "$source"/src/dspec-*; do cp "$f" "$img/"; done
cp "$obj/doc/bk_refcard.ps" "$obj/doc/bk_refcard.pdf" "$source/RELEASE-NOTES.md" "$img/"
cp "$source/src/gui/ide/emacs/vc-bk.el" "$source/src/contrib/git2bk.tcl" "$img/contrib/"
if [ "$gui" = yes ]; then
    mkdir "$img/gui"
    cp -R -P "$obj/src/gui/lib" "$obj/src/gui/images" "$img/gui/"
    sh "$source/scripts/stage-nativecursor.sh" "$img"
fi
# Expand manual inclusions in a scratch directory with the generated version
# macro. Never create man.tmac, bk-macros or bkver-macro inside source/man.
cp "$source/man/bk-macros" "$obj/man-input/bk-macros"
cp "$source/man/man.tmac" "$obj/man-input/man1/man.tmac"
cp "$obj/src/help/bkver-macro" "$obj/man-input/bkver-macro"
command -v soelim >/dev/null 2>&1 || { echo "soelim required for manual generation" >&2; exit 1; }
(
    cd "$obj/man-input/man1"
    for page in "$source"/man/man1/*.1; do
        name=$(basename "$page")
        soelim "$page" > "$img/man/man1/$name"
    done
    cd "$img/man/man1"
    for page in bk-*.1; do
        name=${page#bk-}
        [ -e "$name" ] || ln "$page" "$name"
    done
)
chmod -R u+rwX,a+rX "$img"
