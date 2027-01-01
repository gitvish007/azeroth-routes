"""Run release and upload checks without contacting GitHub or CurseForge."""
import base64
import hashlib
import io
import json
import os
import sys
import unittest
from email import policy
from email.parser import BytesParser
from pathlib import Path
from tempfile import TemporaryDirectory
from unittest.mock import patch
from zipfile import ZipFile

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / 'tools' / 'releases'))
import curseforge as cf
import release

SNAPSHOT = 'v3.16.0-snapshot.10'
TAG = 'v3.16.0'
NOTES = '### Maps\n\n- Follow the dotted route to the next boss.'
JOB = release.Plan(TAG, 'a' * 64, SNAPSHOT)


def archive(tag, interface='30300'):
    data = io.BytesIO()
    with ZipFile(data, 'w') as z:
        z.writestr('AzerothRoutes/AzerothRoutes.toc', f'## Interface: {interface}\n## Version: {tag[1:]}\n')
        z.writestr('AzerothRoutes/Map.lua', 'local addon = ...')
    return data.getvalue()


def publication(tag, data, prerelease=False):
    asset = dict(name=release.Plan(tag, '').asset, size=len(data), state='uploaded',
                 digest='sha256:' + hashlib.sha256(data).hexdigest(), browser_download_url='test')
    return dict(id=123, tag_name=tag, prerelease=prerelease, draft=False, assets=[asset],
                published_at='today', html_url='test',
                body=(f'Stable build approved from {SNAPSHOT}.\n\n## Changes\n\n{NOTES}\n\n'
                      f'Commit `{JOB.commit}`\n\nSHA-256 `{hashlib.sha256(data).hexdigest()}`\n'))


class CurseForgeTest(unittest.TestCase):
    def setUp(self):
        temp = TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name)
        self.stub('release.compose', return_value=NOTES)
        self.stub('release.ROOT', self.root)
        self.stub('sys.stdout', io.StringIO())
        self.data = archive(TAG)
        self.info = publication(TAG, self.data)
        self.env = dict(GITHUB_EVENT_NAME='workflow_dispatch', GITHUB_REPOSITORY=release.REPO,
                        GITHUB_REF='refs/heads/main', GITHUB_ACTOR=release.OWNER,
                        GITHUB_TRIGGERING_ACTOR=release.OWNER, GITHUB_RUN_ATTEMPT='1',
                        GITHUB_RUN_ID='4', UPLOAD_CURSEFORGE='true', APPROVED_SNAPSHOT=SNAPSHOT,
                        APPROVED_TAG=TAG, STABLE_RELEASE_ID='123',
                        STABLE_SHA256=hashlib.sha256(self.data).hexdigest())

    def stub(self, *args, **kwargs):
        stub = patch(*args, **kwargs)
        self.addCleanup(stub.stop)
        return stub.start()

    def test_record_only_after_verified_stable_and_preserve_history(self):
        self.stub('release.git', side_effect=lambda *args: 'head' if args[-1] == 'HEAD' else 'old-blob')
        read = self.stub('release.output')
        write = self.stub('release.subprocess.run')
        env = dict(self.env, GITHUB_SHA='head', UPLOAD_CURSEFORGE='false')
        old = '# Changelog\n\n## v3.15\n\nEarlier changes.\n'
        current = dict(sha='old-blob', content=base64.b64encode(old.encode()).decode())
        read.side_effect = [json.dumps(self.info), json.dumps(current)]
        release.record_changelog(env)
        write.assert_called_once()
        payload = json.loads(write.call_args.kwargs['input'])
        self.assertEqual(payload['sha'], 'old-blob')
        self.assertEqual(payload['branch'], 'main')
        self.assertIn(f'repos/{release.REPO}/contents/CHANGELOG.md', write.call_args.args[0])
        self.assertEqual(base64.b64decode(payload['content']).decode(),
                         f'# Changelog\n\n## {TAG}\n\n{NOTES}\n\n## v3.15\n\nEarlier changes.\n')
        read.side_effect = [json.dumps(self.info), json.dumps(dict(payload, sha='recorded'))]
        release.record_changelog(env)
        read.side_effect = [json.dumps(self.info), json.dumps(dict(current, sha='another-edit'))]
        with self.assertRaisesRegex(ValueError, 'CHANGELOG.md changed'):
            release.record_changelog(env)
        for changes in (dict(draft=True), dict(prerelease=True), dict(body='different'), dict(id=999)):
            read.side_effect = [json.dumps(dict(self.info, **changes))]
            with self.assertRaises(ValueError):
                release.record_changelog(env)
        write.assert_called_once()

    def test_stable_publish_uses_changelog_and_exports_verified_asset(self):
        dist = self.root / 'dist'
        dist.mkdir()
        (dist / JOB.asset).write_bytes(self.data)
        output = self.root / 'outputs'
        self.stub('release.release', side_effect=[publication(SNAPSHOT, archive(SNAPSHOT), True), self.info])
        self.stub('release.download', side_effect=lambda tag, path: path.write_bytes(archive(tag)))
        command = self.stub('release.subprocess.run')
        with patch.dict(os.environ, GITHUB_OUTPUT=str(output)):
            release.publish(JOB)
        notes = command.call_args.kwargs['input']
        self.assertIn(NOTES, notes)
        self.assertNotIn('Earlier changes.', notes)
        release.verified_stable(self.env, dict(self.info, body=notes))
        self.assertIn('--latest', command.call_args.args[0])
        self.assertEqual(output.read_text().splitlines(), ['release_id=123', 'sha256=' + self.env['STABLE_SHA256']])

    def test_preview_only_reads_github_and_builds_in_temporary_storage(self):
        tested = archive(SNAPSHOT)
        metadata = json.dumps(publication(SNAPSHOT, tested, True)).encode()
        read = self.stub('urllib.request.urlopen', side_effect=[io.BytesIO(metadata), io.BytesIO(tested)])
        self.stub('release.git', return_value=JOB.commit)
        build = self.stub('release.build', side_effect=lambda job, output_dir:
                          (output_dir / job.asset).write_bytes(self.data))
        publish = self.stub('release.publish')
        send = self.stub('http.client.HTTPSConnection')
        cf.dry_run(SNAPSHOT)
        self.assertEqual(build.call_args.args[0], JOB)
        self.assertFalse(build.call_args.kwargs['output_dir'].exists())
        self.assertEqual(read.call_count, 2)
        for call in read.call_args_list:
            self.assertTrue(call.args[0].startswith(('https://api.github.com/', 'https://github.com/')))
        send.assert_not_called()
        publish.assert_not_called()

    def test_opt_in_and_owner_required_before_download(self):
        read = self.stub('curseforge.github')
        send = self.stub('curseforge.submit')
        for key, value in [('UPLOAD_CURSEFORGE', 'false'), ('UPLOAD_CURSEFORGE', None),
                           ('GITHUB_EVENT_NAME', 'push'), ('GITHUB_ACTOR', 'someone'),
                           ('GITHUB_TRIGGERING_ACTOR', 'someone'), ('GITHUB_REF', 'refs/heads/other'),
                           ('GITHUB_REPOSITORY', 'another/repo'), ('APPROVED_TAG', SNAPSHOT)]:
            with self.subTest(key=key), self.assertRaises(ValueError):
                cf.upload(dict(self.env, **{key: value}), 'test')
        with self.assertRaisesRegex(ValueError, 'CURSEFORGE_API_TOKEN'):
            cf.upload(self.env, '')
        read.assert_not_called()
        send.assert_not_called()

    def test_latest_verified_stable_only(self):
        read = self.stub('curseforge.github')
        download = self.stub('release.download', side_effect=lambda tag, path: path.write_bytes(self.data))
        send = self.stub('curseforge.submit')
        for change in [dict(prerelease=True), dict(draft=True), dict(tag_name='v3.17.0'),
                       dict(id=456), dict(published_at=None), dict(assets=[]), dict(body='different')]:
            read.return_value = dict(self.info, **change)
            with self.subTest(change=change), self.assertRaises(ValueError):
                cf.upload(self.env, 'test')
        download.assert_not_called()
        read.return_value = self.info
        self.data = b'?' + self.data[1:]
        with self.assertRaisesRegex(ValueError, 'downloaded ZIP'):
            cf.upload(self.env, 'test')
        send.assert_not_called()

    def test_only_retry_failed_job_without_prior_success(self):
        read = self.stub('curseforge.github')
        env = dict(self.env, GITHUB_RUN_ATTEMPT='3')
        failed = {'jobs': [dict(name=cf.JOB_NAME, conclusion='failure')]}
        read.side_effect = [failed, failed]
        cf.check_retry(env)
        self.assertEqual(read.call_count, 2)
        for state in ['success', 'skipped', 'cancelled', None]:
            read.side_effect = [{'jobs': [dict(name=cf.JOB_NAME, conclusion=state)]}, failed]
            with self.subTest(state=state), self.assertRaises(ValueError):
                cf.check_retry(env)
        sent = dict(name=cf.UPLOAD_STEP, conclusion='success')
        read.side_effect = [failed, {'jobs': [dict(name=cf.JOB_NAME, conclusion='failure', steps=[sent])]}]
        with self.assertRaises(ValueError):
            cf.check_retry(env)

    def test_metadata_rejects_other_builds(self):
        for tag, data in [(TAG, archive(TAG, '30400')), (TAG, archive(SNAPSHOT)), (SNAPSHOT, archive(SNAPSHOT))]:
            with self.assertRaises(ValueError):
                cf.prepare(tag, data, NOTES)

    def test_upload_sends_exact_bytes_and_one_markdown_section(self):
        self.stub('curseforge.github', return_value=self.info)
        self.stub('release.download', side_effect=lambda tag, path: path.write_bytes(self.data))
        connection = self.stub('http.client.HTTPSConnection')
        client = connection.return_value
        response = io.BytesIO(b'{"id": 42}')
        response.status = 200
        client.getresponse.return_value = response
        summary = self.root / 'summary'
        cf.upload(dict(self.env, GITHUB_STEP_SUMMARY=str(summary)), 'test-secret')
        self.assertIn('file 42', summary.read_text())
        connection.assert_called_once_with('wow.curseforge.com', timeout=180)
        client.request.assert_called_once()
        method, path, body, headers = client.request.call_args.args
        self.assertEqual((method, path), ('POST', '/api/projects/1878796/upload-file'))
        self.assertEqual(headers['X-Api-Token'], 'test-secret')
        self.assertNotIn(b'test-secret', body)
        message = BytesParser(policy=policy.default).parsebytes(
            ('Content-Type: ' + headers['Content-Type'] + '\r\n\r\n').encode() + body)
        fields = {part.get_param('name', header='content-disposition'): part for part in message.iter_parts()}
        self.assertEqual(fields['file'].get_filename(), JOB.asset)
        self.assertEqual(fields['file'].get_payload(decode=True), self.data)
        metadata = json.loads(fields['metadata'].get_payload(decode=True))
        self.assertEqual(metadata, dict(changelog=NOTES, changelogType='markdown', releaseType='release',
                                        displayName='Azeroth Routes v3.16.0 — WoW 3.3.5a',
                                        gameVersionNames=['3.3.5']))

    def test_no_retry_or_redirect_after_uncertain_post(self):
        client = self.stub('http.client.HTTPSConnection').return_value
        for status, data in [(302, b''), (503, b'private info'), (200, b'invalid'), (200, b'{"id":false}')]:
            client.reset_mock()
            response = io.BytesIO(data)
            response.status = status
            client.getresponse.return_value = response
            with self.assertRaisesRegex(RuntimeError, 'author dashboard'):
                cf.submit('test-secret', 'multipart/form-data', b'payload')
            client.request.assert_called_once()
            client.close.assert_called_once()
        client.reset_mock()
        client.getresponse.side_effect = TimeoutError()
        with self.assertRaisesRegex(RuntimeError, 'outcome unknown'):
            cf.submit('test-secret', 'multipart/form-data', b'payload')
        client.request.assert_called_once()


if __name__ == '__main__':
    unittest.main()
