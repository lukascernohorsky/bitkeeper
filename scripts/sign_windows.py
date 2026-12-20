#!/usr/bin/env python3
# SPDX-License-Identifier: Apache-2.0
"""Sign reviewed BitKeeper Windows preview packages without executing them."""
import argparse
import hashlib
import io
import os
from pathlib import Path
import re
import struct
import subprocess
import sys
import tempfile
from urllib.parse import urlsplit, unquote
import zipfile

LIMIT = 1 << 30
ARCH = {'x86_64': 0x8664, 'i686': 0x14c, 'aarch64': 0xaa64}


def digest(data):
    return hashlib.sha256(data).hexdigest()


def require(ok, message):
    if not ok:
        raise ValueError(message)


def check_name(name):
    require(not re.search(r'[\x00-\x1f:*?"<>|\\]', name) and
            all(p and not p.endswith((' ', '.')) for p in name.split('/')),
            'Invalid package member')


def update_ledger(files, arch, replacements):
    rows = files['payload.tsv'].decode('utf-8').splitlines()
    require(rows[0] == 'BK-WINDOWS-PAYLOAD\t1\t' + arch, 'Wrong architecture')
    result = rows[:1]
    seen = {'payload.tsv'}
    for row in rows[1:]:
        kind, *fields = row.split('\t')
        name = fields[-1]
        check_name(name)
        require(name not in seen, 'Duplicate inventory entry')
        seen.add(name)
        if kind == 'D' and len(fields) == 1:
            require(files.get(name) is None, 'Expected directory')
            result.append(row)
        else:
            require(kind == 'F' and len(fields) == 2 and
                    fields[0] == digest(files[name]), 'Payload hash mismatch')
            if name in replacements:
                files[name] = replacements[name]
            result.append('F\t' + digest(files[name]) + '\t' + name)
    require(set(files) <= seen, 'Untracked member')
    files['payload.tsv'] = ('\r\n'.join(result) + '\r\n').encode()


def unpack_setup(data, arch):
    require(data[:2] == b'MZ' and data[-4:] == b'BKS1', 'Expected unsigned BKS1 setup')
    pe = struct.unpack_from('<I', data, 60)[0]
    require(data[pe:pe+6] == b'PE\0\0' + struct.pack('<H', ARCH[arch]), 'Wrong PE target')
    start = struct.unpack_from('<I', data, len(data)-8)[0]
    body = data[start:-40]
    require(start >= pe+24 and body and hashlib.sha256(body).digest() == data[-40:-8],
            'Invalid setup overlay')
    files = {}
    pos = 0
    while pos < len(body):
        size, length = struct.unpack_from('<II', body, pos)
        pos += 8
        name = body[pos:pos+size].decode().replace('\\', '/')
        pos += size
        check_name(name)
        require(name not in files, 'Duplicate overlay member')
        if length == 0xffffffff:
            files[name] = None
        else:
            files[name] = body[pos:pos+length]
            pos += length
        require(pos <= len(body), 'Truncated overlay')
    return data[:start], files


def pack_setup(stub, files):
    body = bytearray()
    for name, data in files.items():
        path = name.replace('/', '\\').encode()
        body.extend(struct.pack('<II', len(path), 0xffffffff if data is None else len(data)))
        body.extend(path)
        if data is not None:
            body.extend(data)
    return stub + body + hashlib.sha256(body).digest() + struct.pack('<I', len(stub)) + b'BKS1'


def repack(exe, archive, arch, sign):
    stub, full = unpack_setup(exe, arch)
    portable = {}
    with zipfile.ZipFile(io.BytesIO(archive)) as src:
        require(sum(i.file_size for i in src.infolist()) < LIMIT, 'Oversized ZIP')
        for item in src.infolist():
            name = item.filename.removesuffix('/')
            check_name(name)
            require(name not in portable and (item.external_attr >> 28) != 10, 'Invalid ZIP entry')
            portable[name] = None if item.is_dir() else src.read(item)
    for files in (full, portable):
        update_ledger(files, arch, {})
        require({'bk.exe', 'portable.exe', 'runtime/bin/tclsh.exe', 'runtime/bin/wish.exe'} <= files.keys(),
                'Incomplete package')
    require('setup.exe' in full and not {'setup.exe','install.tcl','installer'} & portable.keys(),
            'Unexpected package layout')
    images = {n for n in full if n.lower().endswith(('.exe', '.dll'))}
    for name, data in portable.items():
        if name.lower().endswith(('.exe', '.dll')):
            require(name in images and data == full[name], 'Mismatched portable image')
    require(any(n.lower().endswith('.dll') for n in images), 'Missing runtime DLLs')
    signed = {n: sign(full[n]) for n in sorted(images)}
    for files in (full, portable):
        update_ledger(files, arch, signed)
    output = io.BytesIO()
    with zipfile.ZipFile(output, 'w', compression=zipfile.ZIP_DEFLATED) as dest:
        for name, data in portable.items():
            dest.writestr(name + '/' if data is None else name, data or b'')
    installer = sign(pack_setup(stub, full))
    require(len(installer) < LIMIT, 'Signed setup too large')
    return installer, output.getvalue()


def signer(args, work):
    url = urlsplit(args.timestamp)
    require(url.scheme == 'https' and url.hostname and url.username is None and
            not url.query and not url.fragment, 'Expected public HTTPS timestamp URL')
    require(args.key.startswith('pkcs11:') and '?' not in args.key and
            'pin-' not in unquote(args.key).lower(), 'Use a token URI without PIN options')
    require(re.fullmatch('[a-fA-F0-9]{64}', args.leaf), 'Expected SHA256 certificate fingerprint')
    source, target = work/'source.exe', work/'signed.exe'

    def sign(data):
        source.write_bytes(data)
        subprocess.run(['osslsigncode', 'sign', '-provider', args.provider,
                        '-pkcs11module', args.module, '-key', args.key,
                        '-certs', args.certs, '-h', 'sha256', '-ts', args.timestamp,
                        '-in', source, '-out', target], check=True)
        result = subprocess.run(['osslsigncode', 'verify', '-CAfile', args.ca,
                                 '-TSA-CAfile', args.tsa_ca, '-require-leaf-hash',
                                 'sha256:' + args.leaf, '-in', target],
                                check=True, stdout=subprocess.PIPE)
        require(b'Timestamp Server Signature verification: ok' in result.stdout.splitlines(),
                'Missing timestamp verification confirmation')
        signed = target.read_bytes()
        target.unlink()
        return signed
    return sign


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--arch', choices=ARCH, required=True)
    for option in ('input', 'output', 'setup-hash', 'zip-hash', 'provider', 'module',
                   'key', 'certs', 'leaf', 'ca', 'tsa-ca', 'timestamp'):
        parser.add_argument('--' + option, required=True)
    args = parser.parse_args()
    require(os.getenv('GITHUB_ACTIONS') != 'true', 'Manual release signing only')
    out = Path(args.output).absolute()
    require(not os.path.lexists(out), 'Choose a new output directory')
    names = [f'BitKeeper-Setup-{args.arch}.exe', f'BitKeeper-Portable-{args.arch}.zip']
    inputs = []
    for name, expected in zip(names, (args.setup_hash, args.zip_hash)):
        path = Path(args.input)/name
        require(path.is_file() and path.stat().st_size < LIMIT, 'Invalid input file')
        data = path.read_bytes()
        require(digest(data) == expected.lower(), 'Input hash mismatch: ' + name)
        inputs.append(data)
    with tempfile.TemporaryDirectory(dir=out.parent) as tmp:
        work = Path(tmp)
        packages = repack(*inputs, args.arch, signer(args, work))
        dist = work/'dist'
        dist.mkdir()
        sums = []
        for name, data in zip(names, packages):
            (dist/name).write_bytes(data)
            sums.append(digest(data) + '  ' + name + '\n')
        (dist/'SHA256SUMS').write_bytes(''.join(sums).encode())
        require(not os.path.lexists(out), 'Output already exists')
        dist.rename(out)


if __name__ == '__main__':
    try:
        main()
    except subprocess.CalledProcessError as error:
        # Never echo token URIs or provider arguments in a traceback.
        sys.exit(f'osslsigncode {error.cmd[1]} failed (exit {error.returncode})')
    except (ValueError, KeyError, OSError, struct.error, zipfile.BadZipFile) as error:
        sys.exit(f'Release signing stopped: {error}')
