#!/bin/sh
# Stage the historical co-located runtime without the legacy bk _install.
set -eu
[ "$#" -eq 6 ] || exit 2
img=$1 dest=$2 bindir=$3 bkdir=$4 mandir=$5 docdir=$6
case "$dest" in ''|/*) ;; *) echo "DESTDIR must be absolute" >&2; exit 1;; esac
[ -x "$img/bk" ] || { echo "Missing staged bk executable" >&2; exit 1; }
target="$dest$bindir/bk"
if [ -e "$target" ] && [ ! -L "$target" ]; then
    echo "Refusing to overwrite existing non-symlink $target" >&2; exit 1
fi
if [ ! -d "$img/runtime" ] && [ -e "$dest$bkdir/runtime" ]; then
    echo "Existing private Tcl/Tk runtime: use a clean staging directory or remove the old runtime explicitly." >&2; exit 1
fi
# Relative link within the final filesystem; DESTDIR never becomes a runtime path.
rel=$(awk -v from="$bindir" -v to="$bkdir/bk" 'BEGIN {
    n=split(from,a,"/"); m=split(to,b,"/"); i=1
    while (i<=n && i<=m && a[i]==b[i]) i++
    for(j=i;j<=n;j++) printf "../"
    for(j=i;j<=m;j++) printf "%s%s",b[j],(j<m?"/":"")
}')
mkdir -p "$dest$bkdir" "$dest$bindir" "$dest$mandir/man1" "$dest$docdir"
cp -R -P "$img/." "$dest$bkdir/"
for page in "$img"/man/man1/bk*.1; do
    [ ! -f "$page" ] || install -m 0644 "$page" "$dest$mandir/man1/"
done
for file in RELEASE-NOTES.md bk_refcard.pdf bk_refcard.ps; do
    [ ! -f "$img/$file" ] || install -m 0644 "$img/$file" "$dest$docdir/"
done
ln -sfn "$rel" "$target"
echo "Installed BitKeeper runtime in $dest$bkdir"
