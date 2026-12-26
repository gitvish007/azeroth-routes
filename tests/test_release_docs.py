"""Check post-publication documentation with fake GitHub and GitBook responses."""
import base64
import io
import json
import os
import sys
import unittest
from pathlib import Path
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'tools'))
import gitbook
import release

TAG = 'v3.17.0'
CHANGES = '### Navigation\n\nFollow the dots.\n\n- Choose a boss.\n- Open loot.'
README = '# Guide\n\n<!-- stable-release:start -->\nOld\n<!-- stable-release:end -->\n\n## Install\n'


class DocsTestCase(unittest.TestCase):
    def setUp(self):
        # Keep simulated publication messages out of real Actions logs.
        stdout = patch('sys.stdout', io.StringIO())
        stdout.start()
        self.addCleanup(stdout.stop)


class ReleaseDocsTest(DocsTestCase):
    def test_only_the_stable_block_changes_and_highlights_stay_short(self):
        updated = release.update_readme(README, TAG, CHANGES + '\n\n' + 'x' * 801)
        self.assertTrue(updated.startswith('# Guide\n\n<!-- stable-release:start -->'))
        self.assertTrue(updated.endswith('<!-- stable-release:end -->\n\n## Install\n'))
        self.assertIn('/download/v3.17.0/AzerothRoutes-v3.17.0-WoW-3.3.5a.zip', updated)
        self.assertIn('/releases/tag/v3.17.0', updated)
        self.assertIn('Follow the dots.', updated)
        self.assertIn('- Open loot.', updated)
        self.assertNotIn('xxx', updated)
        self.assertEqual(release.update_readme(updated, TAG, CHANGES), updated)
        for bad in ('', README * 2, README.replace('start', 'end'),
                    '<!-- stable-release:end --><!-- stable-release:start -->'):
            with self.assertRaises(ValueError):
                release.update_readme(bad, TAG, CHANGES)

    def test_repository_has_one_marked_section_and_scoped_gitbook_secret(self):
        text = (release.ROOT / 'README.md').read_text(encoding='utf-8')
        self.assertIn('## Install', release.update_readme(text, TAG, CHANGES))
        workflows = release.ROOT / '.github/workflows'
        for path in workflows.glob('*.yml'):
            workflow = path.read_text(encoding='utf-8')
            self.assertEqual(workflow.count('secrets.GITBOOK_API_TOKEN'), int(path.name == 'release.yml'))
            if path.name == 'release.yml':
                self.assertIn('python3 tools/release.py readme', workflow)
                self.assertIn('python3 tools/gitbook.py', workflow)

    @patch('release.published_notes', return_value=(TAG, CHANGES))
    @patch('release.git', return_value='original')
    @patch('release.subprocess.run')
    @patch('release.output')
    def test_readme_stale_blob_and_retry(self, read, write, git, notes):
        def blob(sha, text):
            return json.dumps(dict(sha=sha, content=base64.b64encode(text.encode()).decode()))
        read.return_value = blob('edited', README)
        with self.assertRaisesRegex(ValueError, 'README.md changed'):
            release.record_readme({})
        write.assert_not_called()
        read.return_value = blob('original', README)
        release.record_readme({})
        self.assertIn(f'repos/{release.REPO}/contents/README.md', write.call_args.args[0])
        payload = json.loads(write.call_args.kwargs['input'])
        self.assertEqual((payload['branch'], payload['sha']), ('main', 'original'))
        read.return_value = blob('updated', base64.b64decode(payload['content']).decode())
        release.record_readme({})
        write.assert_called_once()

    @patch('gitbook.api')
    @patch('release.output')
    def test_snapshot_and_failed_verification_cannot_write_docs(self, github, book):
        for action in (release.record_readme, gitbook.publish):
            with self.assertRaises(ValueError):
                action({'GITHUB_EVENT_NAME': 'push'})
        github.assert_not_called()
        with patch('release.approved_pair', return_value=('snapshot', TAG)), \
                patch('release.git', return_value='head'), \
                patch('release.verified_stable', side_effect=ValueError('unverified')):
            github.return_value = '{}'
            for action in (release.record_readme, gitbook.publish):
                with self.assertRaisesRegex(ValueError, 'unverified'):
                    action({'GITHUB_SHA': 'head'})
        book.assert_not_called()
        self.assertTrue(all(call.args[-1].endswith('/releases/latest') for call in github.call_args_list))

    @patch('gitbook.http.client.HTTPSConnection')
    def test_gitbook_secret_required_and_only_sent_to_gitbook(self, connect):
        with patch.dict(os.environ, GITBOOK_API_TOKEN=''), self.assertRaisesRegex(ValueError, 'GITBOOK_API_TOKEN'):
            gitbook.api('content/pages')
        connect.assert_not_called()
        reply = io.BytesIO(b'{"pages":[]}')
        reply.status = 200
        connect.return_value.getresponse.return_value = reply
        with patch.dict(os.environ, GITBOOK_API_TOKEN='test-token'):
            self.assertEqual(gitbook.api('content/pages'), {'pages': []})
        self.assertEqual(connect.call_args.args[0], 'api.gitbook.com')
        method, path, body, headers = connect.return_value.request.call_args.args
        self.assertEqual((method, path, body), ('GET', f'/v1/spaces/{gitbook.SPACE}/content/pages', None))
        self.assertEqual(headers['Authorization'], 'Bearer test-token')


@patch('release.published_notes', return_value=(TAG, CHANGES))
@patch('gitbook.api')
class GitBookTest(DocsTestCase):
    page = dict(id='new', slug='v3-17-0', title=TAG)
    empty = dict(pages=[dict(id=gitbook.PARENT, path='release-notes', pages=[])])
    published = dict(pages=[dict(id=gitbook.PARENT, path='release-notes', pages=[page])])
    markdown = dict(markdown=f'# {TAG}\n\n{release.release_links(TAG)}\n\n{CHANGES}')
    current = dict(status='draft', revision='edited', outdated=False)
    draft = [empty, dict(items=[]), dict(items=[]), dict(id='cr', revision='base'), empty,
             dict(revision='edited'), published, markdown]

    def test_adds_only_a_new_child_and_verifies_after_merge(self, api, notes):
        api.side_effect = self.draft + [self.current, dict(result='merge'), self.published, self.markdown]
        gitbook.publish({})
        posts = [c.args for c in api.call_args_list if len(c.args) > 1]
        self.assertEqual([p for p, _ in posts], ['change-requests', 'change-requests/cr/content?compat=true',
                                                'change-requests/cr/merge'])
        self.assertEqual(posts[1][1]['expectedRevision'], 'base')
        self.assertEqual(posts[1][1]['changes'], [dict(operation='insert_page', title=TAG, slug='v3-17-0',
                                                       at=0, into=gitbook.PARENT, document=self.markdown)])
        self.assertEqual(api.call_args.args, ('content/page/new?format=markdown',))

    def test_existing_release_is_preserved_and_conflicts_fail_closed(self, api, notes):
        api.side_effect = [self.published, self.markdown]
        gitbook.publish({})
        for responses in ([self.published, dict(markdown='unrelated')], [dict(pages=[])],
                          [self.empty, dict(items=[dict(subject=f'Publish Azeroth Routes {TAG} release notes')])]):
            api.side_effect = responses
            with self.assertRaises(ValueError):
                gitbook.publish({})
        self.assertTrue(all(len(c.args) == 1 for c in api.call_args_list))

    def test_rejects_concurrent_draft_and_merge_conflicts(self, api, notes):
        for current in (dict(self.current, outdated=True), dict(self.current, revision='someone-else')):
            api.side_effect = self.draft + [current]
            with self.assertRaisesRegex(ValueError, 'draft changed'):
                gitbook.publish({})
            self.assertEqual(api.call_args.args, ('change-requests/cr',))
        api.side_effect = self.draft + [self.current, dict(result='conflicts')]
        with self.assertRaisesRegex(ValueError, 'merge conflict'):
            gitbook.publish({})
        api.side_effect = self.draft + [self.current, dict(result='merge'), self.empty]
        with self.assertRaisesRegex(ValueError, 'Could not verify'):
            gitbook.publish({})
