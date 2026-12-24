"""Plan and publish a tested GitHub build. Only the publish step needs GH_TOKEN."""
import argparse
import hashlib
import json
import os
import re
import subprocess
import sys
from dataclasses import dataclass
from pathlib import Path
from tempfile import TemporaryDirectory
from zipfile import ZipFile

from package import ROOT, NAME

REPO = 'gitvish007/azeroth-routes'
OWNER = REPO.split('/')[0]
NUMBER = r'(?:0|[1-9][0-9]*)'
VERSION = rf'{NUMBER}\.{NUMBER}\.{NUMBER}'
SNAPSHOT = re.compile(rf'v({VERSION})-snapshot\.([1-9][0-9]*)')
STABLE = re.compile(rf'v({NUMBER}\.{NUMBER})(?:\.({NUMBER}))?')


def output(*args):
    return subprocess.check_output(args, cwd=ROOT, text=True).strip()


def git(*args):
    return output('git', *args)


def version_tuple(version):
    return tuple(map(int, version.split('.')))


def latest_stable(tags):
    versions = []
    for tag in tags:
        match = STABLE.fullmatch(tag)
        if match:
            versions.append(version_tuple(match[1] + '.' + (match[2] or '0')))
    return max(versions, default=(-1, -1, -1))


def next_snapshot(base, tags):
    """Keep the chosen development line, starting the next patch after a stable."""
    latest = latest_stable(tags)
    major, minor, patch = version_tuple(base)
    if latest >= (major, minor, patch):
        major, minor, patch = latest
        patch += 1
    series = f'{major}.{minor}.{patch}'
    numbers = [int(m[2]) for tag in tags if (m := SNAPSHOT.fullmatch(tag)) and m[1] == series]
    return f'v{series}-snapshot.{max(numbers, default=0) + 1}'


def approved_pair(env):
    if (env.get('GITHUB_EVENT_NAME') != 'workflow_dispatch'
            or env.get('GITHUB_ACTOR') != OWNER or env.get('GITHUB_TRIGGERING_ACTOR') != OWNER
            or env.get('GITHUB_REPOSITORY') != REPO or env.get('GITHUB_REF') != 'refs/heads/main'):
        raise ValueError('A manual run by the repository owner on main is required')
    snapshot = env.get('APPROVED_SNAPSHOT', '')
    match = SNAPSHOT.fullmatch(snapshot)
    if not match or env.get('APPROVED_TAG') != 'v' + match[1]:
        raise ValueError('Enter the exact tested snapshot tag and its matching stable tag')
    return snapshot, 'v' + match[1]


def approval(env):
    if env.get('GITHUB_RUN_ATTEMPT') != '1':
        raise ValueError('A new manual run by the repository owner is required')
    return approved_pair(env)


def changelog(tag):
    """Read only the approved version's section from the dispatch commit."""
    content = (ROOT / 'CHANGELOG.md').read_text(encoding='utf-8')
    sections = re.split(r'^##[ \t]+(.+?)\s*$', content, flags=re.MULTILINE)
    entries = [body.strip() for title, body in zip(sections[1::2], sections[2::2]) if title == tag]
    if len(entries) != 1 or not entries[0]:
        raise ValueError(f'Expected one nonempty "## {tag}" section in CHANGELOG.md')
    return entries[0]


@dataclass(frozen=True)
class Plan:
    tag: str
    commit: str
    snapshot: str = ''  # Present only when promoting an existing snapshot.
    existing: bool = False

    @property
    def asset(self):
        return f'{NAME}-{self.tag}-WoW-3.3.5a.zip'


def plan(env):
    if env.get('GITHUB_REPOSITORY') != REPO or env.get('GITHUB_REF') != 'refs/heads/main':
        raise ValueError('Release jobs must use the main branch of ' + REPO)
    head = git('rev-parse', 'HEAD')
    if head != env.get('GITHUB_SHA'):
        raise ValueError('Checkout does not match the triggering commit')
    tags = git('tag', '--list').splitlines()
    if env.get('GITHUB_EVENT_NAME') == 'push':
        # A rerun must never mint a second version for the same commit.
        existing = [t for t in git('tag', '--points-at', head).splitlines() if SNAPSHOT.fullmatch(t)]
        if existing:
            if len(existing) > 1:
                raise ValueError('Multiple existing snapshots point to this commit')
            return Plan(existing[0], head, existing=True)
        toc = (ROOT / NAME / f'{NAME}.toc').read_text(encoding='utf-8')
        base = re.findall(rf'^## Version: ({VERSION})-dev$', toc, re.MULTILINE)
        if len(base) != 1:
            raise ValueError('Expected a single X.Y.Z-dev version in the source manifest')
        return Plan(next_snapshot(base[0], tags), head)

    snapshot, tag = approval(env)
    if snapshot not in tags or version_tuple(tag[1:]) <= latest_stable(tags):
        raise ValueError('Missing snapshot tag or stable version is not newer than the last release')
    commit = git('rev-parse', '--verify', f'refs/tags/{snapshot}^{{commit}}')
    subprocess.run(['git', 'merge-base', '--is-ancestor', commit, head], cwd=ROOT, check=True)
    return Plan(tag, commit, snapshot)


def build(job, *, output_dir=None):
    # Build the approved tree even if main has moved on since the in-game test.
    with TemporaryDirectory() as tmp:
        source = ROOT
        if job.snapshot:
            source = Path(tmp)
            archive = source / 'source.zip'
            subprocess.run(['git', 'archive', '--format=zip', '-0', '-o', archive,
                            job.commit, NAME, 'tests'], cwd=ROOT, check=True)
            with ZipFile(archive) as tree:
                tree.extractall(source)
        args = [sys.executable, ROOT / 'tools/build.py', '--source-dir', source, '--version', job.tag[1:]]
        if output_dir is not None:
            args.extend(['--output-dir', output_dir])
        subprocess.run(args, cwd=ROOT, check=True)


def release(tag):
    return json.loads(output('gh', 'api', f'repos/{REPO}/releases/tags/{tag}'))


def check_asset(info, tag, prerelease):
    if info['tag_name'] != tag or info['draft'] or info['prerelease'] != prerelease:
        raise ValueError('Unexpected release status for ' + tag)
    for asset in info['assets']:
        if asset['name'] == f'{NAME}-{tag}-WoW-3.3.5a.zip' and asset['state'] == 'uploaded':
            return asset
    raise ValueError('Missing installable ZIP for ' + tag)


def download(tag, path):
    subprocess.run(['gh', 'release', 'download', tag, '--repo', REPO, '--pattern',
                    f'{NAME}-{tag}-WoW-3.3.5a.zip', '--output', path], check=True)


def compare_promotion(job, tested, stable):
    # An existing tag alone does not prove the uploaded, tested ZIP was built from it.
    with ZipFile(tested) as source, ZipFile(stable) as result:
        if sorted(source.namelist()) != sorted(result.namelist()):
            raise ValueError('The stable and snapshot file lists differ')
        for name in source.namelist():
            data = source.read(name)
            if name in (f'{NAME}/{NAME}.toc', f'{NAME}/README.txt'):
                data = data.replace(job.snapshot[1:].encode(), job.tag[1:].encode())
            if data != result.read(name):
                raise ValueError('The tested snapshot differs from the stable build at ' + name)


def publish(job):
    path = ROOT / 'dist' / job.asset
    digest = hashlib.sha256(path.read_bytes()).hexdigest()
    if job.snapshot:
        check_asset(release(job.snapshot), job.snapshot, True)
        with TemporaryDirectory() as tmp:
            tested = Path(tmp) / 'tested.zip'
            download(job.snapshot, tested)
            compare_promotion(job, tested, path)
    if not job.existing:
        if job.snapshot:
            summary = f'Stable build approved from {job.snapshot}.'
            changes = changelog(job.tag)
        else:
            summary = 'Test build for WoW 3.3.5a. Please report issues with the snapshot number.'
            base = git('describe', '--tags', '--abbrev=0', '--always', job.commit + '^')
            changes = git('log', '--no-merges', '--pretty=format:- %s', f'{base}..{job.commit}')
        notes = (f'{summary}\n\nDownload `{job.asset}` and extract it into `Interface/AddOns/`.\n\n'
                 f'## Changes\n\n{changes or "- Build and packaging updates"}\n\n'
                 f'Commit `{job.commit}`\n\nSHA-256 `{digest}`\n')
        flags = ['--latest'] if job.snapshot else ['--prerelease', '--latest=false']
        subprocess.run(['gh', 'release', 'create', job.tag, str(path), '--repo', REPO,
                        '--target', job.commit, '--title', f'Azeroth Routes {job.tag}',
                        '--notes-file', '-', *flags], input=notes, text=True, cwd=ROOT, check=True)
    info = release(job.tag)
    asset = check_asset(info, job.tag, not job.snapshot)
    remote_digest = asset.get('digest')
    if not remote_digest:
        with TemporaryDirectory() as tmp:
            uploaded = Path(tmp) / 'uploaded.zip'
            download(job.tag, uploaded)
            remote_digest = 'sha256:' + hashlib.sha256(uploaded.read_bytes()).hexdigest()
    if asset['size'] != path.stat().st_size or remote_digest != 'sha256:' + digest:
        raise ValueError('Published asset differs from the tested ZIP')
    if job.snapshot and os.environ.get('GITHUB_OUTPUT'):
        with open(os.environ['GITHUB_OUTPUT'], 'a', encoding='utf-8') as out:
            print(f"release_id={int(info['id'])}\nsha256={digest}", file=out)
    print(info['html_url'], asset['browser_download_url'], digest, sep='\n')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('action', choices=('build', 'publish'))
    args = parser.parse_args()
    job = plan(os.environ)
    print(f'{args.action} {job.tag} from {job.commit}', flush=True)
    if args.action == 'build':
        build(job)
    else:
        publish(job)
