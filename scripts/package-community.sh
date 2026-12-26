#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
set -eu
export LC_ALL=C TZ=UTC
cd "$(dirname "$0")/.."
case "${1:-}" in alpine|gentoo) target=$1;; *) echo "usage: $0 alpine|gentoo" >&2; exit 2;; esac
. ./scripts/snapshot-version.sh
out=build/$target/$commit
mkdir -p "build/$target"
if [ -e "$out" ] || [ -L "$out" ]; then echo "Output exists: $out" >&2; exit 1; fi
work=$(mktemp -d "build/$target/.stage.XXXXXX")
trap 'rm -rf "$work"' 0
trap 'exit 1' HUP INT TERM
git show "$commit:scripts/dist.sh" > "$work/dist.sh"
cmp scripts/dist.sh "$work/dist.sh"
archive=$(sh scripts/dist.sh core)
test "$archive" = "build/dist/bitkeeper-$rev-core.tar.gz"
sh scripts/verify-source-archive.sh "$archive" "$commit" "$rev" "$epoch"
export commit rev epoch base_version stamp
python3 - "$target" "$work" "$archive" <<'PY'
import hashlib, os, pathlib, shutil, subprocess, sys
target, tmp, filename = sys.argv[1:]
work = pathlib.Path(tmp) / 'input'
work.mkdir()
src = pathlib.Path(filename)
env = os.environ
def committed(path):
    return subprocess.check_output(['git', 'show', env['commit'] + ':' + path], text=True)
def write(path, data):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(data, encoding='utf-8')
def checksum(path, alg):
    h = hashlib.new(alg)
    with path.open('rb') as stream:
        for chunk in iter(lambda: stream.read(1024*1024), b''):
            h.update(chunk)
    return h.hexdigest()
fields = dict(ARCHIVE=src.name, COMMIT=env['commit'], REV=env['rev'],
              EPOCH=env['epoch'], STAMP=env['stamp'], BASE=env['base_version'])
if target == 'alpine':
    template = committed('packaging/alpine/APKBUILD.in')
    recipe = work/'APKBUILD'
    names = [src.name]
    shutil.copyfile(src, work/src.name)
    cache = pathlib.Path(env.get('BK_VENDOR_ARCHIVES', 'vendor/archives'))
    for line in committed('vendor/sources.lock').splitlines():
        if line.startswith(('libtommath|','libtomcrypt|')):
            component, _, name, sha, _ = line.split('|')
            if pathlib.Path(name).name != name or name in names:
                sys.exit('Unsafe dependency filename')
            shutil.copyfile(cache/name, work/name)
            if checksum(work/name, 'sha256') != sha:
                sys.exit('Invalid dependency: ' + name)
            names.append(name)
            fields[component[6:].upper()] = name
    if len(names) != 3:
        sys.exit('Missing pinned components')
    fields['SUMS'] = '\n'.join(checksum(work/n, 'sha512') + '  ' + n for n in names)
else:
    template = committed('packaging/gentoo/bitkeeper.ebuild.in')
    repo = work/'overlay'
    pkg = repo/'dev-vcs/bitkeeper'
    recipe = pkg/('bitkeeper-' + fields['BASE'] + '_p' + fields['STAMP'] + '.ebuild')
    write(repo/'profiles/repo_name', 'bitkeeper-local\n')
    write(repo/'metadata/layout.conf', 'masters = gentoo\nthin-manifests = true\n')
    (work/'distfiles').mkdir()
    file = work/'distfiles'/src.name
    shutil.copyfile(src, file)
    write(pkg/'Manifest', 'DIST %s %d BLAKE2B %s SHA512 %s\n' %
          (src.name, file.stat().st_size, checksum(file,'blake2b'), checksum(file,'sha512')))
for key, value in fields.items():
    template = template.replace('@' + key + '@', value)
if '@' in template:
    sys.exit('Unresolved recipe placeholders')
write(recipe, template)
PY
case "$target" in
    alpine) sh scripts/verify-source-archive.sh "$work/input/bitkeeper-$rev-core.tar.gz" "$commit" "$rev" "$epoch"; sh -n "$work/input/APKBUILD";;
    gentoo) sh scripts/verify-source-archive.sh "$work/input/distfiles/bitkeeper-$rev-core.tar.gz" "$commit" "$rev" "$epoch"; bash -n "$work"/input/overlay/dev-vcs/bitkeeper/*.ebuild;;
esac
sh scripts/package-publish-dir.sh "$work/input" "$out"
printf '%s\n' "$out"
