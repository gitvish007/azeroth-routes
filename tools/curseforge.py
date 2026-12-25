"""Preview a snapshot, submit an approved release or recover a missed CurseForge upload."""
import argparse
import hashlib
import http.client
import io
import json
import os
import re
import urllib.request
import uuid
from pathlib import Path
from tempfile import TemporaryDirectory
from zipfile import ZipFile

import release

HOST = 'wow.curseforge.com'
PROJECT = 1878796
UPLOAD_PATH = f'/api/projects/{PROJECT}/upload-file'
JOB_NAME = 'Upload to CurseForge'
UPLOAD_STEP = 'Verify latest stable ZIP and submit it once'


def prepare(tag, data, changes):
    """Use the original WoW client version shown on the project's Files page."""
    if not release.STABLE.fullmatch(tag) or not changes.strip():
        raise ValueError('A stable tag and changelog are required')
    with ZipFile(io.BytesIO(data)) as archive:
        toc = archive.read('AzerothRoutes/AzerothRoutes.toc').decode('utf-8').splitlines()
        if ([s for s in toc if s.startswith('## Version:')] != ['## Version: ' + tag[1:]]
                or [s for s in toc if s.startswith('## Interface:')] != ['## Interface: 30300']):
            raise ValueError('Unexpected add-on version or client in the ZIP')
    metadata = {
        'displayName': f'Azeroth Routes {tag} — WoW 3.3.5a',
        'releaseType': 'release',
        'gameVersionNames': ['3.3.5'],
        'changelogType': 'markdown',
        'changelog': changes,
    }
    boundary = uuid.uuid4().hex
    filename = release.Plan(tag, '').asset
    header = (
        f'--{boundary}\r\n'
        'Content-Disposition: form-data; name="metadata"\r\n'
        'Content-Type: application/json; charset=utf-8\r\n\r\n'
        f'{json.dumps(metadata, ensure_ascii=False)}\r\n'
        f'--{boundary}\r\n'
        f'Content-Disposition: form-data; name="file"; filename="{filename}"\r\n'
        'Content-Type: application/zip\r\n\r\n'
    )
    body = b''.join([header.encode('utf-8'), data, f'\r\n--{boundary}--\r\n'.encode()])
    return metadata, f'multipart/form-data; boundary={boundary}', body


def submit(token, content_type, body):
    # One HTTPS request to a fixed host. Never follow redirects or retry an ambiguous POST.
    conn = http.client.HTTPSConnection(HOST, timeout=180)
    try:
        conn.request('POST', UPLOAD_PATH, body, {'X-Api-Token': token, 'Content-Type': content_type})
        response = conn.getresponse()
        if not 200 <= response.status < 300:
            raise RuntimeError(f'CurseForge returned HTTP {response.status}. Check the author dashboard before retrying.')
        result = json.load(response)
    except (OSError, http.client.HTTPException, ValueError):
        raise RuntimeError('Upload outcome unknown. Check the author dashboard before retrying.') from None
    finally:
        conn.close()
    file_id = result.get('id') if isinstance(result, dict) else None
    if type(file_id) is not int or file_id <= 0:
        raise RuntimeError('No CurseForge file ID. Check the author dashboard before retrying.')
    return file_id


def github(path):
    return json.loads(release.output('gh', 'api', f'repos/{release.REPO}/{path}'))


def check_retry(env):
    # Check every attempt. A blocked rerun must never hide an earlier success.
    attempt = int(env['GITHUB_RUN_ATTEMPT'])
    if attempt < 1:
        raise ValueError('Invalid workflow attempt')
    for number in range(1, attempt):
        run = int(env['GITHUB_RUN_ID'])
        jobs = github(f'actions/runs/{run}/attempts/{number}/jobs')['jobs']
        previous = [j for j in jobs if j['name'] == JOB_NAME]
        if len(previous) != 1 or previous[0]['conclusion'] != 'failure':
            raise ValueError('Only a failed CurseForge job can be retried')
        for step in previous[0].get('steps', []):
            if step['name'] == UPLOAD_STEP and step['conclusion'] == 'success':
                raise ValueError('The upload step already succeeded before cleanup failed')


def verify_zip(data, asset, digest):
    if (len(data) != asset['size'] or hashlib.sha256(data).hexdigest() != digest
            or (asset.get('digest') and asset['digest'] != 'sha256:' + digest)):
        raise ValueError('The downloaded ZIP differs from the verified GitHub asset')


def upload(env, token):
    _, tag = release.approved_pair(env)
    if env.get('UPLOAD_CURSEFORGE') != 'true':
        raise ValueError('The CurseForge checkbox must be selected')
    if not token:
        raise ValueError('Add CURSEFORGE_API_TOKEN to the repository Actions secrets before retrying')
    check_retry(env)
    info = github('releases/latest')
    asset, changes = release.verified_stable(env, info)
    data = download_stable(tag, asset, env['STABLE_SHA256'])
    send_release(env, token, tag, data, changes)


def download_stable(tag, asset, digest):
    with TemporaryDirectory() as tmp:
        path = Path(tmp) / asset['name']
        release.download(tag, path)
        data = path.read_bytes()
    verify_zip(data, asset, digest)
    return data


def send_release(env, token, tag, data, changes):
    _, content_type, body = prepare(tag, data, changes)
    file_id = submit(token, content_type, body)
    report(env, f'CurseForge accepted {tag} as file {file_id}. Check its review status in the author dashboard.')


def report(env, message):
    print(message, flush=True)
    if env.get('GITHUB_STEP_SUMMARY'):
        try:
            with open(env['GITHUB_STEP_SUMMARY'], 'a', encoding='utf-8') as summary:
                print(message, file=summary)
        except OSError:
            print('::warning::Could not write the job summary.')


def files_page(key, index):
    """Use the read-only Core API. The upload token belongs to a different host."""
    conn = http.client.HTTPSConnection('api.curseforge.com', timeout=30)
    try:
        path = f'/v1/mods/{PROJECT}/files?index={index}&pageSize=50'
        conn.request('GET', path, headers={'x-api-key': key, 'Accept': 'application/json'})
        response = conn.getresponse()
        if response.status != 200:
            raise RuntimeError(f'CurseForge file lookup returned HTTP {response.status}. Upload stopped.')
        return json.load(response)
    except (OSError, http.client.HTTPException, ValueError):
        raise RuntimeError('Could not verify the public CurseForge files. Upload stopped.') from None
    finally:
        conn.close()


def matches_version(name, tag):
    # Accept both historical v3.15 and v3.15.0. Never match the WoW version or a prefix.
    if re.search(r'(?i)(?:^|[\s._-])(?:snapshot|alpha|beta|rc)\d*(?:$|[\s._-])', name):
        return False
    match = re.search(
        r'(?i)(?:(?:^|azeroth[\s_-]*routes[\s_-]*)v?|(?<![a-z0-9])v)'
        r'(\d+\.\d+(?:\.\d+)?)(?=$|\.zip$|[\s_—–-])', name.strip())
    if not match:
        return False
    versions = list(release.stable_tags([tag, 'v' + match[1]]))
    return len(versions) == 2 and versions[0][0] == versions[1][0]


def public_file(tag, key):
    """Return a matching file ID. Only a complete, consistent listing can mean absent."""
    if not key:
        raise ValueError('Set CURSEFORGE_API_KEY to a CurseForge Core API key for public file checks')
    seen = set()
    total = None
    while True:
        index = len(seen)
        page = files_page(key, index)
        rows = page.get('data') if isinstance(page, dict) else None
        meta = page.get('pagination') if isinstance(page, dict) else None
        if (not isinstance(rows, list) or not isinstance(meta, dict)
                or any(type(meta.get(k)) is not int for k in ('index', 'totalCount', 'resultCount', 'pageSize'))
                or meta['index'] != index or meta['resultCount'] != len(rows)
                or not 0 < meta['pageSize'] <= 50 or len(rows) > meta['pageSize']
                or not index + len(rows) <= meta['totalCount'] <= 10000
                or (total is not None and total != meta['totalCount'])):
            raise ValueError('Invalid or changing CurseForge file list. Upload stopped.')
        total = meta['totalCount']
        for row in rows:
            if (not isinstance(row, dict) or row.get('modId') != PROJECT
                    or type(row.get('id')) is not int or row['id'] <= 0 or row['id'] in seen
                    or type(row.get('isAvailable')) is not bool
                    or not all(isinstance(row.get(k), str) and row[k].strip()
                               for k in ('fileName', 'displayName'))):
                raise ValueError('Unexpected CurseForge file record. Upload stopped.')
            seen.add(row['id'])
            if any(matches_version(row[k], tag) for k in ('fileName', 'displayName')):
                if row['isAvailable']:
                    return row['id']
                raise ValueError(f'CurseForge already lists a non-public file for {tag}. Check the author dashboard.')
        # Azeroth Routes already has public releases. An empty catalog is suspect.
        if total == 0:
            raise ValueError('CurseForge returned no files for this established project. Upload stopped.')
        if len(seen) == total:
            return None
        if not rows or len(seen) + 50 > 10000:
            raise ValueError('Incomplete CurseForge file list. Upload stopped.')


def published_metadata(info, asset):
    """Recover the published player notes even if the changelog job failed."""
    body = (info.get('body') or '').replace('\r\n', '\n')
    digest = asset.get('digest') or ''
    if not re.fullmatch(r'sha256:[0-9a-f]{64}', digest):
        raise ValueError('GitHub did not provide a valid SHA-256 digest for this release ZIP')
    if info['tag_name'] == 'v3.15':
        # The original two-part release predates the automatic stable workflow.
        changes = body.partition('\n\n**Installation**')[0].strip()
    else:
        _, separator, tail = body.partition('## Changes\n\n')
        changes, marker, footer = tail.rpartition('\n\nCommit ')
        if not separator or not marker or f'SHA-256 `{digest[7:]}`' not in footer:
            raise ValueError('Missing or mismatched release notes or ZIP checksum')
    if not changes.strip():
        raise ValueError('The published release has no player notes')
    return changes.strip(), digest[7:]


def already_public(env, tag, key):
    existing = public_file(tag, key)
    if existing:
        report(env, f'Skipped {tag}. CurseForge file {existing} is already public.')
    return existing is not None


def recover(env, key, token):
    """Manual recovery never creates a release, rebuilds the ZIP or retries a POST."""
    release.require_owner(env)
    tag = env.get('APPROVED_TAG', '')
    if env.get('GITHUB_RUN_ATTEMPT') != '1' or not release.STABLE.fullmatch(tag):
        raise ValueError('Start a fresh manual run with the exact latest stable tag')
    info = github('releases/latest')
    asset = release.check_asset(info, tag, False)
    if not info.get('published_at'):
        raise ValueError('Expected a published GitHub release')
    if already_public(env, tag, key):
        return
    changes, digest = published_metadata(info, asset)
    data = download_stable(tag, asset, digest)
    if env.get('UPLOAD_CURSEFORGE') != 'true':
        prepare(tag, data, changes)
        report(env, f'Check only. No public match for {tag}. Verified the GitHub ZIP. Nothing uploaded.')
        return
    if not token:
        raise ValueError('Set CURSEFORGE_API_TOKEN to the author upload token')
    # Recheck after the download in case someone changed Latest outside this workflow.
    current = github('releases/latest')
    latest_asset = release.check_asset(current, tag, False)
    # Download counters can change between reads without changing the release.
    if (current['id'] != info['id'] or current.get('body') != info.get('body')
            or not current.get('published_at')
            or any(latest_asset[k] != asset[k] for k in ('id', 'size', 'digest'))):
        raise ValueError('The latest release changed during verification. Upload stopped.')
    # A previously pending file can become public while the ZIP downloads.
    if not already_public(env, tag, key):
        send_release(env, token, tag, data, changes)


def dry_run(snapshot):
    """Only make public GitHub GETs. Never call a publisher or require credentials."""
    match = release.SNAPSHOT.fullmatch(snapshot)
    if not match:
        raise ValueError('Expected a numbered snapshot tag')
    commit = release.git('rev-parse', '--verify', f'refs/tags/{snapshot}^{{commit}}')
    job = release.Plan('v' + match[1], commit, snapshot)
    changes = release.compose(snapshot)
    url = f'https://api.github.com/repos/{release.REPO}/releases/tags/{snapshot}'
    with urllib.request.urlopen(url, timeout=30) as response:
        asset = release.check_asset(json.load(response), snapshot, True)
    url = f'https://github.com/{release.REPO}/releases/download/{snapshot}/{asset["name"]}'
    with urllib.request.urlopen(url, timeout=120) as response:
        tested = response.read()
    verify_zip(tested, asset, asset['digest'].removeprefix('sha256:'))
    with TemporaryDirectory() as tmp:
        directory = Path(tmp)
        release.build(job, output_dir=directory)
        candidate = directory / job.asset
        release.compare_promotion(job, io.BytesIO(tested), candidate)
        data = candidate.read_bytes()
    metadata, content_type, body = prepare(job.tag, data, changes)
    print(f'DRY RUN ONLY | {snapshot} at {commit} -> {job.tag}')
    print(f'Verified snapshot {asset["digest"]} and compared all files with the candidate.')
    print(f'{job.asset} | {len(data)} bytes | SHA-256 {hashlib.sha256(data).hexdigest()}')
    print(f'{HOST}{UPLOAD_PATH} | {content_type.split(";")[0]} | {len(body)} bytes')
    print(json.dumps(metadata, ensure_ascii=False, indent=2))
    print('No stable tag, GitHub release or CurseForge upload was created.')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    commands = parser.add_subparsers(dest='action', required=True)
    commands.add_parser('dry-run').add_argument('snapshot')
    commands.add_parser('upload')
    commands.add_parser('recover')
    args = parser.parse_args()
    # Keep both credentials out of Git, gh, and build subprocesses.
    secret = os.environ.pop('CURSEFORGE_API_TOKEN', '')
    key = os.environ.pop('CURSEFORGE_API_KEY', '')
    if args.action == 'dry-run':
        dry_run(args.snapshot)
    elif args.action == 'recover':
        recover(os.environ, key, secret)
    else:
        upload(os.environ, secret)
