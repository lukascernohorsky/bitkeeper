# SPDX-License-Identifier: Apache-2.0
"""Local format checks and Linux-only real signing smoke test."""
import io
import os
from pathlib import Path
import struct
import subprocess
import sys
import tempfile
import unittest
import zipfile

from types import SimpleNamespace
from unittest.mock import patch
from sign_windows import ARCH, digest, pack_setup, repack, unpack_setup, signer


def fixture(arch):
    stub = b'MZ' + bytes(58) + struct.pack('<I',64) + b'PE\0\0' + struct.pack('<H', ARCH[arch]) + bytes(18)
    files = {n: n.encode() for n in ('bk.exe','portable.exe','runtime/bin/tclsh.exe',
                                    'runtime/bin/wish.exe','runtime/bin/tk.dll','test/č.txt')}
    files.update({'runtime': None, 'runtime/bin': None, 'test': None})

    def ledger():
        entries = [('D\t' + n if d is None else 'F\t' + digest(d) + '\t' + n)
                   for n,d in files.items() if n != 'payload.tsv']
        files['payload.tsv'] = ('BK-WINDOWS-PAYLOAD\t1\t' + arch + '\r\n' +
                                '\r\n'.join(sorted(entries)) + '\r\n').encode()
    ledger()
    buf = io.BytesIO()
    with zipfile.ZipFile(buf, 'w') as archive:
        for name, data in files.items():
            if data is not None:
                archive.writestr(name, data)
    files['setup.exe'] = b'installer'
    ledger()
    return pack_setup(stub, files), buf.getvalue()


class FormatTest(unittest.TestCase):
    def test_release_policy(self):
        opts = SimpleNamespace(timestamp='https://example.invalid/tsa', leaf='1'*64,
                               key='pkcs11:object=test', provider='provider', module='module',
                               certs='public.pem', ca='ca.pem', tsa_ca='tsa.pem')
        with tempfile.TemporaryDirectory() as tmp:
            work = Path(tmp)
            def tool(cmd, **kwargs):
                if cmd[1] == 'sign':
                    self.assertIn('-ts', cmd)
                    self.assertIn('-provider', cmd)
                    self.assertIn('-pkcs11module', cmd)
                    Path(cmd[-1]).write_bytes(b'signed')
                else:
                    self.assertIn('sha256:' + opts.leaf, cmd)
                    self.assertIn('-TSA-CAfile', cmd)
                return SimpleNamespace(stdout=report)
            with patch('subprocess.run', side_effect=tool):
                report = b'Timestamp is not available'
                with self.assertRaises(ValueError):
                    signer(opts, work)(b'image')
                report = b'Timestamp Server Signature verification: ok'
                self.assertEqual(signer(opts, work)(b'image'), b'signed')
            opts.key += '?pin-value=forbidden'
            with self.assertRaises(ValueError):
                signer(opts, work)

    def test_roundtrip(self):
        for arch in ARCH:
            exe, archive = fixture(arch)
            result, portable = repack(exe, archive, arch, lambda b: b)
            self.assertEqual(result, exe)
            repack(result, portable, arch, lambda b: b)
            def change(data):
                return data if data.startswith(b'MZ') else data + b'-signed'
            result, portable = repack(exe, archive, arch, change)
            self.assertEqual(unpack_setup(result, arch)[1]['bk.exe'], b'bk.exe-signed')
            repack(result, portable, arch, lambda b: b)

    def test_refuse_before_signing(self):
        exe, archive = fixture('i686')
        stub, files = unpack_setup(exe, 'i686')
        files['bk.exe'] = b'changed'
        for bad in (exe[:-1], pack_setup(stub, files), exe[:100]+b'!'+exe[101:]):
            with self.assertRaises(ValueError):
                repack(bad, archive, 'i686', self.fail)
        with self.assertRaises(ValueError):
            repack(exe, archive, 'aarch64', self.fail)


def smoke(arch, folder):
    # Test key lives only in an anonymous Linux memory file, never in the
    # checkout, output directory or an uploaded artifact.
    run = subprocess.run
    with tempfile.TemporaryDirectory() as tmp, os.fdopen(os.memfd_create('bk-ci'), 'w+b') as key:
        cert = Path(tmp)/'cert.pem'
        source = Path(tmp)/'image.exe'
        target = Path(tmp)/'signed.exe'
        fd = key.fileno()
        uri = f'/proc/self/fd/{fd}'
        run(['openssl','req','-new','-x509','-newkey','rsa:2048','-nodes','-days','1',
             '-subj','/CN=BitKeeper ephemeral CI','-addext','extendedKeyUsage=codeSigning',
             '-keyout',uri,'-out',cert], pass_fds=(fd,), check=True)
        def sign(data):
            source.write_bytes(data)
            run(['osslsigncode','sign','-certs',cert,'-key',uri,'-h','sha256',
                 '-in',source,'-out',target], pass_fds=(fd,), check=True)
            run(['osslsigncode','verify','-CAfile',cert,'-in',target], check=True)
            signed = target.read_bytes()
            target.unlink()
            return signed
        exe = (folder/f'BitKeeper-Setup-{arch}.exe').read_bytes()
        archive = (folder/f'BitKeeper-Portable-{arch}.zip').read_bytes()
        result, portable = repack(exe, archive, arch, sign)
        pe = struct.unpack_from('<I', result, 60)[0]
        directory = pe + 24 + (96 if arch == 'i686' else 112) + 32
        offset, length = struct.unpack_from('<II', result, directory)
        if offset + length != len(result) or not length:
            raise ValueError('Invalid certificate table')
        body = result[:offset].rstrip(b'\0')
        if offset - len(body) > 7:
            raise ValueError('Unexpected alignment')
        repack(body, portable, arch, lambda data: data)
        print('BK_OSSLSIGNCODE_OK', arch)


if __name__ == '__main__':
    if len(sys.argv) == 3:
        smoke(sys.argv[1], Path(sys.argv[2]))
    else:
        unittest.main()
