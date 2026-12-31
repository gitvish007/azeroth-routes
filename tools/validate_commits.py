"""Check a proposed message, the PR squash result, or the actual commits on main."""
import argparse
import json
import os
import re
import subprocess
from pathlib import Path

from contributions import VERSION, group_changes, parse_message, parse_registry, validate_changes

# These three maintenance commits between v3.16.0 and the registry rollout have
# no player changes. Keep the exception bounded to the original Git objects.
LEGACY_MAINTENANCE = {
    '9f81ad9a5387dd4b187a72e438c0bbfd829143f6f3aa6492555115a1eda46cfc',
    'f6c91dcad4da2bb4e9c25365d649b1c7091a08f3bcdbe1dd2d97f65c321fa1e4',
    '2f4fa80e6796ee11a80244b6517b272e35ffa92c83cdee3992249a7e342a5cc8',
}


def git(root, *args):
    return subprocess.check_output(['git', *args], cwd=root, text=True).rstrip('\n')


def registry_at(root, ref):
    if not git(root, 'ls-tree', ref, '--', 'Features.md'):
        return {}
    return parse_registry(git(root, 'show', f'{ref}:Features.md'))


def changed_paths(root, base, target=None):
    refs = [base, target] if target else [base]
    paths = git(root, 'diff', '--no-renames', '--name-only', '-z', *refs).split('\0')[:-1]
    if any(path.split('/', 1)[0] == 'changes' for path in paths):
        # Only the complete, already published archive can leave the working tree.
        original = git(root, 'ls-tree', base, '--', 'changes')
        if target:
            remaining = git(root, 'ls-tree', target, '--', 'changes')
        else:
            folder = root / 'changes'
            remaining = folder.is_file() or any(p.is_file() for p in folder.rglob('*'))
        if remaining or not original or original != git(root, 'ls-tree', 'refs/tags/v3.16.0', '--', 'changes'):
            raise ValueError('Keep historical notes in the v3.16.0 tag and describe new changes in the commit message')
    return paths


def check(message, before, after, paths):
    if 'CHANGELOG.md' in paths:
        raise ValueError('Only the verified stable release workflow updates CHANGELOG.md')
    entries = parse_message(message)
    if not before:
        # The first registry imports shipped features. New features still need feat.
        before = {k: row for k, row in after.items() if row[1] != 'Unreleased'}
    if not after:
        raise ValueError('Missing Features.md')
    validate_changes(entries, before, after)
    return entries


def history(root, previous, tested, pending=None):
    """Validate the first-parent history and retain each revision for the preview."""
    rows = git(root, 'rev-list', '--first-parent', '--reverse', '--parents',
               f'{previous}..{tested}').splitlines()
    published = before = registry_at(root, previous)
    retired = {}
    revisions = []
    for row in rows:
        parents = row.split()
        commit = parents[0]
        if commit in LEGACY_MAINTENANCE:
            continue
        if len(parents) != 2:
            raise ValueError(f'{commit[:10]}: squash the PR into one contribution')
        paths = changed_paths(root, parents[1], commit)
        after = registry_at(root, commit) if 'Features.md' in paths else before
        message = git(root, 'show', '-s', '--format=%B', commit)
        # Verified documentation writes may occur after the previous release
        # tag. Never exempt a mixed commit or an ordinary pull request.
        generated = re.fullmatch(
            rf'docs\(release\): Record ({VERSION}) in (CHANGELOG\.md|Features\.md|README\.md)', message)
        if generated and paths == [generated[2]] and generated[1] == previous.rsplit('/', 1)[-1]:
            if paths == ['Features.md']:
                if before.keys() != after.keys() or any(
                        before[k] != after[k] and (published.get(k, (None, None))[1] != 'Unreleased'
                        or before[k][1] != 'Unreleased'
                        or after[k] != (before[k][0], generated[1])) for k in before):
                    raise ValueError('Unexpected feature change in the release documentation commit')
            before = after
            continue
        try:
            entries = check(message, before, after, paths)
            for kind, topic, description in entries:
                if kind == 'remove':
                    retired[topic] = before[topic][1]
                if kind == 'revert' and topic in retired and retired.pop(topic) != after[topic][1]:
                    raise ValueError(f'Restore the original introduction version for {topic}')
                revisions.append((commit, kind, topic, description))
        except ValueError as error:
            raise ValueError(f'{commit[:10]}: {error}') from error
        before = after
    if pending:
        entries, after = pending
        for kind, topic, _ in entries:
            if kind == 'revert' and topic in retired and retired[topic] != after[topic][1]:
                raise ValueError(f'Restore the original introduction version for {topic}')
        group_changes([row[1:] for row in revisions] + entries)
    return len(rows), revisions


def proposed(root, message, base='HEAD', merged=False):
    before = registry_at(root, base)
    if merged:
        after = registry_at(root, 'HEAD')
    else:
        after = parse_registry((root / 'Features.md').read_text(encoding='utf-8'))
    paths = changed_paths(root, base, 'HEAD' if merged else None)
    entries = check(message, before, after, paths)
    if merged or any(kind == 'revert' for kind, _, _ in entries):
        history(root, latest_tag(root, base), base, pending=(entries, after))
    return entries


def latest_tag(root, ref):
    tags = git(root, 'tag', '--merged', ref, '--sort=-version:refname').splitlines()
    for tag in tags:
        if re.fullmatch(VERSION, tag):
            return 'refs/tags/' + tag
    raise ValueError('Fetch the full Git history and stable tags before checking contributions')


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    choices = parser.add_mutually_exclusive_group(required=True)
    choices.add_argument('message', nargs='?')
    choices.add_argument('--file', type=Path)
    choices.add_argument('--pr', action='store_true')
    choices.add_argument('--main', action='store_true')
    args = parser.parse_args()
    root = Path.cwd()
    if args.main:
        _, revisions = history(root, latest_tag(root, 'HEAD'), 'HEAD')
        entries = group_changes([row[1:] for row in revisions])
    elif args.pr:
        # Read the event as data. Never interpolate a fork's title into shell code.
        event = json.loads(Path(os.environ['GITHUB_EVENT_PATH']).read_text(encoding='utf-8'))
        pr = event['pull_request']
        base = git(root, 'rev-parse', 'HEAD^1')
        if base != pr['base']['sha'] or git(root, 'rev-parse', 'HEAD^2') != pr['head']['sha']:
            raise ValueError('Checkout does not match the PR merge. Refresh the pull request.')
        entries = proposed(root, pr['title'] + '\n\n' + (pr['body'] or ''), base, merged=True)
    else:
        entries = proposed(root, args.file.read_text(encoding='utf-8') if args.file else args.message)
    print(f'Validated {len(entries)} player-facing changes.')
    for kind, topic, description in entries:
        print(f'- {kind}({topic}): {description}')


if __name__ == '__main__':
    try:
        main()
    except (ValueError, FileNotFoundError) as error:
        raise SystemExit(f'{error}\nSee CONTRIBUTING.md and Features.md.')
