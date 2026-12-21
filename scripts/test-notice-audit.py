# SPDX-License-Identifier: Apache-2.0
import hashlib
import io
from pathlib import Path
import runpy
import tarfile
import tempfile
import unittest

audit = runpy.run_path(str(Path(__file__).with_name('audit-notices.py')))['audit']


def put(path, data):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(data)


class NoticeTest(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name)
        self.stage = self.root/'stage'
        docs = self.stage/'usr/share/doc/bitkeeper'
        for name in ('LICENSE','NOTICE'):
            put(self.root/name, b'project')
            put(docs/name,b'project')
        for component in ('patch','diffutils'):
            put(self.root/'src/gnu'/component/'COPYING',b'gnu')
            put(docs/'licenses'/component/'COPYING',b'gnu')
        self.installed = self.stage/'usr/lib/bitkeeper/licenses/demo/sub_LICENSE'
        put(self.installed,b'original')
        put(self.root/'vendor/notice-policy.tsv', b'demo\t1\tsub/LICENSE\n')
        self.create([('sub/LICENSE',b'original'),('COPYING.extra',b'review')])

    def create(self, entries):
        self.src = self.root/'demo.tar.gz'
        with tarfile.open(self.src, 'w:gz') as tar:
            for name, data in entries:
                member = tarfile.TarInfo('demo-1/'+name)
                member.size = len(data)
                tar.addfile(member,io.BytesIO(data))
        sha = hashlib.sha256(self.src.read_bytes()).hexdigest()
        put(self.root/'vendor/sources.lock',f'demo|1|demo.tar.gz|{sha}|https://example.invalid\n'.encode())

    def test_inventory(self):
        result = audit(self.root,self.root,self.stage)
        self.assertEqual(result['components'][0]['review_candidates'],['COPYING.extra'])
        self.assertNotIn(str(self.root), str(result))

    def test_bad_copy(self):
        for content in (b'',b'modified'):
            put(self.installed,content)
            with self.assertRaises(ValueError):
                audit(self.root,self.root,self.stage)
        self.installed.unlink()
        self.installed.symlink_to(self.src)
        with self.assertRaises(ValueError):
            audit(self.root,self.root,self.stage)

    def test_archive(self):
        self.src.write_bytes(b'changed')
        with self.assertRaisesRegex(ValueError,'checksum'):
            audit(self.root,self.root)
        for entries in ([], [('sub/LICENSE', b'')], [('sub/LICENSE', b'x')]*2):
            self.create(entries)
            with self.assertRaises(ValueError):
                audit(self.root,self.root)


if __name__ == '__main__':
    unittest.main()
