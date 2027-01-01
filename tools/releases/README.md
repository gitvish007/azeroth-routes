# Build and release tools

[All developer tools](../README.md) · [Contribution rules](../../CONTRIBUTING.md) · [Test guide](../../tests/README.md)

Run these commands from the repository root with Python 3.9+ and Lua 5.1. Fetch the full Git history and tags before checking release ranges.

## Build and validate locally

```sh
python3 tools/releases/features.py search loot
python3 tools/releases/validate_commits.py --file message.txt
python3 tools/releases/build.py
```

[features.py](features.py) searches [Features.md](../../Features.md). [validate_commits.py](validate_commits.py) uses [contributions.py](contributions.py) to check commit messages and feature IDs. For a PR, [CI](../../.github/workflows/ci.yml) reads both validator files from the base revision. It also supports the earlier flat directory layout.

[build.py](build.py) runs the Python tests, runs the Lua suites against the source, calls [package.py](package.py) and repeats the Lua tests against the extracted ZIP. Use `--lua /path/to/lua` or set `LUA` if needed. Keep the resulting `dist/` folder out of Git.

## Snapshots and notes

The [snapshot workflow](../../.github/workflows/snapshot.yml) validates the history on `main`, builds a numbered pre-release and verifies the uploaded ZIP. [release.py](release.py) uses the current builder with the addon and Lua tests from the selected snapshot for stable builds. Older snapshots may still have Lua suites directly under `tests/`.

Replace the example tag with the snapshot you want to review. These commands read local Git history.

```sh
python3 tools/releases/release.py preview v3.17.0-snapshot.3
python3 tools/releases/release.py notes v3.17.0-snapshot.3
```

Use `preview` to review which changes were selected, superseded or cancelled. Use `notes` to read the player-facing text.

## Verify a release without publishing

Open [Publish stable release](https://github.com/gitvish007/azeroth-routes/actions/workflows/release.yml) on `main`. Leave **Dry run only** checked, **Approve** empty and the CurseForge upload unchecked.

| Snapshot input | Checks performed by [check_release.py](check_release.py) |
| --- | --- |
| Empty | Verify the latest stable ZIP and checksum, approved snapshot, player notes, changelog, feature versions, README and GitBook page. |
| An existing snapshot tag | Preview the proposed release notes through that snapshot. |

Both modes run the Python tests with simulated publication services. See the [workflow definition](../../.github/workflows/release.yml) for the read-only job and its permissions.

## Stable releases and recovery

Only the owner approves the exact tested snapshot and matching stable tag. Follow the [stable release checklist](../../README.md#approve-a-stable-release). After publication succeeds, the documentation jobs update the changelog, README and feature versions and use [gitbook.py](gitbook.py) for the release page.

CurseForge upload is optional. To check the proposed package locally, [curseforge.py](curseforge.py) downloads the public snapshot and compares it with a rebuilt ZIP.

```sh
python3 tools/releases/curseforge.py dry-run v3.17.0-snapshot.3
```

For a missed upload, use the [recovery workflow](../../.github/workflows/curseforge.yml) with the latest stable tag. Leave the upload checkbox off for a public file check. Check the author dashboard for pending files before retrying. See [CurseForge setup and recovery](../../README.md#curseforge-setup-and-recovery).
