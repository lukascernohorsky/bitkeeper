#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Real dpkg-source, committed inert fixture, no network or binary build.
set -eu
export LC_ALL=C TZ=UTC BK_NONET=YES
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
probe="$root/scripts/check-debian-source-metadata.pl"
work=$(mktemp -d)
trap 'rm -rf "$work"' 0
trap 'exit 1' HUP INT TERM
repo="$work/repo"
mkdir -p "$repo/scripts" "$repo/packaging" "$repo/src" "$work/tool"
for script in dist.sh verify-source-archive.sh snapshot-version.sh package-deb-source.sh package-publish-dir.sh check-debian-source-metadata.pl; do
    cp -p "$root/scripts/$script" "$repo/scripts/"
done
cp -p "$root/Makefile" "$root/NOTICE" "$root/LICENSE" "$repo/"
cp -p "$root/packaging/VERSION" "$repo/packaging/"
cp -R "$root/packaging/debian" "$repo/packaging/"
printf '#!/bin/sh\nexit 0\n' > "$repo/configure"
printf 'ordinary isolated fixture\n' > "$repo/src/data.txt"
ln -s data.txt "$repo/src/data-link"
chmod +x "$repo/configure"
git -C "$repo" init -q
git -C "$repo" add .
GIT_AUTHOR_DATE='2026-01-02T03:04:05Z' GIT_COMMITTER_DATE='2026-01-02T03:04:05Z' \
    git -C "$repo" -c user.name=Fixture -c user.email=fixture@example.invalid commit -qm fixture
commit=$(git -C "$repo" rev-parse HEAD)
rev=$(git -C "$repo" rev-parse --short=12 HEAD)
base_version=$(cat "$repo/packaging/VERSION")
upstream="$base_version+git20260102030405.$rev"
version="$upstream-1"
out="$repo/build/debian-source/$commit"
dsc="bitkeeper_$version.dsc"
orig="bitkeeper_$upstream.orig.tar.gz"
debtar="bitkeeper_$version.debian.tar.xz"
count=0
pass() {
    "$@" || { echo "Unexpected source fixture failure: $*" >&2; exit 1; }
    count=$((count+1))
}
reject() {
    if "$@" > "$work/rejected.out" 2> "$work/rejected.err"; then
        echo "Unexpected source fixture success: $*" >&2; exit 1
    fi
    count=$((count+1))
}
build() { make -C "$repo" package-deb-source; }
verify() { perl "$probe" "$1" "$version"; }
pass build
pass verify "$out"
pass test "$(find "$out" -mindepth 1 -maxdepth 1 -type f | wc -l | tr -d ' ')" -eq 3
reject build
mv "$out" "$work/first"
pass build
for file in "$dsc" "$orig" "$debtar"; do
    pass cmp "$work/first/$file" "$out/$file"
done
pass verify "$out"
mv "$out" "$work/second"
fresh() {
    rm -rf "$work/check"
    cp -R "$work/first" "$work/check"
}
check="$work/check"
for field in Format Source Binary Architecture Version; do
    fresh
    sed -i "s/^$field: .*/$field: wrong-value/" "$check/$dsc"
    reject verify "$check"
done
fresh
printf '\nSource: bitkeeper\n' >> "$check/$dsc"
reject verify "$check"
fresh
sed -i '/^Source:/p' "$check/$dsc"
reject verify "$check"
fresh
{ printf '%s\n' '-----BEGIN PGP SIGNED MESSAGE-----' ''; cat "$work/first/$dsc"; } > "$check/$dsc"
reject verify "$check"
fresh
sed -i '/^Checksums-Sha256:/,/^Files:/{ /^Files:/!d; }' "$check/$dsc"
reject verify "$check"
for mode in omit duplicate digest size unexpected; do
    fresh
    awk -v mode="$mode" '
        /^Checksums-Sha256:/{insha=1;print;next}
        insha && /^ /&&!done {
            done=1
            if(mode=="omit")next
            if(mode=="duplicate")print
            if(mode=="digest"){$1=sprintf("%064d",0);$0=" "$0}
            if(mode=="size"){$2=$2+1;$0=" "$0}
            if(mode=="unexpected"){$3="unrelated.tar.gz";$0=" "$0}
        }
        {print}
        END{if(!done)exit 1}
    ' "$work/first/$dsc" > "$check/$dsc"
    reject verify "$check"
done
for file in "$orig" "$debtar"; do
    fresh
    # Change bytes without changing byte count, then test the digest.
    printf x | dd of="$check/$file" bs=1 count=1 conv=notrunc status=none
    reject verify "$check"
    fresh
    printf extra >> "$check/$file"
    reject verify "$check"
    fresh
    rm "$check/$file"
    reject verify "$check"
    fresh
    rm "$check/$file"; ln -s "$work/first/$file" "$check/$file"
    reject verify "$check"
done
fresh; : > "$check/$dsc"; reject verify "$check"
fresh; : > "$check/0"; reject verify "$check"
fresh; : > "$check/.extra"; reject verify "$check"
fresh; mkdir "$check/extra"; reject verify "$check"
fresh; ln -s "$check" "$work/check-link"; reject verify "$work/check-link"
rm "$work/check-link"
fresh
pass verify "$check"
reject perl "$probe" "$check" invalid-version
# Exercise the real builder's prepublication gate, with dpkg-source
# itself delegated to the installed tool. Only the isolated reconstructed
# fixture or its generated record is deliberately altered.
real_dpkg_source=$(command -v dpkg-source)
export real_dpkg_source
cat > "$work/tool/dpkg-source" <<'MOCK'
#!/bin/sh
"$real_dpkg_source" "$@" || exit $?
case "$package_case:${1-}" in
    metadata:-Zxz)
        set -- ./*.dsc
        test "$#" -eq 1 || exit 1
        sed -i 's/^Source: .*/Source: unrelated/' "$1";;
    content:-x) printf 'different fixture\n' > "$3/src/data.txt";;
    executable:-x) chmod -x "$3/configure";;
    symlink:-x) ln -snf configure "$3/src/data-link";;
    quilt:-x) printf 'unexpected quilt state\n' > "$3/.pc/applied-patches";;
    *) exit 0;;
esac
printf '%s\n' "$package_case" >> "$package_witness"
MOCK
chmod +x "$work/tool/dpkg-source"
altered_build() (
    package_case=$1
    package_witness="$work/witness-$package_case"
    PATH="$work/tool:$PATH"
    export package_case package_witness PATH
    build
)
for shape in metadata content executable symlink quilt; do
    reject altered_build "$shape"
    pass grep -Fxq "$shape" "$work/witness-$shape"
    pass test ! -e "$out"
done
# Same source can be prepared immediately after all rejected attempts.
pass build
pass verify "$out"
for file in "$dsc" "$orig" "$debtar"; do pass cmp "$work/first/$file" "$out/$file"; done
printf 'PASS: %s Debian source package controls using actual dpkg-source and make package-deb-source\n' "$count"
