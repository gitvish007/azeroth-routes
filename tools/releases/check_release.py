"""Read-only checks for the latest published stable release and its documentation."""
import argparse
import os
import re

import curseforge
import gitbook
import release


def check_github():
    info = curseforge.github('releases/latest')
    tag = info['tag_name']
    body = (info.get('body') or '').replace('\r\n', '\n')
    approval = re.match(r'Stable build approved from (\S+)\.\n', body)
    match = release.SNAPSHOT.fullmatch(approval[1]) if approval else None
    if not info.get('published_at') or not match or tag != 'v' + match[1]:
        raise ValueError('Expected a published stable release with a matching approved snapshot')
    snapshot = match[0]
    asset = release.check_asset(info, tag, False)
    changes, digest = curseforge.published_metadata(info, asset)
    expected, introduced, _ = release.player_notes(snapshot)
    commit = release.git('rev-parse', f'refs/tags/{tag}^{{commit}}')
    if (commit != release.git('rev-parse', f'refs/tags/{snapshot}^{{commit}}')
            or f'\n\nCommit `{commit}`\n' not in body or changes != expected):
        raise ValueError(f'The published commit or player notes differ from {snapshot}')
    if f"]({asset['browser_download_url']})" not in release.release_links(tag):
        raise ValueError(f'Unexpected ZIP link for {tag}')
    curseforge.download_stable(tag, asset, digest)

    history = (release.ROOT / 'CHANGELOG.md').read_text(encoding='utf-8')
    if release.prepend_changelog(history, tag, changes) != history:
        raise ValueError(f'CHANGELOG.md is missing {tag}')
    if introduced:
        registry = (release.ROOT / 'Features.md').read_text(encoding='utf-8')
        if release.stamp(registry, tag, introduced) != registry:
            raise ValueError(f'Features.md is missing introduction versions for {tag}')
    readme = (release.ROOT / 'README.md').read_text(encoding='utf-8')
    preview = release.update_readme(readme, tag, changes)
    # Highlights may be hand-edited. Check the heading and links, then render in memory.
    block = readme.partition('<!-- stable-release:start -->')[2].partition('<!-- stable-release:end -->')[0]
    if (f'## Latest stable release · {tag}' not in block.splitlines()
            or release.release_links(tag) not in block
            or release.update_readme(preview, tag, changes) != preview):
        raise ValueError(f'Check the stable release section of README.md for {tag}')
    return tag


def check_gitbook(tag):
    if not re.fullmatch('v' + release.VERSION, tag):
        raise ValueError('Missing or invalid stable tag from the GitHub check')
    space = gitbook.api('')
    permissions = space.get('permissions') or {}
    if space['id'] != gitbook.SPACE or space['title'] != 'Azeroth Routes':
        raise ValueError('Expected the Azeroth Routes GitBook space')
    if not all(permissions.get(key) is True for key in ('edit', 'merge')):
        raise ValueError('Check GitBook edit and merge permissions')
    if not gitbook.find_page(tag):
        raise ValueError(f'Missing GitBook release page for {tag}')
    gitbook.check_pending(tag)


def main(env):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('service', choices=('github', 'gitbook', 'preview'))
    args = parser.parse_args()
    release.require_owner(env)
    if env.get('RELEASE_DRY_RUN') != 'true' or release.git('rev-parse', 'HEAD') != env['GITHUB_SHA']:
        raise ValueError('Expected a dry run at the triggering commit')
    if args.service == 'preview':
        curseforge.report(env, release.preview_notes(env.get('PREVIEW_SNAPSHOT', '')))
    elif args.service == 'github':
        tag = check_github()
        with open(env['GITHUB_OUTPUT'], 'a', encoding='utf-8') as output:
            print(f'tag={tag}', file=output)
        curseforge.report(env, f'**Dry run · {tag}** — Verified the ZIP checksum, snapshot, notes, '
                               'changelog and README. Publishing is disabled.')
    else:
        tag = env.get('STABLE_TAG', '')
        check_gitbook(tag)
        curseforge.report(env, f'**GitBook · {tag}** — Verified edit and merge permissions, the existing '
                               'page, its links and pending requests using GET only.')


if __name__ == '__main__':
    main(os.environ)
