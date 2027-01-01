"""Build and publish tested GitHub releases and record their player-facing changes."""
import argparse
import base64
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

from contributions import group_changes
from features import stamp
from package import ROOT, NAME
from validate_commits import history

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


def stable_tags(tags):
    for tag in tags:
        match = STABLE.fullmatch(tag)
        if match:
            yield version_tuple(match[1] + '.' + (match[2] or '0')), tag


def latest_stable(tags):
    return max((version for version, _ in stable_tags(tags)), default=(-1, -1, -1))


def next_snapshot(base, tags):
    """Advance to the next minor after a stable. A patch needs an explicit dev version."""
    latest = latest_stable(tags)
    major, minor, patch = version_tuple(base)
    if latest >= (major, minor, patch):
        major, minor, patch = latest[0], latest[1] + 1, 0
    elif patch and (major, minor, patch) != (latest[0], latest[1], latest[2] + 1):
        raise ValueError('A regression fix must use the next patch of the current stable release')
    series = f'{major}.{minor}.{patch}'
    numbers = [int(m[2]) for tag in tags if (m := SNAPSHOT.fullmatch(tag)) and m[1] == series]
    return f'v{series}-snapshot.{max(numbers, default=0) + 1}'


def require_owner(env):
    if (env.get('GITHUB_EVENT_NAME') != 'workflow_dispatch'
            or env.get('GITHUB_ACTOR') != OWNER or env.get('GITHUB_TRIGGERING_ACTOR') != OWNER
            or env.get('GITHUB_REPOSITORY') != REPO or env.get('GITHUB_REF') != 'refs/heads/main'):
        raise ValueError('A manual run by the repository owner on main is required')


def approved_pair(env):
    require_owner(env)
    if env.get('RELEASE_DRY_RUN', 'false') != 'false':
        raise ValueError('Turn off dry run to approve a stable release')
    snapshot = env.get('APPROVED_SNAPSHOT', '')
    match = SNAPSHOT.fullmatch(snapshot)
    if not match or env.get('APPROVED_TAG') != 'v' + match[1]:
        raise ValueError('Enter the exact tested snapshot tag and its matching stable tag')
    return snapshot, 'v' + match[1]


def approval(env):
    if env.get('GITHUB_RUN_ATTEMPT') != '1':
        raise ValueError('A new manual run by the repository owner is required')
    return approved_pair(env)


def release_range(snapshot):
    """Resolve the approved tree, never the tip of main."""
    match = SNAPSHOT.fullmatch(snapshot)
    if not match:
        raise ValueError('Expected a numbered snapshot tag')
    version = version_tuple(match[1])
    candidates = [entry for entry in stable_tags(git('tag', '--list').splitlines()) if entry[0] < version]
    if not candidates:
        raise ValueError('Fetch the previous stable tag and full history to compose release notes')
    previous = 'refs/tags/' + max(candidates)[1]
    tested = 'refs/tags/' + snapshot
    subprocess.run(['git', 'merge-base', '--is-ancestor', previous, tested], cwd=ROOT, check=True)
    return previous, tested


def legacy_notes(previous, tested):
    """Preserve the exact v3.16.0 release, even if local notes have changed."""
    files = git('diff', '--no-renames', '--diff-filter=A', '--name-only', previous, tested,
                '--', 'changes/notes/*.md').splitlines()
    # Snapshots 1–11 predate the baseline. Use its published copy even when
    # the current checkout no longer contains the historical Markdown files.
    baseline = 'changes/v3.16.0.md'
    entries = []
    if git('ls-tree', tested, '--', baseline):
        entries.append(git('show', f'{tested}:{baseline}'))
    elif git('tag', '--list', 'v3.16.0'):
        entries.append(git('show', f'refs/tags/v3.16.0:{baseline}'))
    entries.extend(git('show', f'{tested}:{path}') for path in files)
    if not entries or any(not note or re.search(r'^#{1,2}\s', note, re.MULTILINE) for note in entries):
        raise ValueError('Provide nonempty player notes with no top-level or release headings')
    return '\n\n'.join(dict.fromkeys(entries))


SECTIONS = {'feat': 'New features', 'improve': 'Enhancements', 'fix': 'Bug fixes',
            'perf': 'Performance', 'remove': 'Removed features'}


def render_changes(selected):
    sections = []
    for kind, heading in SECTIONS.items():
        bullets = ['- ' + text for category, _, text in selected if category == kind]
        if bullets:
            sections.append(f'### {heading}\n\n' + '\n'.join(bullets))
    return '\n\n'.join(sections)


def revision_summary(previous, tested, count, revisions, selected):
    snapshot = tested.split('/')[-1]
    changesets = len({row[0] for row in revisions})
    summary = (f'From {previous.split("/")[-1]} through {snapshot} · {count} commits · '
               f'{count - changesets} maintenance · {len(selected)} final entries')
    if not revisions:
        return summary
    # A push can include several commits. Label each with the first snapshot
    # that contained it, staying on the approved first-parent history.
    series = snapshot.split('-snapshot.')[0]
    tagged = git('log', '--first-parent', '--format=%H|%D',
                 f'--decorate-refs=refs/tags/{series}-snapshot.*', f'{previous}..{tested}')
    labels, label = {}, snapshot
    for line in tagged.splitlines():
        commit, _, decorations = line.partition('|')
        tag = decorations.removeprefix('tag: ')
        if SNAPSHOT.fullmatch(tag):
            label = tag
        labels[commit] = label
    lines, seen, cancelled = [], set(), set()
    for commit, kind, topic, text in reversed(revisions):
        if kind == 'revert':
            cancelled.add(topic)
        status = 'cancelled' if topic in cancelled else 'superseded' if topic in seen else 'selected'
        seen.add(topic)
        lines.append(f'- {labels[commit]} · `{commit[:10]}` {status} · {kind}({topic}) · {text}')
    return (summary + '\n\n<details><summary>Review revisions</summary>\n\n'
            + '\n'.join(reversed(lines)) + '\n\n</details>')


def player_notes(snapshot, preview=False):
    previous, tested = release_range(snapshot)
    if snapshot.startswith('v3.16.0-snapshot.'):
        return legacy_notes(previous, tested), set(), 'Historical notes from the tested v3.16.0 tree.'
    count, revisions = history(ROOT, previous, tested)
    selected = group_changes([row[1:] for row in revisions])
    changes = render_changes(selected)
    if not changes and not preview:
        raise ValueError('No player changes to publish. Maintenance-only snapshots are allowed.')
    introduced = {topic for kind, topic, _ in selected if kind == 'feat'}
    summary = revision_summary(previous, tested, count, revisions, selected) if preview else ''
    return changes, introduced, summary


def compose(snapshot):
    return player_notes(snapshot)[0]


def preview_notes(snapshot):
    changes, introduced, summary = player_notes(snapshot, preview=True)
    return (f'## Preview · {snapshot}\n\n{summary}\n\n'
            f'New feature IDs to stamp: {", ".join(sorted(introduced)) or "none"}\n\n'
            + (changes or 'No player changes. Stable publication would be blocked.'))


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
        args = [sys.executable, Path(__file__).with_name('build.py'), '--source-dir', source, '--version', job.tag[1:]]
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


def verified_stable(env, info):
    """Bind follow-up work to the exact verified release from the approved run."""
    snapshot, tag = approved_pair(env)
    asset = check_asset(info, tag, False)
    changes = compose(snapshot)
    body = (info.get('body') or '').replace('\r\n', '\n')
    if (str(info['id']) != env['STABLE_RELEASE_ID'] or not info.get('published_at')
            or f'Stable build approved from {snapshot}.' not in body
            or f'## Changes\n\n{changes}\n\nCommit ' not in body
            or f"SHA-256 `{env['STABLE_SHA256']}`" not in body):
        raise ValueError('The latest release no longer matches the approved GitHub publication')
    return asset, changes


def published_notes(env):
    """Recheck the approved release before each documentation job, including retries."""
    _, tag = approved_pair(env)
    if git('rev-parse', 'HEAD') != env['GITHUB_SHA']:
        raise ValueError('Expected the approved workflow commit')
    info = json.loads(output('gh', 'api', f'repos/{REPO}/releases/latest'))
    _, changes = verified_stable(env, info)
    return tag, changes


def record_file(filename, tag, changes, render):
    """Use the current blob as a write guard. A retry may find a completed edit."""
    path = f'repos/{REPO}/contents/{filename}'
    current = json.loads(output('gh', 'api', path + '?ref=main'))
    text = base64.b64decode(current['content']).decode('utf-8')
    updated = render(text, tag, changes)
    if updated == text:
        print(f'{tag} already recorded in {filename}')
        return
    if current['sha'] != git('rev-parse', 'HEAD:' + filename):
        raise ValueError(f'{filename} changed during publication. Review it before updating.')
    payload = dict(branch='main', message=f'docs(release): Record {tag} in {filename}', sha=current['sha'],
                   content=base64.b64encode(updated.encode('utf-8')).decode('ascii'))
    subprocess.run(['gh', 'api', '--method', 'PUT', path, '--input', '-', '--silent'],
                   input=json.dumps(payload), cwd=ROOT, text=True, check=True)


def prepend_changelog(text, tag, changes):
    heading = '# Changelog\n\n'
    entry = f'## {tag}\n\n{changes}\n\n'
    if text.startswith(heading + entry):
        return text
    if not text.startswith(heading) or f'## {tag}' in text.splitlines():
        raise ValueError('CHANGELOG.md changed or contains conflicting notes. Review it before updating.')
    return heading + entry + text[len(heading):]


def record_changelog(env):
    tag, changes = published_notes(env)
    record_file('CHANGELOG.md', tag, changes, prepend_changelog)


def record_features(env):
    tag, changes = published_notes(env)
    notes, introduced, _ = player_notes(env['APPROVED_SNAPSHOT'])
    if notes != changes:
        raise ValueError('The approved feature list no longer matches the release')
    if introduced:
        record_file('Features.md', tag, introduced, stamp)


def release_links(tag):
    releases = f'https://github.com/{REPO}/releases'
    asset = f'{NAME}-{tag}-WoW-3.3.5a.zip'
    return (f'[Download {tag} for WoW 3.3.5a]({releases}/download/{tag}/{asset})'
            f' · [Full release notes]({releases}/tag/{tag})')


def update_readme(text, tag, changes):
    start, end = '<!-- stable-release:start -->', '<!-- stable-release:end -->'
    if text.count(start) != 1 or text.count(end) != 1 or text.index(start) >= text.index(end):
        raise ValueError('Expected one stable release section in README.md')
    before, _, rest = text.partition(start)
    _, _, after = rest.partition(end)
    # Keep the introduction short. Never cut a paragraph or a list in half.
    highlights = []
    for paragraph in changes.split('\n\n'):
        if paragraph.startswith('#'):
            continue
        if tag != 'v3.16.0' and paragraph.startswith('- '):
            for line in paragraph.splitlines():
                if len(highlights) == 3 or len('\n\n'.join(highlights + [line])) > 800:
                    break
                highlights.append(line)
            continue
        if len(highlights) == 3 or len('\n\n'.join(highlights + [paragraph])) > 800:
            break
        highlights.append(paragraph)
    block = '\n\n'.join([f'## Latest stable release · {tag}', release_links(tag), *highlights])
    return f'{before}{start}\n\n{block}\n\n{end}{after}'


def record_readme(env):
    tag, changes = published_notes(env)
    record_file('README.md', tag, changes, update_readme)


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
            changes = compose(job.snapshot)
        else:
            summary = ('Test build for WoW 3.3.5a. Send snapshot-only feedback to the tester or PR '
                       'with the build number. For a stable bug retest, reply on the original issue.')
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
    parser.add_argument('action', choices=('build', 'publish', 'notes', 'preview', 'record', 'readme', 'features'))
    parser.add_argument('snapshot', nargs='?')
    args = parser.parse_args()
    if args.action in ('notes', 'preview'):
        render = preview_notes if args.action == 'preview' else compose
        print(render(args.snapshot or ''))
        sys.exit(0)
    if args.snapshot:
        parser.error('Only notes and preview accept a snapshot argument')
    if args.action == 'features':
        record_features(os.environ)
        sys.exit(0)
    if args.action == 'record':
        record_changelog(os.environ)
        sys.exit(0)
    if args.action == 'readme':
        record_readme(os.environ)
        sys.exit(0)
    job = plan(os.environ)
    print(f'{args.action} {job.tag} from {job.commit}', flush=True)
    if args.action == 'build':
        build(job)
    else:
        publish(job)
