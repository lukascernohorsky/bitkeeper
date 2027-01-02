#!/bin/sh
# Install executable and data trees using relocatable compatibility symlinks.
set -eu
[ "$#" -eq 7 ] || [ "$#" -eq 8 ] || exit 2
img=$1 dest=$2 bindir=$3 bkdir=$4 datadir=$5 mandir=$6 docdir=$7
compat=${8:-yes}
die() { echo "install: $*" >&2; exit 1; }
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
# Preserve the project license and attribution for non-package installs too.
for notice in LICENSE NOTICE src/gnu/diffutils/COPYING src/gnu/patch/COPYING; do
    [ -f "$root/$notice" ] && [ -s "$root/$notice" ] || die "missing or empty project notice: $notice"
done
case "$compat" in yes|no) ;; *) die "compatibility links must be yes or no";; esac
case "$dest" in ''|/*) ;; *) die "DESTDIR must be absolute";; esac
for path in "$bindir" "$bkdir" "$datadir" "$mandir" "$docdir"; do
    case "$path" in /*) ;; *) die "absolute installation path required: $path";; esac
    case "$path" in *[!A-Za-z0-9_./+-]*|*/../*|*/..|*/./*|*/.|*//*|*/|/) die "unsupported installation path: $path";; esac
done
[ "$bindir" != "$bkdir" ] || die "bindir and private runtime directory must differ"
case "$datadir/" in "$bkdir/"*|"$bindir/"*) die "data directory overlaps executable directories";; esac
case "$bkdir/" in "$datadir/"*) die "private runtime overlaps data directory";; esac
[ -x "$img/bk" ] || die "missing staged bk executable"
target="$dest$bindir/bk"
if [ -e "$target" ] && [ ! -L "$target" ]; then
    die "refusing to overwrite existing non-symlink $target"
fi
if [ ! -d "$img/runtime" ] && [ -e "$dest$bkdir/runtime" ]; then
    die "existing private Tcl/Tk runtime: use a clean staging directory or remove the old runtime explicitly"
fi
relative() {
    awk -v from="$1" -v to="$2" 'BEGIN {
        n=split(from,a,"/"); m=split(to,b,"/"); i=1
        while (i<=n && i<=m && a[i]==b[i]) i++
        for(j=i;j<=n;j++) printf "../"
        for(j=i;j<=m;j++) printf "%s%s",b[j],(j<m?"/":"")
    }'
}
is_data() {
    case "$1" in gui|www|html|bkhelp.txt|bkmsg.txt|dspec-*) return 0;; *) return 1;; esac
}
# Preflight the compatibility links: never silently remove a previous
# installation or a different package's link.
check_link() {
    if [ -L "$1" ]; then
        [ "$(readlink "$1")" = "$2" ] || die "existing link $1 points elsewhere; migrate explicitly"
    elif [ -e "$1" ]; then
        die "existing file or directory $1; use a clean staging tree or migrate explicitly"
    fi
}
rel=$(relative "$bindir" "$bkdir/bk")
check_link "$target" "$rel"
for entry in "$img"/*; do
    name=$(basename -- "$entry")
    if is_data "$name"; then
        check_link "$dest$bkdir/$name" "$(relative "$bkdir" "$datadir/$name")"
    fi
done
# The optional native cursor module is architecture-specific, not shareable
# GUI data. Installation exposes it through a relocatable, checked link
# next to the generated scripts; never load a module from another prefix.
native_source="$img/nativeui/nativecursor.so"
native_data_dir="$dest$datadir/gui/lib/nativeui"
native_link="$native_data_dir/nativecursor.so"
native_private_dir="$dest$bkdir/nativeui"
native_relative=$(relative "$datadir/gui/lib/nativeui" "$bkdir/nativeui/nativecursor.so")
if [ -e "$native_source" ] || [ -L "$native_source" ]; then
    [ -f "$native_source" ] && [ ! -L "$native_source" ] && [ ! -L "$img/nativeui" ] && [ -d "$img/gui/lib" ] || die 'invalid optional native cursor image'
fi
if [ -L "$native_data_dir" ] || [ -L "$native_private_dir" ] || [ -L "$native_private_dir/nativecursor.so" ]; then
    die 'refusing unexpected native cursor installation symlink'
fi
for dir in "$native_data_dir" "$native_private_dir"; do
    if [ -e "$dir" ] && [ ! -d "$dir" ]; then die "invalid native cursor directory: $dir"; fi
done
if [ -e "$native_link" ] || [ -L "$native_link" ]; then check_link "$native_link" "$native_relative"; fi
mkdir -p "$dest$bkdir" "$dest$bindir" "$dest$datadir" "$dest$mandir/man1" "$dest$docdir"
for entry in "$img"/*; do
    name=$(basename -- "$entry")
    if is_data "$name"; then
        cp -R -P "$entry" "$dest$datadir/"
        if [ "$compat" = yes ]; then
            ln -sfn "$(relative "$bkdir" "$datadir/$name")" "$dest$bkdir/$name"
        elif [ -L "$dest$bkdir/$name" ]; then
            rm "$dest$bkdir/$name"
        fi
    else
        cp -R -P "$entry" "$dest$bkdir/"
    fi
done
if [ -f "$native_source" ]; then
    mkdir -p "$native_data_dir"
    ln -sfn "$native_relative" "$native_link"
elif [ -L "$native_link" ]; then
    # Unlink only our exact compatibility link. An old private module is
    # no longer reachable; do not delete arbitrary manually installed files.
    rm "$native_link"
fi
# A single relative descriptor allows data lookup after relocating DESTDIR.
descriptor="$dest$bkdir/.bk-data-path"
if [ -e "$descriptor" ] && [ ! -f "$descriptor" ]; then
    die "invalid existing data descriptor: $descriptor"
fi
[ ! -L "$descriptor" ] || die "refusing to overwrite descriptor symlink"
tmp=$(mktemp "$dest$bkdir/.data-path.XXXXXX")
trap 'rm -f "$tmp"' 0
trap 'exit 1' HUP INT TERM
printf '%s\n' "$(relative "$bkdir" "$datadir")" > "$tmp"
chmod 0644 "$tmp"
mv -f "$tmp" "$descriptor"
# Preserve the full private manual tree for bk help, but only publish
# BitKeeper-namespaced pages to avoid clashes with system commands.
for page in "$img"/man/man1/bk*.1; do
    [ ! -f "$page" ] || install -m 0644 "$page" "$dest$mandir/man1/"
done
for notice in LICENSE NOTICE; do
    install -m 0644 "$root/$notice" "$dest$docdir/"
done
mkdir -p "$dest$docdir/licenses/diffutils" "$dest$docdir/licenses/patch"
for component in diffutils patch; do
    install -m 0644 "$root/src/gnu/$component/COPYING" "$dest$docdir/licenses/$component/COPYING"
done
for file in RELEASE-NOTES.md bk_refcard.pdf bk_refcard.ps; do
    [ ! -f "$img/$file" ] || install -m 0644 "$img/$file" "$dest$docdir/"
done
ln -sfn "$rel" "$target"
echo "Installed BitKeeper runtime in $dest$bkdir and data in $dest$datadir"
