"""Exercise release ranges against actual Git objects in isolated local repositories."""
import json
import os
import subprocess
import sys
import textwrap
import unittest
from pathlib import Path
from tempfile import TemporaryDirectory
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / 'tools' / 'releases'))
import release
from validate_commits import history, proposed, stable_bugs, verify_report

REGISTRY = """| Feature ID | Description | Introduced |
| --- | --- | --- |
| loot.order | Sort drops | v3.16.0 |
| maps.preview | Preview a dungeon | v3.16.0 |
"""
SEARCH = '| loot.search | Search for gear | Unreleased |\n'
SAVED = '| loot.saved | Save items | Unreleased |\n'
SNAPSHOT = 'v3.17.0-snapshot.5'
NEXT = 'v3.18.0-snapshot.1'


class HistoryTest(unittest.TestCase):
    def git(self, *args):
        return subprocess.check_output(['git', '-c', 'user.name=Tester', '-c', 'user.email=test@example.com',
                                        '-c', 'commit.gpgSign=false', '-c', 'tag.gpgSign=false',
                                        '-c', 'core.hooksPath=.git/no-hooks', *args], cwd=self.root, text=True)

    def commit(self, message, filename=None, text=None):
        if filename:
            path = self.root / filename
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text(text, encoding='utf-8')
            self.git('add', filename)
        self.git('commit', '-q', '--allow-empty', '-m', message)

    def setUp(self):
        env = {k: v for k, v in os.environ.items() if not k.startswith('GIT_')}
        env.update(GIT_CONFIG_GLOBAL=os.devnull, GIT_CONFIG_NOSYSTEM='1')
        isolated = patch.dict(os.environ, env, clear=True)
        isolated.start()
        self.addCleanup(isolated.stop)
        temp = TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name)
        override = patch.object(release, 'ROOT', self.root)
        override.start()
        self.addCleanup(override.stop)
        self.git('init', '-q')
        self.commit('Previous release', 'README.md', '<!-- stable-release:start -->\n<!-- stable-release:end -->')
        self.git('tag', 'v3.15')
        self.commit('Add instance maps', 'changes/v3.16.0.md', 'Initial maps\n')
        self.commit('Preview dungeons', 'changes/notes/maps.md', 'Dungeon previews\n')
        self.git('tag', 'v3.16.0-snapshot.29')
        self.git('tag', 'v3.16.0')
        self.commit('ci: Register existing features', 'Features.md', REGISTRY)

    def test_legacy_notes_are_frozen_and_maintenance_is_previewable(self):
        (self.root / 'changes/v3.16.0.md').write_text('Local edit', encoding='utf-8')
        self.assertEqual(release.compose('v3.16.0-snapshot.29'), 'Initial maps\n\nDungeon previews')
        self.git('tag', SNAPSHOT)
        self.assertIn('No player changes', release.preview_notes(SNAPSHOT))
        with self.assertRaisesRegex(ValueError, 'No player changes'):
            release.compose(SNAPSHOT)

    def test_only_the_complete_published_archive_can_be_removed(self):
        message = 'chore(release): Remove archived notes'
        self.git('rm', '-q', 'changes/v3.16.0.md')
        with self.assertRaisesRegex(ValueError, 'historical notes'):
            proposed(self.root, message)
        self.git('rm', '-q', 'changes/notes/maps.md')
        self.assertEqual(proposed(self.root, message), [])
        self.commit(message)
        self.assertEqual(proposed(self.root, message, 'HEAD^', merged=True), [])
        self.assertEqual(history(self.root, 'v3.16.0', 'HEAD')[1], [])
        self.assertEqual(release.compose('v3.16.0-snapshot.29'), 'Initial maps\n\nDungeon previews')
        self.commit('docs: Add a note', 'changes/notes/new.md', 'Unexpected')
        with self.assertRaisesRegex(ValueError, 'historical notes'):
            history(self.root, 'v3.16.0', 'HEAD')

    def test_unarchived_content_cannot_be_deleted(self):
        self.commit('docs: Edit baseline', 'changes/v3.16.0.md', 'Unpublished')
        self.git('rm', '-qr', 'changes')
        with self.assertRaisesRegex(ValueError, 'historical notes'):
            proposed(self.root, 'chore: Remove notes')

    def test_ci_uses_the_base_validator_before_and_after_the_move(self):
        workflow = Path(__file__).resolve().parents[2] / '.github/workflows/ci.yml'
        job = workflow.read_text().split('  contribution:\n')[1].split('\n  test:\n')[0]
        script = textwrap.dedent(job.split('        run: |\n')[1].split('\n\n')[0])
        for layout in ('tools', 'tools/releases'):
            with self.subTest(layout=layout), TemporaryDirectory() as runner:
                self.commit('ci: Add helper', f'{layout}/contributions.py', f"source = '{layout}'")
                self.commit('ci: Install validator', f'{layout}/validate_commits.py',
                            'from contributions import source\nprint(source)')
                self.commit('ci: Change validator in PR', f'{layout}/validate_commits.py',
                            'raise SystemExit("Used PR code")')
                result = subprocess.run(['bash', '-eo', 'pipefail', '-c', script], cwd=self.root,
                                        env={'PATH': os.environ['PATH'], 'RUNNER_TEMP': runner},
                                        capture_output=True, text=True)
                self.assertEqual(result.returncode, 0, result.stderr)
                self.assertEqual(result.stdout.strip(), layout)

    def test_pr_checks_the_proposed_squash_and_ignores_wip_commits(self):
        base = self.git('rev-parse', 'HEAD').strip()
        self.git('checkout', '-q', '-b', 'contributor')
        self.commit('WIP', 'Features.md', REGISTRY + SEARCH)
        self.commit('test fixes')
        head = self.git('rev-parse', 'HEAD').strip()
        self.git('checkout', '-q', '--detach', base)
        self.git('merge', '-q', '--no-ff', '-m', 'Test merge', head)
        pr = dict(base={'sha': base}, head={'sha': head}, title='feat(loot.search): Find equipment', body=None)
        path = self.root / 'event.json'

        def check(title):
            path.write_text(json.dumps({'pull_request': dict(pr, title=title)}), encoding='utf-8')
            return subprocess.run([sys.executable, Path(__file__).resolve().parents[2] /
                                   'tools/releases/validate_commits.py', '--pr'], cwd=self.root,
                                  env=dict(os.environ, GITHUB_EVENT_PATH=str(path)), text=True,
                                  capture_output=True)

        result = check(pr['title'])
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn('loot.search', result.stdout)
        self.assertIn('Register new IDs', check('ci: Test').stderr)
        self.assertIn('Expected a player-facing', check('WIP').stderr)
        pr['head']['sha'] = base
        self.assertIn('Checkout does not match', check(pr['title']).stderr)

    def test_proposed_revert_needs_history_and_changelog_is_guarded(self):
        undo = 'revert(loot.order): Withdraw change'
        with self.assertRaisesRegex(ValueError, 'No unpublished change'):
            proposed(self.root, undo)
        self.commit('improve(loot.order): List gear first')
        self.assertEqual(proposed(self.root, undo)[0][0], 'revert')
        self.commit('docs: Write changelog', 'CHANGELOG.md', '# Changelog\n')
        with self.assertRaisesRegex(ValueError, 'CHANGELOG.md'):
            history(self.root, 'v3.16.0', 'HEAD')

    def test_stable_bug_links_stay_out_of_player_notes_and_history_is_offline(self):
        title = 'fix(loot.order): List equipment first'
        template = (Path(__file__).resolve().parents[2] / '.github/PULL_REQUEST_TEMPLATE.md').read_text()
        self.assertEqual(stable_bugs(title + '\n\n' + template), {})
        marked = title + ' (#43)\n\nStable-Bug: v3.16.0 Refs #123'
        self.commit(marked)
        with patch('validate_commits.verify_report') as lookup:
            proposed(self.root, marked, 'HEAD^', merged=True)
            lookup.assert_called_once_with('123', 'v3.16.0')
            lookup.reset_mock()
            proposed(self.root, title, 'HEAD^', merged=True)
            self.commit('update: Improve previews (#44)\n\nStable-Bug: v3.15 Refs #124\n\n'
                        '## Release changes\n- fix(maps.preview): Show the correct floor\n'
                        '- improve(loot.order): List equipment before tokens')
            self.git('tag', SNAPSHOT)
            self.assertEqual(release.compose(SNAPSHOT), '### Enhancements\n\n- List equipment before tokens'
                             '\n\n### Bug fixes\n\n- Show the correct floor')
            self.assertNotIn('Refs #', release.preview_notes(SNAPSHOT))
            lookup.assert_not_called()

    def test_stable_bug_marker_requires_tag_and_nonclosing_references(self):
        title = 'fix(loot.order): Sort gear\r\n\r\n'
        ref = 'Stable-Bug: v3.16.0 Refs #123'
        self.assertEqual(stable_bugs(title + ref + '\r\nStable-Bug: v3.15 Refs #99'),
                         {'123': 'v3.16.0', '99': 'v3.15'})
        for bad in ('v3.16.0-snapshot.29', 'v3.16.0-dev', 'v9.99.0'):
            with self.subTest(bad=bad), self.assertRaises(ValueError):
                proposed(self.root, title + ref.replace('v3.16.0', bad))
        for extra in ('Fixes #123', 'CLOSED: gitvish007/azeroth-routes#123',
                      'resolve https://github.com/gitvish007/azeroth-routes/issues/123', ref):
            with self.subTest(extra=extra), self.assertRaises(ValueError):
                stable_bugs(title + ref + '\r\n' + extra)
        for msg in (title + ref.replace('123', '0'), title + ref.replace('Refs', 'Fixes'),
                    title.strip() + ' ' + ref, title + '## Release changes\n' + ref,
                    'docs: Update the guide\n\n' + ref):
            with self.subTest(message=msg), self.assertRaises(ValueError):
                proposed(self.root, msg)

    def test_pr_requires_an_open_bug_on_the_affected_stable_release(self):
        release_info = dict(tag_name='v3.16.0', published_at='2026-12-26', draft=False, prerelease=False)
        issue = dict(title='[Stable v3.16.0] Sorting', state='open', labels=[{'name': 'bug'}])
        with patch('validate_commits.github_read') as read:
            for report in (issue, dict(issue, title='[Stable] Sorting',
                                       body='### Affected stable release\r\n\r\n3.16.0\r\n')):
                read.side_effect = [release_info, report]
                verify_report('123', 'v3.16.0')
            for invalid in (dict(issue, pull_request={}), dict(issue, state='closed'), dict(issue, labels=[]),
                            dict(issue, title='[Stable v3.15] Sorting'),
                            dict(issue, body='### Affected stable release\n\nv3.16.0-snapshot.29')):
                read.side_effect = [release_info, invalid]
                with self.subTest(report=invalid), self.assertRaises(ValueError):
                    verify_report('123', 'v3.16.0')
            for invalid in (dict(release_info, draft=True), dict(release_info, prerelease=True),
                            dict(release_info, published_at=None)):
                read.side_effect = [invalid]
                with self.subTest(release=invalid), self.assertRaises(ValueError):
                    verify_report('123', 'v3.16.0')

    def test_release_and_following_cycle(self):
        self.commit('update: Improve loot and maps (#42)\n\n## Release changes\n'
                    '- feat(loot.search): Search for drops\n'
                    '- improve(loot.order): Put tokens first\n'
                    '- fix(maps.preview): Center the preview\n\n## Testing\nPassed',
                    'Features.md', REGISTRY + SEARCH)
        self.commit('fix(loot.search): Search for drops on both difficulties')
        self.commit('improve(loot.order): Put gear first')
        self.commit('revert(maps.preview): Withdraw preview changes')
        self.commit('test(loot): Replay searches')
        self.git('tag', SNAPSHOT)
        self.commit('feat(loot.saved): Save favorites', 'Features.md', REGISTRY + SEARCH + SAVED)
        self.commit('fix(loot.order): Move emblems to the end')

        count, revisions = history(self.root, 'v3.16.0', SNAPSHOT)
        self.assertEqual((count, len(revisions)), (6, 6))
        notes = release.compose(SNAPSHOT)
        self.assertEqual(notes, '### New features\n\n- Search for drops on both difficulties\n\n'
                                '### Enhancements\n\n- Put gear first')
        preview = release.preview_notes(SNAPSHOT)
        for expected in ('superseded', 'cancelled', 'selected', 'loot.search', notes):
            self.assertIn(expected, preview)
        self.assertNotIn('Save favorites', preview)
        self.assertNotIn('Move emblems', preview)

        # Simulate a verified publication and its three independent documentation writes.
        self.git('tag', 'v3.17.0', SNAPSHOT)

        def record(filename, tag, changes, render):
            path = self.root / filename
            current = path.read_text(encoding='utf-8') if path.exists() else '# Changelog\n\n'
            updated = render(current, tag, changes)
            if updated != current:
                self.commit(f'docs(release): Record {tag} in {filename}', filename, updated)

        with patch.object(release, 'published_notes', return_value=('v3.17.0', notes)), \
                patch.object(release, 'record_file', side_effect=record):
            env = {'APPROVED_SNAPSHOT': SNAPSHOT}
            release.record_changelog(env)
            release.record_readme(env)
            release.record_features(env)
            head = self.git('rev-parse', 'HEAD')
            release.record_features(env)
            self.assertEqual(self.git('rev-parse', 'HEAD'), head)
        self.assertEqual(self.git('show', 'HEAD:Features.md'),
                         REGISTRY + SEARCH.replace('Unreleased', 'v3.17.0') + SAVED)
        self.assertIn(notes, self.git('show', 'HEAD:CHANGELOG.md'))
        self.assertIn('Put gear first', self.git('show', 'HEAD:README.md'))
        self.git('tag', NEXT)
        self.assertEqual(release.compose(NEXT), '### New features\n\n- Save favorites\n\n'
                                              '### Bug fixes\n\n- Move emblems to the end')
        self.assertEqual(release.compose(SNAPSHOT), notes)

    def test_removal_revert_cannot_rewrite_a_shipped_version(self):
        self.commit('remove(loot.order): Remove sorting', 'Features.md',
                    REGISTRY.replace('Sort drops | v3.16.0', 'Sort drops | Retired'))
        self.commit('revert(loot.order): Restore sorting', 'Features.md',
                    REGISTRY.replace('Sort drops | v3.16.0', 'Sort drops | v3.15'))
        with self.assertRaisesRegex(ValueError, 'original introduction version'):
            history(self.root, 'v3.16.0', 'HEAD')

    def test_generated_title_does_not_exempt_arbitrary_registry_changes(self):
        self.git('tag', 'v3.17.0')
        self.commit('docs(release): Record v3.17.0 in Features.md', 'Features.md',
                    REGISTRY.replace('Sort drops', 'Changed description'))
        with self.assertRaisesRegex(ValueError, 'Unexpected feature change'):
            history(self.root, 'refs/tags/v3.17.0', 'HEAD')
