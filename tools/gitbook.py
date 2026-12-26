"""Add one page per verified stable release to the Azeroth Routes player guide."""
import http.client
import json
import os

import release


SPACE = 'LNbvp2ZLa3avalPD1Woh'
PARENT = '7LPyj1k9FBUlteaDE13Z'  # Release notes


def api(path, data=None):
    if data is not None and os.environ.get('RELEASE_DRY_RUN', 'false') != 'false':
        raise ValueError('GitBook writes are disabled during a dry run')
    token = os.environ.get('GITBOOK_API_TOKEN')
    if not token or not token.isascii() or not token.isprintable() or token != token.strip():
        raise ValueError('Set the GITBOOK_API_TOKEN Actions secret and retry the GitBook job.')
    connection = http.client.HTTPSConnection('api.gitbook.com', timeout=30)
    try:
        body = json.dumps(data) if data is not None else None
        endpoint = f'/v1/spaces/{SPACE}' + ('/' + path if path else '')
        connection.request('POST' if body else 'GET', endpoint, body,
                           {'Authorization': 'Bearer ' + token, 'Content-Type': 'application/json'})
        response = connection.getresponse()
        if response.status not in (200, 201):
            raise RuntimeError(f'GitBook returned HTTP {response.status} for {path}')
        return json.load(response)
    finally:
        connection.close()


def find_page(tag, prefix=''):
    pages = api(prefix + 'content/pages')['pages']
    parent = next((p for p in pages if p['id'] == PARENT), None)
    if not parent or parent['path'] != 'release-notes':
        raise ValueError('Check the Release notes page in the Azeroth Routes GitBook space')
    slug = tag.replace('.', '-')
    matches = [p for p in parent['pages'] if p['slug'] == slug or p['title'] == tag]
    if not matches:
        return None
    page = matches[0]
    if len(matches) != 1 or page['slug'] != slug or page['title'] != tag:
        raise ValueError('Conflicting GitBook release page for ' + tag)
    page_id = page['id']
    markdown = api(prefix + f'content/page/{page_id}?format=markdown')['markdown']
    if release.release_links(tag) not in markdown:
        raise ValueError('Check the download and release links on the GitBook page for ' + tag)
    return page_id


def check_pending(tag):
    subject = f'Publish Azeroth Routes {tag} release notes'
    for status in ('draft', 'open'):
        requests = api('change-requests?status=' + status)
        if any(item['subject'] == subject for item in requests['items']):
            raise ValueError(f'Review the existing GitBook change request for {tag} before retrying.')
    return subject


def publish(env):
    tag, changes = release.published_notes(env)
    if find_page(tag):
        print(f'GitBook already has {tag}. Leaving the page unchanged.')
        return
    subject = check_pending(tag)
    draft = api('change-requests', {'subject': subject})
    path = 'change-requests/' + draft['id']
    print(f'GitBook change request {draft["id"]} for {tag}', flush=True)
    if find_page(tag, path + '/'):
        raise ValueError('GitBook changed during publication. Check the draft before retrying.')
    markdown = f'# {tag}\n\n{release.release_links(tag)}\n\n{changes}'
    change = dict(operation='insert_page', into=PARENT, at=0, title=tag,
                  slug=tag.replace('.', '-'), document={'markdown': markdown})
    edited = api(path + '/content?compat=true', {'expectedRevision': draft['revision'], 'changes': [change]})
    page = find_page(tag, path + '/')
    current = api(path)
    if not page or current['status'] != 'draft' or current['outdated'] or current['revision'] != edited['revision']:
        raise ValueError('GitBook draft changed or the release page is missing. Review before merging.')
    if api(path + '/merge', {})['result'] != 'merge':
        raise ValueError('GitBook merge conflict. Review the change request.')
    if find_page(tag) != page:
        raise ValueError('Could not verify the published GitBook page for ' + tag)
    print(f'Published GitBook release notes for {tag}')


if __name__ == '__main__':
    publish(os.environ)
