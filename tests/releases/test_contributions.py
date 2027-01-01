"""Contribution rules are identical for a PR and its final squash commit."""
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / 'tools' / 'releases'))
from contributions import group_changes, parse_message, parse_registry, validate_changes

TABLE = """| Feature ID | Description | Introduced |
| --- | --- | --- |
"""
REGISTRY = TABLE + """| loot.order | Item order | v3.16.0 |
| `maps.preview` | Preview | v3.15 |
"""
NEW = '| loot.search | Find loot | Unreleased |'
UPDATE = """update: Improve boss loot (#42)

## Summary

- fix(loot.order): This is outside the list.

## Release changes

- improve(loot.order): Show equipment first
- feat(loot.search): Search for drops

## Tests
- [x] Ran the tests
"""


class ContributionTest(unittest.TestCase):
    def setUp(self):
        self.registry = parse_registry(REGISTRY)
        self.added = parse_registry(REGISTRY + NEW)
        self.retired = parse_registry(REGISTRY.replace('v3.16.0', 'Retired'))

    def test_registry(self):
        self.assertEqual(self.registry['maps.preview'], ('Preview', 'v3.15'))
        second = REGISTRY + '\n## More features\n\n' + TABLE + NEW
        self.assertEqual(parse_registry(second), self.added)
        for text in ['', TABLE, REGISTRY + REGISTRY, REGISTRY + '| loot.bad | Broken |',
                     REGISTRY.replace('Item order', ''), REGISTRY.replace('v3.15', 'v3.15-snapshot.1'),
                     REGISTRY.replace('---', '--'), REGISTRY.replace('loot.order', 'loot.Order')]:
            with self.subTest(text=text), self.assertRaises(ValueError):
                parse_registry(text)

    def test_one_change_ignores_body_and_squash_suffix(self):
        message = 'fix(loot.order): Show gear first (#54)\n\nTests passed\n\nSigned-off-by: Test'
        changes = parse_message(message)
        self.assertEqual(changes, [('fix', 'loot.order', 'Show gear first')])
        self.assertEqual(parse_message('perf(zone-maps.boss2): Load pins faster')[0][1], 'zone-maps.boss2')
        for kind in ('ci', 'docs', 'refactor', 'test', 'chore'):
            self.assertEqual(parse_message(f'{kind}(release): Check publication (#12)'), [])
            self.assertEqual(parse_message(f'{kind}: Check publication'), [])

    def test_update_and_required_fields(self):
        entries = parse_message(UPDATE.replace('\n', '\r\n'))
        self.assertEqual(entries, [('improve', 'loot.order', 'Show equipment first'),
                                   ('feat', 'loot.search', 'Search for drops')])
        merged = UPDATE.split('## Tests')[0] + 'Co-authored-by: Test <test@example.com>'
        self.assertEqual(parse_message(merged), entries)
        validate_changes(entries, self.registry, self.added)
        for message in ['', 'Fixed a bug', 'bug(toc.champions): Fix a bug', 'fix: Fix a bug',
                        'fix(loot): Missing topic', 'fix(loot.order): ', 'fix(loot.order): (#42)',
                        'fix(loot..order): Bad ID', 'fix(loot.order): <!-- hidden -->',
                        'ci: ', 'update: New things', UPDATE + '## Release changes',
                        UPDATE.replace('update:', 'ci:'), UPDATE.replace('- feat', '* feat'),
                        UPDATE.replace('loot.search', 'loot.order'), UPDATE.replace('- feat', '- docs'),
                        UPDATE.replace('- feat(loot.search): Search for drops', '')]:
            with self.subTest(message=message), self.assertRaises(ValueError):
                parse_message(message)

    def test_require_registered_ids_and_suggest_typos(self):
        with self.assertRaisesRegex(ValueError, 'Did you mean loot.order'):
            validate_changes(parse_message('fix(loot.ordr): Sort items'), self.registry, self.registry)
        with self.assertRaisesRegex(ValueError, 'Unreleased'):
            validate_changes(parse_message('feat(loot.search): Find loot'), self.registry, self.registry)
        with self.assertRaisesRegex(ValueError, 'Unreleased'):
            validate_changes(parse_message('feat(loot.order): Sort loot'), self.registry, self.registry)
        with self.assertRaisesRegex(ValueError, 'Unknown'):
            validate_changes(parse_message('fix(loot.search): Find loot'), self.registry, self.added)
        with self.assertRaisesRegex(ValueError, 'Retired'):
            validate_changes(parse_message('fix(loot.order): Sort loot'), self.retired, self.retired)
        for changed in [self.added, self.retired, {}, parse_registry(REGISTRY.replace('v3.15', 'v3.14'))]:
            with self.subTest(changed=changed), self.assertRaises(ValueError):
                validate_changes([], self.registry, changed)

    def test_revert_or_retire(self):
        feat = parse_message('feat(loot.search): Search for drops')
        undo = parse_message('revert(loot.search): Withdraw search')
        remove = parse_message('remove(loot.order): Remove sorting')
        restore = parse_message('revert(loot.order): Restore sorting')
        validate_changes(feat, self.added, self.added)
        validate_changes(undo, self.added, self.registry)
        validate_changes(remove, self.registry, self.retired)
        validate_changes(restore, self.retired, self.registry)
        for entries, before, after in [(undo, self.added, self.added), (remove, self.registry, self.registry),
                                       (restore, self.retired, self.retired), (remove, self.registry, {})]:
            with self.subTest(entries=entries), self.assertRaises(ValueError):
                validate_changes(entries, before, after)
        self.assertEqual(group_changes(feat + undo + remove + restore), [])
        with self.assertRaisesRegex(ValueError, 'No unpublished change'):
            group_changes(undo)

    def test_latest_description_wins_per_topic(self):
        entries = parse_message(UPDATE)
        entries += parse_message('fix(loot.search): Search drops in both difficulties')
        entries += parse_message('fix(loot.order): Show currency last')
        self.assertEqual(group_changes(entries), [
            ('fix', 'loot.order', 'Show currency last'),
            ('feat', 'loot.search', 'Search drops in both difficulties'),
        ])
        self.assertEqual(group_changes(entries + parse_message('revert(loot.search): Withdraw search')),
                         [('fix', 'loot.order', 'Show currency last')])
