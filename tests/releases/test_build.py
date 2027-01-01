"""Exercise snapshot stamping and packaging with a tiny add-on fixture."""
import re
import sys
import unittest
from pathlib import Path
from tempfile import TemporaryDirectory
from zipfile import ZipFile

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / 'tools' / 'releases'))
from build import lua_suites
from package import ROOT, package


class DiscoveryTest(unittest.TestCase):
    def test_tools_and_workflows_use_the_repository_layout(self):
        self.assertEqual(ROOT, Path(__file__).resolve().parents[2])
        tools = ROOT / 'tools'
        for path in tools.rglob('*'):
            if path.suffix in {'.py', '.lua', '.cjs', '.cpp', '.sh'}:
                self.assertIn(path.parent, (tools / 'addon', tools / 'releases'), path)
        for workflow in (ROOT / '.github/workflows').glob('*.yml'):
            for command in re.findall(r'\bpython3 (tools/[\w./-]+\.py)\b', workflow.read_text()):
                self.assertTrue((ROOT / command).is_file(), (workflow.name, command))

    def test_suites_use_discoverable_names_and_locations(self):
        tests = Path(__file__).resolve().parents[1]
        addon, release = tests / 'addon', tests / 'releases'
        for folder in (tests, addon, release):
            self.assertTrue((folder / '__init__.py').is_file(), folder)
        for path in tests.rglob('test*'):
            if path.suffix == '.py':
                self.assertIn(path.parent, (addon, release), path)
                self.assertTrue(path.match('test_*.py'), path)
            elif path.suffix == '.lua':
                self.assertEqual(path.parent, addon, path)
                self.assertTrue(path.match('test-*.lua'), path)

    def test_lua_discovery_for_current_and_archived_snapshots(self):
        with TemporaryDirectory() as tmp:
            source = Path(tmp)
            tests = source / 'tests'
            tests.mkdir()
            legacy = tests / 'test-route.lua'
            legacy.touch()
            self.assertEqual(lua_suites(source), [legacy])
            addon = tests / 'addon'
            addon.mkdir()
            (addon / 'helper.lua').touch()
            current = addon / 'test-route.lua'
            current.touch()
            self.assertEqual(lua_suites(source), [current])


class PackageTest(unittest.TestCase):
    def setUp(self):
        tmp = TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name)
        self.output = self.root / 'dist'
        self.addon = self.root / 'AzerothRoutes'
        (self.addon / 'Interiors').mkdir(parents=True)
        self.toc = self.addon / 'AzerothRoutes.toc'
        self.toc.write_text('## Version: 3.16.0-dev\nInteriorData.lua\nLootData.lua\nLoot.lua\nInstanceMap.lua\n')
        self.guide = self.addon / 'README.txt'
        self.guide.write_text('Azeroth Routes 3.16.0-dev (WoW 3.3.5a)\n')
        (self.addon / 'InteriorData.lua').write_text('[389] = {name = "RFC",\n{name = "Hall",\nbosses = {}')
        for name in ('LootData.lua', 'Loot.lua', 'InstanceMap.lua', 'Interiors/389-1.tga', 'Interiors/old.tga'):
            (self.addon / name).touch()

    def test_stamping_and_reproducibility(self):
        for version in ('3.16.0-snapshot.10', '3.16.0'):
            path = package(self.output, version, root=self.root)
            self.assertEqual(path.name, f'AzerothRoutes-v{version}-WoW-3.3.5a.zip')
            with ZipFile(path) as archive:
                self.assertIn(f'## Version: {version}\n', archive.read('AzerothRoutes/AzerothRoutes.toc').decode())
                self.assertTrue(archive.read('AzerothRoutes/README.txt').decode().startswith(f'Azeroth Routes {version} '))
                self.assertIn('AzerothRoutes/Interiors/389-1.tga', archive.namelist())
                self.assertNotIn('AzerothRoutes/Interiors/old.tga', archive.namelist())
            original = path.read_bytes()
            self.toc.touch()
            self.assertEqual(original, package(self.output, version, root=self.root).read_bytes())
        self.assertIn('3.16.0-dev', self.toc.read_text())
        self.assertIn('3.16.0-dev', self.guide.read_text())

    def test_failed_install_check_keeps_previous_zip(self):
        def fail(install):
            self.assertTrue((install / 'AzerothRoutes' / 'AzerothRoutes.toc').is_file())
            raise RuntimeError('failed suite')

        path = package(self.output, root=self.root)
        original = path.read_bytes()
        (self.addon / 'Loot.lua').write_text('changed')
        with self.assertRaisesRegex(RuntimeError, 'failed suite'):
            package(self.output, root=self.root, verify_install=fail)
        self.assertEqual(path.read_bytes(), original)

    def test_invalid_inputs(self):
        with self.assertRaisesRegex(ValueError, 'Invalid add-on version'):
            package(self.output, '../../bad', root=self.root)
        self.toc.write_text(self.toc.read_text() + '../outside.lua\n')
        with self.assertRaisesRegex(ValueError, 'top-level Lua filenames'):
            package(self.output, root=self.root)
        self.guide.write_text('Azeroth Routes 3.15 (WoW 3.3.5a)')
        with self.assertRaisesRegex(ValueError, 'same source version'):
            package(self.output, root=self.root)


if __name__ == '__main__':
    unittest.main()
