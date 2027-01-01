"""Exercise player notes against real tags in a disposable repository."""
import os
import sys
import unittest
from pathlib import Path
from tempfile import TemporaryDirectory
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / 'tools' / 'releases'))
import release


class NotesTest(unittest.TestCase):
    def setUp(self):
        temp = TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name)
        self.notes = self.root / 'changes' / 'notes'
        self.notes.mkdir(parents=True)
        root = patch.object(release, 'ROOT', self.root)
        root.start()
        self.addCleanup(root.stop)
        # Never inherit the caller's Git worktree, index, hooks or signing settings.
        env = {k: v for k, v in os.environ.items() if not k.startswith('GIT_')}
        env.update(GIT_CONFIG_GLOBAL=os.devnull, GIT_CONFIG_NOSYSTEM='1')
        isolated = patch.dict(os.environ, env, clear=True)
        isolated.start()
        self.addCleanup(isolated.stop)
        release.git('init', '-q', '-b', 'main')
        release.git('config', 'user.name', 'Notes Test')
        release.git('config', 'user.email', 'notes@example.invalid')
        self.commit('v3.15', previous='- Previous stable feature')

    def commit(self, tag=None, **notes):
        for name, body in notes.items():
            path = self.notes / f'{name}.md'
            if body is None:
                path.unlink()
            else:
                path.write_text(body, encoding='utf-8')
        release.git('add', '-A')
        release.git('commit', '-q', '--allow-empty', '-m', 'Maintenance subject hidden from players')
        if tag:
            release.git('tag', tag)

    def test_tested_tree_excludes_later_edits_removed_features_and_duplicate_notes(self):
        self.commit(map='- First draft', reverted='- Removed feature')
        self.commit('v3.16.0-snapshot.1', map='- Maps', duplicate='- Maps\n', reverted=None)
        self.commit('v3.16.0-snapshot.2', map='- Updated maps', loot='- Loot', duplicate=None)
        self.assertEqual(release.compose('v3.16.0-snapshot.1'), '- Maps')
        self.assertEqual(release.compose('v3.16.0-snapshot.2'), '- Loot\n\n- Updated maps')

    def test_historical_release_only_includes_new_notes_even_across_merges(self):
        release.git('checkout', '-q', '-b', 'feature')
        self.commit(bosses='- Boss locations')
        release.git('checkout', '-q', 'main')
        release.git('merge', '-q', '--no-ff', '-m', 'Merge feature', 'feature')
        release.git('tag', 'v3.16.0-snapshot.1')
        self.assertEqual(release.compose('v3.16.0-snapshot.1'), '- Boss locations')

    def test_initial_maps_baseline_covers_existing_snapshots_only_in_its_version(self):
        self.commit('v3.16.0-snapshot.10')
        (self.root / 'changes' / 'v3.16.0.md').write_text('### Maps\n\n- Choose a floor.\n')
        self.commit('v3.16.0-snapshot.12', fix='- Fixed navigation.')
        release.git('tag', 'v3.16.0')
        (self.root / 'changes' / 'v3.16.0.md').unlink()
        self.assertEqual(release.compose('v3.16.0-snapshot.10'), '### Maps\n\n- Choose a floor.')
        self.assertEqual(release.compose('v3.16.0-snapshot.12'),
                         '### Maps\n\n- Choose a floor.\n\n- Fixed navigation.')
        self.commit('v3.17.0-snapshot.1', other='- A new feature.')
        with self.assertRaisesRegex(ValueError, 'historical notes'):
            release.compose('v3.17.0-snapshot.1')

    def test_missing_blank_or_release_level_notes_block_publication(self):
        self.commit('v3.16.0-snapshot.1')
        self.commit('v3.16.0-snapshot.2', blank='  \n', valid='- A valid note')
        self.commit('v3.16.0-snapshot.3', blank='## v3.99.0\n\n- Invalid release header')
        for n in (1, 2, 3):
            with self.subTest(snapshot=n), self.assertRaises(ValueError):
                release.compose(f'v3.16.0-snapshot.{n}')


if __name__ == '__main__':
    unittest.main()
