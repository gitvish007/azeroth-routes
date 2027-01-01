"""Standalone recovery tests use local ZIPs and simulated GitHub and Core API responses."""
import io
import json
import unittest
from unittest.mock import patch

if __package__:
    from .test_curseforge import NOTES, SNAPSHOT, TAG, archive, publication
else:  # Direct execution and discovery within this directory.
    from test_curseforge import NOTES, SNAPSHOT, TAG, archive, publication
import curseforge as cf
import release


def row(file_id, name, display='Azeroth Routes', **fields):
    return dict(dict(id=file_id, modId=cf.PROJECT, fileName=name, displayName=display,
                     isAvailable=True), **fields)


def page(rows, start=0, total=None):
    return dict(data=rows, pagination=dict(index=start, pageSize=50, resultCount=len(rows),
                                          totalCount=len(rows) if total is None else total))


class RecoveryTest(unittest.TestCase):
    def stub(self, name, **kwargs):
        mocked = patch(name, **kwargs)
        self.addCleanup(mocked.stop)
        return mocked.start()

    def setUp(self):
        self.env = dict(GITHUB_EVENT_NAME='workflow_dispatch', GITHUB_REPOSITORY=release.REPO,
                        GITHUB_REF='refs/heads/main', GITHUB_ACTOR=release.OWNER,
                        GITHUB_TRIGGERING_ACTOR=release.OWNER, GITHUB_RUN_ATTEMPT='1',
                        APPROVED_TAG=TAG, UPLOAD_CURSEFORGE='true')
        self.data = archive(TAG)
        self.stable = publication(TAG, self.data)
        self.stable['assets'][0]['id'] = 17
        self.gh = self.stub('curseforge.github', return_value=self.stable)
        self.core = self.stub('curseforge.files_page', return_value=page([
            row(1, 'AzerothRoutes-v3.15-WoW-3.3.5a.zip')]))
        self.download = self.stub('release.download', side_effect=lambda tag, path: path.write_bytes(self.data))
        self.send = self.stub('curseforge.submit', return_value=123)
        self.report = self.stub('curseforge.report')

    def test_exact_version_matches_display_and_filename(self):
        for name in ['AzerothRoutes-v3.15-WoW-3.3.5a.zip', 'Azeroth Routes v3.15.0 — WoW 3.3.5a',
                     'AzerothRoutes-3.15.0.zip', 'V3.15.zip', '3.15.0', 'WoW • v3.15']:
            with self.subTest(name=name):
                self.assertTrue(cf.matches_version(name, 'v3.15'))
                self.assertTrue(cf.matches_version(name, 'v3.15.0'))
        for name in ['AzerothRoutes-v3.150.zip', 'AzerothRoutes-v3.15.1.zip', 'v3.15.0.1',
                     'v3.15.0-snapshot.1', 'v3.15.0_beta.zip', 'v3.15.0-rc1', 'v3.15.0a']:
            with self.subTest(name=name):
                self.assertFalse(cf.matches_version(name, 'v3.15.0'))
        self.assertFalse(cf.matches_version('AzerothRoutes-v3.15-WoW-3.3.5a.zip', 'v3.3.5'))

    def test_gate_before_access(self):
        for key, value in [('GITHUB_EVENT_NAME', 'push'), ('GITHUB_EVENT_NAME', 'pull_request'),
                           ('GITHUB_REPOSITORY', 'someone/azeroth-routes'), ('GITHUB_REF', 'refs/heads/dev'),
                           ('GITHUB_ACTOR', 'someone'), ('GITHUB_TRIGGERING_ACTOR', 'someone'),
                           ('GITHUB_RUN_ATTEMPT', '2'), ('APPROVED_TAG', SNAPSHOT)]:
            with self.subTest(key=key), self.assertRaises(ValueError):
                cf.recover(dict(self.env, **{key: value}), 'read-key', 'upload-token')
        self.gh.assert_not_called()
        self.core.assert_not_called()
        self.send.assert_not_called()

    def test_only_current_published_stable(self):
        for changes in [dict(tag_name='v3.17.0'), dict(prerelease=True), dict(draft=True),
                        dict(published_at=None), dict(assets=[])]:
            self.gh.return_value = dict(self.stable, **changes)
            with self.subTest(change=changes), self.assertRaises(ValueError):
                cf.recover(self.env, 'key', 'token')
        self.core.assert_not_called()
        self.send.assert_not_called()

    def test_matching_later_page_skips_without_downloading(self):
        rows = [row(i, f'AzerothRoutes-v2.{i}.zip') for i in range(1, 51)]
        self.core.side_effect = [page(rows, total=51),
                                 page([row(51, 'other.zip', 'Azeroth Routes v3.16.0 — WoW 3.3.5a')], 50, 51)]
        cf.recover(self.env, 'key', 'token')
        self.assertEqual([c.args for c in self.core.call_args_list], [('key', 0), ('key', 50)])
        self.assertIn('already public', self.report.call_args.args[1])
        self.download.assert_not_called()
        self.send.assert_not_called()

    def test_failed_or_incomplete_lookup_is_never_permission_to_upload(self):
        item = row(1, 'AzerothRoutes-v3.15.zip')
        cases = [[RuntimeError('lookup failed')], [None], [{}], [page([])], [page([], total=1)],
                 [page([item], start=1)], [page([item], total=10001)],
                 [page([item], total=2), page([item], 1, 2)],
                 [page([item], total=2), page([row(2, 'other.zip')], 1, 3)],
                 [page([dict(item, modId=1)])], [page([dict(item, fileName='')])],
                 [page([row(2, 'AzerothRoutes-v3.16.0.zip', isAvailable=False)])]]
        for case in cases:
            self.core.side_effect = case
            with self.subTest(case=case), self.assertRaises((ValueError, RuntimeError)):
                cf.recover(self.env, 'key', 'token')
        self.download.assert_not_called()
        self.send.assert_not_called()

    def test_missing_credentials_and_unchecked_preview_cannot_post(self):
        with self.assertRaisesRegex(ValueError, 'API_KEY'):
            cf.recover(self.env, '', 'token')
        self.core.assert_not_called()
        with self.assertRaisesRegex(ValueError, 'API_TOKEN'):
            cf.recover(self.env, 'key', '')
        for state in ['false', None]:
            cf.recover(dict(self.env, UPLOAD_CURSEFORGE=state), 'key', '')
            self.assertIn('Check only', self.report.call_args.args[1])
        self.send.assert_not_called()

    def test_recovery_reuses_exact_published_notes_and_zip(self):
        # Downloading the ZIP itself may have changed its download count.
        second = dict(self.stable, assets=[dict(self.stable['assets'][0], download_count=10)])
        self.gh.side_effect = [self.stable, second]
        cf.recover(self.env, 'key', 'author-token')
        self.download.assert_called_once()
        self.send.assert_called_once()
        token, _, body = self.send.call_args.args
        self.assertEqual(token, 'author-token')
        self.assertIn(self.data, body)
        self.assertIn(json.dumps(NOTES).encode(), body)
        self.assertNotIn(SNAPSHOT.encode(), body)

    def test_file_approved_during_download_stops_submission(self):
        self.core.side_effect = [page([row(1, 'AzerothRoutes-v3.15.zip')]),
                                 page([row(2, 'AzerothRoutes-v3.16.0-WoW-3.3.5a.zip')])]
        cf.recover(self.env, 'key', 'token')
        self.download.assert_called_once()
        self.send.assert_not_called()
        self.assertIn('already public', self.report.call_args.args[1])

    def test_bad_checksum_missing_notes_and_replacement_during_download(self):
        for change in [dict(body=''), dict(assets=[dict(self.stable['assets'][0], digest=None)])]:
            self.gh.return_value = dict(self.stable, **change)
            with self.assertRaises(ValueError):
                cf.recover(self.env, 'key', 'token')
        self.gh.side_effect = [self.stable, dict(self.stable, id=987)]
        with self.assertRaisesRegex(ValueError, 'changed'):
            cf.recover(self.env, 'key', 'token')
        self.data = b'altered'
        self.gh.side_effect = [self.stable]
        with self.assertRaisesRegex(ValueError, 'downloaded ZIP'):
            cf.recover(self.env, 'key', 'token')
        self.send.assert_not_called()


class CoreApiTest(unittest.TestCase):
    @patch('http.client.HTTPSConnection')
    def test_fixed_host_and_key_header_only(self, connection):
        client = connection.return_value
        for status in (200, 302, 403, 429, 503):
            response = io.BytesIO(b'{"data":[]}')
            response.status = status
            client.getresponse.return_value = response
            if status == 200:
                self.assertEqual(cf.files_page('test-key', 50), {'data': []})
            else:
                with self.assertRaisesRegex(RuntimeError, 'Upload stopped'):
                    cf.files_page('test-key', 50)
            connection.assert_called_with('api.curseforge.com', timeout=30)
            client.request.assert_called_with('GET', '/v1/mods/1878796/files?index=50&pageSize=50',
                                              headers={'x-api-key': 'test-key', 'Accept': 'application/json'})
            client.close.assert_called()


if __name__ == '__main__':
    unittest.main()
