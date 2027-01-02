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
[ -f "$img/bk" ] && [ -x "$img/bk" ] && [ ! -L "$img/bk" ] || die "missing or invalid staged bk executable"
target="$dest$bindir/bk"
if [ -e "$target" ] && [ ! -L "$target" ]; then
    die "refusing to overwrite existing non-symlink $target"
fi
# Installation profiles are not interchangeable by copying over existing
# files. Validate the incoming and installed GUI/runtime layouts before
# creating any directory or copying any bytes. Never delete stale assets:
# a package manager or an explicit migration owns the prior installation.
present() { [ -e "$1" ] || [ -L "$1" ]; }
real_directory_or_absent() {
    if present "$1"; then
        [ -d "$1" ] && [ ! -L "$1" ] || die "invalid $2 directory: $1"
    fi
}
no_private_tk() {
    for entry in "$1/bin/bk-wish" "$1/bin"/wish* "$1/lib"/tk* "$1/licenses/tk"; do
        if present "$entry"; then
            die "$2 contains private Tk asset $entry; use a clean staging directory or migrate explicitly"
        fi
    done
}
real_directory_or_absent "$img/gui" "staged GUI"
real_directory_or_absent "$img/runtime" "staged runtime"
real_directory_or_absent "$dest$bkdir/runtime" "existing runtime"
if [ ! -d "$img/runtime" ] && present "$dest$bkdir/runtime"; then
    die "existing private Tcl/Tk runtime: use a clean staging directory or remove the old runtime explicitly"
fi
if [ -d "$img/runtime" ]; then
    for part in bin lib licenses; do
        real_directory_or_absent "$img/runtime/$part" "staged runtime"
        real_directory_or_absent "$dest$bkdir/runtime/$part" "existing runtime"
    done
fi
if [ -d "$img/gui" ]; then
    real_directory_or_absent "$dest$datadir/gui" "existing GUI data"
    if [ -L "$dest$bkdir/gui" ] && [ ! -d "$dest$datadir/gui" ]; then
        die "existing GUI compatibility link has no GUI data directory; migrate explicitly"
    fi
else
    no_private_tk "$img/runtime" "CLI-only staging image"
    for entry in "$dest$datadir/gui" "$dest$bkdir/gui"; do
        if present "$entry"; then
            die "CLI-only install would retain existing GUI asset $entry; use a clean staging directory or migrate explicitly"
        fi
    done
    no_private_tk "$dest$bkdir/runtime" "existing private runtime"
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
# Check known destination paths before mkdir/copy. A directory ancestor
# may be an intentional system symlink to a directory, but a broken
# link or non-directory in its place cannot be a valid installation root.
check_directory_chain() {
    current=$1
    while [ ! -d "$current" ]; do
        if present "$current"; then
            die "invalid installation directory: $current"
        fi
        parent=$(dirname -- "$current")
        [ "$parent" != "$current" ] || die "invalid installation directory: $current"
        current=$parent
    done
}
regular_file_or_absent() {
    if present "$1"; then
        [ -f "$1" ] && [ ! -L "$1" ] || die "invalid $2 file: $1"
    fi
}
check_payload() {
    if [ -L "$1" ]; then
        check_link "$2" "$(readlink "$1")"
    elif [ -d "$1" ]; then
        real_directory_or_absent "$2" "existing payload"
    elif [ -f "$1" ]; then
        regular_file_or_absent "$2" "existing payload"
    else
        die "invalid staged payload entry: $1"
    fi
}
rel=$(relative "$bindir" "$bkdir/bk")
check_link "$target" "$rel"
for directory in "$dest$bkdir" "$dest$bindir" "$dest$datadir" \
    "$dest$mandir/man1" "$dest$docdir/licenses/diffutils" "$dest$docdir/licenses/patch"; do
    check_directory_chain "$directory"
done
# This descriptor is the installer's own canonical relative path plus
# exactly one newline. A different or malformed existing file is not
# an upgrade request: redirecting data needs an explicit migration.
descriptor="$dest$bkdir/.bk-data-path"
data_path=$(relative "$bkdir" "$datadir")
if present "$descriptor"; then
    regular_file_or_absent "$descriptor" "existing data descriptor"
    if ! printf '%s\n' "$data_path" | cmp -s "$descriptor" -; then
        die "existing data descriptor differs from the requested layout: $descriptor; migrate explicitly"
    fi
fi
for entry in "$img"/*; do
    name=$(basename -- "$entry")
    if is_data "$name"; then
        check_link "$dest$bkdir/$name" "$(relative "$bkdir" "$datadir/$name")"
        check_payload "$entry" "$dest$datadir/$name"
    else
        check_payload "$entry" "$dest$bkdir/$name"
    fi
done
# Preflight the explicit files installed after the payload copy as well.
for page in "$img"/man/man1/bk*.1; do
    if [ -f "$page" ]; then
        regular_file_or_absent "$dest$mandir/man1/$(basename -- "$page")" "existing manual page"
    fi
done
for notice in LICENSE NOTICE; do
    regular_file_or_absent "$dest$docdir/$notice" "existing notice"
done
for component in diffutils patch; do
    regular_file_or_absent "$dest$docdir/licenses/$component/COPYING" "existing component notice"
done
for file in RELEASE-NOTES.md bk_refcard.pdf bk_refcard.ps; do
    if [ -f "$img/$file" ]; then
        regular_file_or_absent "$dest$docdir/$file" "existing reference documentation"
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
tmp=$(mktemp "$dest$bkdir/.data-path.XXXXXX")
trap 'rm -f "$tmp"' 0
trap 'exit 1' HUP INT TERM
printf '%s\n' "$data_path" > "$tmp"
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
