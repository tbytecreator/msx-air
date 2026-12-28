import importlib.util
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
SCRIPT = ROOT / 'src' / 'create-nextor-hdd.py'
SPEC = importlib.util.spec_from_file_location('hdd', SCRIPT)
hdd = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(hdd)


@unittest.skipUnless(all(shutil.which(cmd) for cmd in ('mdir', 'mcopy', 'mmd', 'mrd', 'mdel')),
                     'mtools nao instalado')
class SofaRunTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.base = Path(self.tmp.name)
        self.image = self.base / 'hdd.dsk'
        self.software = self.base / 'software'
        self.package = self.software / 'SOFARUN'
        self.package.mkdir(parents=True)
        (self.package / 'SR.COM').write_bytes(b'\x21\x00\x00\x0a\xff')
        (self.package / 'SR.INI').write_bytes(b'[SYSTEM]\nSAVEPATH=A:\\SAVES\n')
        (self.package / 'SR.TXT').write_bytes(b'one\r\ntwo\n')
        hdd.create_hdd_image(self.image, ROOT / 'src' / 'nextor-boot-files',
                             software_dir=self.software)
        self.disk = f'{self.image}@@{hdd.partition_offset(self.image)}'

    def entries(self, path):
        return hdd.directory_entries(self.disk, path)

    def read(self, path):
        return hdd.mtool('mcopy', self.disk, path, '-').stdout

    def write(self, path, data):
        local = self.base / 'input'
        local.write_bytes(data)
        hdd.mtool('mcopy', self.disk, '-o', local, path)

    def test_new_hdd_normalizes_only_text_and_creates_directories(self):
        self.assertEqual(self.read('::/SOFARUN/SR.INI'),
                         b'[SYSTEM]\r\nSAVEPATH=A:\\SAVES\r\n')
        self.assertEqual(self.read('::/SOFARUN/SR.TXT'), b'one\r\ntwo\r\n')
        self.assertEqual(self.read('::/SOFARUN/SR.COM'), b'\x21\x00\x00\x0a\xff')
        for name in hdd.SOFARUN_DIRS:
            self.assertTrue(self.entries('::/')[name])
        self.assertEqual(self.entries('::/SOFARUN/'), {
            'SR.COM': False, 'SR.INI': False, 'SR.TXT': False,
        })

    def test_existing_hdd_preserves_customization_and_is_idempotent(self):
        custom = b'[SYSTEM]\nSAVEPATH=A:\\CUSTOM\n'
        self.write('::/SOFARUN/SR.INI', custom)
        self.write('::/SOFARUN/SR.TXT', b'docs\n')
        self.write('::/KEEP.TXT', b'keep')
        for name in hdd.SOFARUN_DIRS:
            hdd.mtool('mrd', self.disk, f'::/{name}')
        before = self.image.read_bytes()
        hdd.install_sofarun(self.image, self.software)
        self.assertEqual(self.read('::/SOFARUN/SR.INI'),
                         b'[SYSTEM]\r\nSAVEPATH=A:\\CUSTOM\r\n')
        self.assertEqual(self.read('::/SOFARUN/SR.TXT'), b'docs\r\n')
        self.assertEqual(self.read('::/KEEP.TXT'), b'keep')
        for name in hdd.SOFARUN_DIRS:
            self.assertTrue(self.entries('::/')[name])
        backups = list(self.base.glob('hdd.dsk.backup.*'))
        self.assertEqual(len(backups), 1)
        self.assertEqual(backups[0].read_bytes(), before)
        after = self.image.read_bytes()
        hdd.install_sofarun(self.image, self.software)
        self.assertEqual(self.image.read_bytes(), after)
        self.assertEqual(list(self.base.glob('hdd.dsk.backup.*')), backups)

    def test_installs_missing_files_without_overwriting_existing_binaries(self):
        hdd.mtool('mdel', self.disk, '::/SOFARUN/SR.TXT')
        self.write('::/SOFARUN/SR.COM', b'custom binary')
        hdd.install_sofarun(self.image, self.software)
        self.assertEqual(self.read('::/SOFARUN/SR.TXT'), b'one\r\ntwo\r\n')
        self.assertEqual(self.read('::/SOFARUN/SR.COM'), b'custom binary')

    def test_discards_flash_cache_and_keeps_other_settings(self):
        self.write('::/SETTINGS/SROM.FLH', b'cache')
        self.write('::/SETTINGS/SR.SST', b'settings')
        hdd.install_sofarun(self.image, self.software)
        self.assertEqual(self.entries('::/SETTINGS/'), {'SR.SST': False})
        self.assertEqual(list(self.base.glob('hdd.dsk.backup.*')), [])

    def test_rejects_conflicting_directory_without_changing_hdd(self):
        hdd.mtool('mrd', self.disk, '::/SAVES')
        self.write('::/SAVES', b'conflict')
        before = self.image.read_bytes()
        with self.assertRaisesRegex(RuntimeError, 'SAVES.*nao e um diretorio'):
            hdd.install_sofarun(self.image, self.software)
        self.assertEqual(self.image.read_bytes(), before)
        self.assertEqual(list(self.base.glob('hdd.dsk.backup.*')), [])

    def test_accepts_standard_fat16_boot_jumps(self):
        offset = hdd.partition_offset(self.image)
        with self.image.open('r+b') as image:
            image.seek(offset)
            image.write(b'\xeb\x58\x90')
        self.assertEqual(hdd.partition_offset(self.image), offset)

    def test_cli_installs_missing_package_files(self):
        hdd.mtool('mdel', self.disk, '::/SOFARUN/SR.TXT')
        result = subprocess.run([sys.executable, str(SCRIPT), '--install-sofarun', str(self.image)],
                                check=True, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
        self.assertIn(b'SofaRun atualizado', result.stdout)
        data = self.read('::/SOFARUN/SR.TXT')
        self.assertEqual(data, hdd.dos_text((ROOT / 'src/hdd-software/SOFARUN/SR.TXT').read_bytes()))

    def test_launcher_shared_lock_can_be_upgraded(self):
        self.write('::/SOFARUN/SR.INI', b'[SYSTEM]\n')
        result = subprocess.run(
            ['bash', '-c', 'exec 9>"$1"; flock -s 9; python3 "$2" --install-sofarun "$3" --locked',
             'bash', str(self.base / '.msxair-hdd.lock'), str(SCRIPT), str(self.image)],
            check=True, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
        self.assertIn(b'SofaRun atualizado', result.stdout)
        self.assertEqual(self.read('::/SOFARUN/SR.INI'), b'[SYSTEM]\r\n')


if __name__ == '__main__':
    unittest.main()
