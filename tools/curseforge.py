"""Preview a tested snapshot locally or submit an opted-in GitHub stable release."""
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
    if not re.fullmatch('v' + release.VERSION, tag) or not changes.strip():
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
    snapshot, tag = release.approved_pair(env)
    if env.get('UPLOAD_CURSEFORGE') != 'true':
        raise ValueError('The CurseForge checkbox must be selected')
    if not token:
        raise ValueError('Add CURSEFORGE_API_TOKEN to the repository Actions secrets before retrying')
    check_retry(env)
    info = github('releases/latest')
    asset = release.check_asset(info, tag, False)
    changes = release.changelog(tag)
    if (str(info['id']) != env['STABLE_RELEASE_ID'] or not info.get('published_at')
            or f'Stable build approved from {snapshot}.' not in info['body']
            or changes not in info['body'].replace('\r\n', '\n')):
        raise ValueError('The latest release no longer matches the approved GitHub publication')
    with TemporaryDirectory() as tmp:
        path = Path(tmp) / asset['name']
        release.download(tag, path)
        data = path.read_bytes()
    verify_zip(data, asset, env['STABLE_SHA256'])
    _, content_type, body = prepare(tag, data, changes)
    file_id = submit(token, content_type, body)
    message = f'CurseForge accepted {tag} as file {file_id}. Check its review status in the author dashboard.'
    print(message, flush=True)
    if env.get('GITHUB_STEP_SUMMARY'):
        try:
            with open(env['GITHUB_STEP_SUMMARY'], 'a', encoding='utf-8') as summary:
                print(message, file=summary)
        except OSError:
            print('::warning::Submission succeeded. Could not write the job summary.')


def dry_run(snapshot):
    """Only make public GitHub GETs. Never call a publisher or require credentials."""
    match = release.SNAPSHOT.fullmatch(snapshot)
    if not match:
        raise ValueError('Expected a numbered snapshot tag')
    commit = release.git('rev-parse', '--verify', f'refs/tags/{snapshot}^{{commit}}')
    job = release.Plan('v' + match[1], commit, snapshot)
    changes = release.changelog(job.tag)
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
    args = parser.parse_args()
    # Keep the author token out of Git, gh, and build subprocesses.
    secret = os.environ.pop('CURSEFORGE_API_TOKEN', '')
    if args.action == 'dry-run':
        dry_run(args.snapshot)
    else:
        upload(os.environ, secret)
