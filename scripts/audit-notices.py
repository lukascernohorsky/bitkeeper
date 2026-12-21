#!/usr/bin/env python3
# SPDX-License-Identifier: Apache-2.0
"""Compare required notice bytes with pinned sources. Never unpack archives."""
import argparse
import hashlib
import json
from pathlib import Path, PurePosixPath
import re
import tarfile


def require(ok, message):
    if not ok:
        raise ValueError(message)


def checksum(path):
    require(path.is_file() and not path.is_symlink() and path.stat().st_size,
            f'Missing, empty or linked file: {path.name}')
    h = hashlib.sha256()
    with path.open('rb') as src:
        for chunk in iter(lambda: src.read(1048576), b''):
            h.update(chunk)
    return h.hexdigest()


def inspect_archive(archive, expected, required):
    require(checksum(archive) == expected, 'Archive checksum mismatch: ' + archive.name)
    found, extra = {}, set()
    with tarfile.open(archive, 'r:*') as tar:
        for member in tar:
            path = PurePosixPath(member.name)
            require(not path.is_absolute() and '..' not in path.parts, 'Unsafe archive path')
            if len(path.parts) < 2:
                continue
            relative = '/'.join(path.parts[1:])
            if relative in required:
                require(relative not in found and member.isfile() and 0 < member.size <= 8388608,
                        'Missing, duplicate or invalid notice: ' + relative)
                with tar.extractfile(member) as stream:
                    found[relative] = hashlib.sha256(stream.read()).hexdigest()
            elif member.isfile() and re.match(r'^(licen[cs]e|copying|notice|copyright)([._-]|$)', path.name, re.I):
                extra.add(relative)
    require(set(found) == required, 'Missing notices: ' + str(sorted(required - set(found))))
    return found, sorted(extra)


def audit(root, cache, stage=None, windows=False):
    policy = {}
    for line in (root/'vendor/notice-policy.tsv').read_text().splitlines():
        name, version, path = line.split('\t')
        paths = policy.setdefault((name, version), set())
        require(path not in paths, 'Duplicate notice policy')
        paths.add(path)
    report = {'format': 1, 'components': [], 'project': {},
              'target': ('windows-gui' if windows else 'unix') if stage else 'sources'}
    def check(relative, sha):
        if stage:
            path = stage
            for part in PurePosixPath(relative).parts:
                path = path/part
                require(not path.is_symlink(), 'Linked notice path: ' + relative)
            require(checksum(path) == sha, 'Installed notice mismatch: ' + relative)
    project = [('LICENSE', 'LICENSE', 'BitKeeper.txt'),
               ('NOTICE', 'NOTICE', 'BitKeeper-NOTICE.txt')]
    for name in ('diffutils','patch'):
        project.append((f'src/gnu/{name}/COPYING', f'licenses/{name}/COPYING', f'GNU-{name}-COPYING'))
    for source, unix, win in project:
        sha = checksum(root/source)
        report['project'][source] = sha
        check('licenses/'+win if windows else 'usr/share/doc/bitkeeper/'+unix, sha)
    lock = root/'vendor/sources.lock'
    if windows:
        check('licenses/sources.lock', checksum(lock))
    for line in lock.read_text().splitlines():
        if not line or line.startswith('#'):
            continue
        name, version, archive, expected, _ = line.split('|')
        require(Path(archive).name == archive and (name,version) in policy, 'Review notice policy: ' + name)
        required = policy.pop((name,version))
        found, extra = inspect_archive(cache/archive, expected, required)
        gui = name in ('tcl','tk')
        if windows:
            prefix = 'licenses/gui/' if gui else 'licenses/static/'
        else:
            prefix = 'usr/lib/bitkeeper/' + ('runtime/' if gui else '') + 'licenses/'
        for path, sha in found.items():
            check(prefix + name + '/' + path.replace('/', '_'), sha)
        report['components'].append(dict(name=name, version=version, archive_sha256=expected,
                                         required=found, review_candidates=extra))
    require(not policy and report['components'], 'Unused policy or empty dependency lock')
    return report


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--archives', type=Path, default=Path('vendor/archives'))
    target = parser.add_mutually_exclusive_group()
    target.add_argument('--unix-stage', type=Path)
    target.add_argument('--windows-gui', type=Path)
    args = parser.parse_args()
    result = audit(Path('.'), args.archives, args.unix_stage or args.windows_gui,
                   args.windows_gui is not None)
    print(json.dumps(result, indent=2, sort_keys=True))
