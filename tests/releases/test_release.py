"""No network access or published tags are needed to test release policy."""
import hashlib
import sys
import unittest
from pathlib import Path
from tempfile import TemporaryDirectory
from unittest.mock import patch
from zipfile import ZipFile

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / 'tools' / 'releases'))
import release

TAG = 'v3.16.0-snapshot.10'
SHA = 'a' * 40
PUSH = dict(GITHUB_EVENT_NAME='push', GITHUB_REPOSITORY=release.REPO,
            GITHUB_REF='refs/heads/main', GITHUB_SHA=SHA)
APPROVED = dict(PUSH, GITHUB_EVENT_NAME='workflow_dispatch', GITHUB_ACTOR=release.OWNER,
                GITHUB_TRIGGERING_ACTOR=release.OWNER, GITHUB_RUN_ATTEMPT='1',
                APPROVED_SNAPSHOT=TAG, APPROVED_TAG='v3.16.0')


class ReleaseTest(unittest.TestCase):
    def test_numbering(self):
        tags = ['v3.15', 'v3.16.0-snapshot.9', 'v3.16.0-snapshot.2', 'unrelated']
        self.assertEqual(release.next_snapshot('3.16.0', tags), TAG)
        self.assertEqual(release.next_snapshot('3.16.0', tags + [TAG]), 'v3.16.0-snapshot.11')
        tags.append('v3.16.0')
        self.assertEqual(release.next_snapshot('3.16.0', tags), 'v3.17.0-snapshot.1')
        self.assertEqual(release.next_snapshot('3.17.0', tags), 'v3.17.0-snapshot.1')
        tags.extend(['v3.16.1-snapshot.8', 'v3.17.0-snapshot.2'])
        self.assertEqual(release.next_snapshot('3.16.0', tags), 'v3.17.0-snapshot.3')

    def test_patch_requires_explicit_next_version_and_does_not_change_minor_cadence(self):
        self.assertEqual(release.latest_stable(['v3.15']), (3, 15, 0))
        self.assertEqual(release.next_snapshot('3.15.0', ['v3.15']), 'v3.16.0-snapshot.1')
        tags = ['v3.15', 'v3.16.0']
        self.assertEqual(release.next_snapshot('3.16.1', tags), 'v3.16.1-snapshot.1')
        for version in ('3.16.2', '3.17.1'):
            with self.assertRaises(ValueError):
                release.next_snapshot(version, tags)
        tags.append('v3.16.1')
        self.assertEqual(release.next_snapshot('3.16.1', tags), 'v3.17.0-snapshot.1')
        self.assertEqual(release.next_snapshot('3.16.0', tags), 'v3.17.0-snapshot.1')
        self.assertEqual(release.next_snapshot('3.16.2', tags), 'v3.16.2-snapshot.1')

    def test_manual_approval_only(self):
        self.assertEqual(release.approval(APPROVED), (TAG, 'v3.16.0'))
        for key, value in [('GITHUB_ACTOR', 'someone'), ('GITHUB_TRIGGERING_ACTOR', 'someone'),
                           ('GITHUB_EVENT_NAME', 'push'), ('GITHUB_RUN_ATTEMPT', '2'),
                           ('APPROVED_SNAPSHOT', TAG + '; echo example'),
                           ('APPROVED_TAG', ''), ('APPROVED_TAG', 'v3.17.0')]:
            with self.subTest(key=key), self.assertRaises(ValueError):
                release.approval(dict(APPROVED, **{key: value}))
        for new in [dict(GITHUB_REF='refs/heads/test'), dict(GITHUB_REPOSITORY='other/repo')]:
            with self.assertRaises(ValueError):
                release.plan(dict(APPROVED, **new))

    @patch('release.git')
    def test_push_and_rerun(self, git):
        git.side_effect = [SHA, 'v3.15\nv3.16.0-snapshot.9', '', SHA, TAG, TAG]
        # Approval-like environment variables can never turn a push into a stable release.
        with patch('pathlib.Path.read_text', return_value='## Version: 3.16.0-dev\n'):
            job = release.plan(dict(APPROVED, GITHUB_EVENT_NAME='push'))
        self.assertEqual(job, release.Plan(TAG, SHA))
        self.assertEqual(release.plan(PUSH), release.Plan(TAG, SHA, existing=True))

    @patch('release.subprocess.run')
    @patch('release.git')
    def test_selects_exact_tested_commit(self, git, run):
        tested = 'b' * 40
        git.side_effect = [SHA, TAG, tested]
        self.assertEqual(release.plan(APPROVED), release.Plan('v3.16.0', tested, TAG))
        self.assertEqual(run.call_args.args[0], ['git', 'merge-base', '--is-ancestor', tested, SHA])
        for tags in ('', TAG + '\nv3.16.0', TAG + '\nv3.16', TAG + '\nv3.17.0'):
            git.side_effect = [SHA, tags]
            with self.assertRaises(ValueError):
                release.plan(APPROVED)

    def test_only_metadata_can_change_during_promotion(self):
        with TemporaryDirectory() as tmp:
            def make(tag, script):
                path = Path(tmp) / (tag + '.zip')
                with ZipFile(path, 'w') as z:
                    z.writestr('AzerothRoutes/AzerothRoutes.toc', '## Version: ' + tag[1:])
                    z.writestr('AzerothRoutes/README.txt', 'Azeroth Routes ' + tag[1:])
                    z.writestr('AzerothRoutes/Map.lua', script)
                return path
            plan = release.Plan('v3.16.0', SHA, TAG)
            tested = make(TAG, 'tested')
            release.compare_promotion(plan, tested, make(plan.tag, 'tested'))
            with self.assertRaises(ValueError):
                release.compare_promotion(plan, tested, make(plan.tag, 'changed'))

    @patch('release.subprocess.run')
    @patch('release.release')
    @patch('release.git', return_value='summary')
    def test_snapshot_publish_and_rerun(self, git, get_release, run):
        job = release.Plan(TAG, SHA)
        asset = dict(name=job.asset, state='uploaded', size=3, browser_download_url='test',
                     digest='sha256:' + hashlib.sha256(b'zip').hexdigest())
        info = dict(tag_name=TAG, prerelease=True, draft=False, assets=[asset], html_url='test')
        get_release.return_value = info
        with TemporaryDirectory() as tmp, patch.object(release, 'ROOT', Path(tmp)), patch('builtins.print'):
            dist = Path(tmp) / 'dist'
            dist.mkdir()
            (dist / job.asset).write_bytes(b'zip')
            release.publish(job)
            cmd = run.call_args.args[0]
            self.assertIn('--prerelease', cmd)
            self.assertIn('--latest=false', cmd)
            self.assertEqual(cmd[cmd.index('--target') + 1], SHA)
            self.assertEqual(cmd[cmd.index('--title') + 1], 'Azeroth Routes ' + TAG)
            release.publish(release.Plan(TAG, SHA, existing=True))
            self.assertEqual(run.call_count, 1)
            asset['digest'] = 'sha256:bad'
            with self.assertRaises(ValueError):
                release.publish(release.Plan(TAG, SHA, existing=True))
            info['prerelease'] = False
            with self.assertRaises(ValueError):
                release.check_asset(info, TAG, True)


if __name__ == '__main__':
    unittest.main()
