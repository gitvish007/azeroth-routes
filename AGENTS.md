# Azeroth Routes

## Project

- Target the English World of Warcraft 3.3.5a client (build 12340, Interface 30300) and Lua 5.1. Keep the existing `/aroute` command and per-character `AzerothRoutesSettings`.
- `AzerothRoutes/AzerothRoutes.toc` defines load order. Keep dependencies above their consumers. The client lacks retail APIs such as `C_Map` and `CombatLogGetCurrentEventInfo`.
- `Map.lua` coordinates events and outdoor maps. `Pointer.lua` draws the tracker. `Progress.lua` and `DungeonRuns.lua` handle achievements, overrides and repeats. Preserve saved objective identities, including when route numbers change.
- `Options.lua`, `Browser.lua` and `Commands.lua` expose controls. Tracking filters and the explicitly selected destination are independent. Keep Normal and Heroic credit separate.
- `Instances.lua`, `InstanceMap.lua` and `Indoor*.lua` manage indoor guidance. Boss progress belongs to a visit. Avoid loading loot or scanning achievements on every frame. See `tools/addon/README.md` before regenerating art or data. Read only the relevant sections of large generated files.

## In-game bugs in stable releases

- Confirm the affected [published release](https://github.com/gitvish007/azeroth-routes/releases) from the installed version, including older tags such as `v3.15`. Ask if the version is unclear. Skip this issue process for snapshot-only and development-only failures.
- Before coding, search open and closed GitHub issues. Reuse a matching report or [file a stable bug](https://github.com/gitvish007/azeroth-routes/issues/new?template=stable-bug.yml) with the `bug` label and the affected tag in the title, for example `[Stable v3.16.0]`. Record the feature ID, setup, steps, expected and observed results. Mark unknowns explicitly. Summarize private screenshots and logs without posting identifying information. Give the user the issue link.
- For a matching open issue, add the new evidence and keep its original affected tag for the fix reference. If a fix already shipped, point users on older builds to that fix. If a stable build containing the verified fix fails again, file a linked regression with the newly affected tag.
- Add a regression test and update affected guides. Open a PR or push the fix with `Stable-Bug: v3.16.0 Refs #123` on its own line in the body before any `## Release changes` section. Use the actual tag and issue number. Avoid auto-closing keywords and closing links in the Development sidebar.
- Keep the issue open through merge and CI. Comment with the cause, PR or commit, verified test build and retest steps. A failed retest stays on that issue. On explicit in-game confirmation, match the report, confirm that the tested build contains the landed fix, and record the build and result before closing as completed. A numbered snapshot qualifies. Ask if the issue or test result is ambiguous.

## Make and check changes

Place data generators and diagnostics in `tools/addon/`. Place packaging, contribution and release automation in `tools/releases/`. Update the corresponding [tool guide](tools/README.md), callers and tests together.

Read [CONTRIBUTING.md](CONTRIBUTING.md) and search [Features.md](Features.md) before implementing a player-facing change. Run `python3 tools/releases/features.py search loot` to look up a topic. Reuse existing IDs. Register new capabilities in the same change with a unique `module.topic` ID and `Unreleased`. The stable documentation job stamps only the features that shipped in the approved snapshot.

1. Check the worktree and preserve unrelated changes. Use focused tests during iteration and add regressions for changed behavior. Follow the [test guide](tests/README.md). Place Lua simulations (`test-*.lua`) and addon data checks (`test_*.py`) directly in `tests/addon/`. Place build and release automation checks (`test_*.py`) directly in `tests/releases/`. Update the player instructions when behavior changes.
2. Run `python3 tools/releases/build.py` at the repository root before pushing. Use Python 3.9+ and Lua 5.1. Pass `--lua /path/to/lua` or set `LUA` if the interpreter is outside PATH. The command runs Python tests, Lua tests on source, packaging checks and Lua tests on the extracted ZIP.
3. Run `git diff --check` and review the files being committed. The Lua suite uses simulated client APIs. Clearly identify anything still needing in-game verification.

## Commit and PR messages

- Use `kind(module.topic): Player-friendly description` for each direct commit to `main` and each PR title. Kinds are `feat`, `improve`, `fix`, `perf`, `remove` and `revert`. The last description for an ID must cover the full change since the previous stable release. Give independent changes distinct IDs.
- For several topics use `update: Summary` with a `## Release changes` section in the body and at least two `- kind(module.topic): Description` lines. Preserve the title and description on squash merge. Maintenance uses `ci`, `docs`, `test`, `refactor` or `chore` with an optional scope.
- Before committing, validate the proposed message against the working tree with `python3 tools/releases/validate_commits.py "<subject>"` or `python3 tools/releases/validate_commits.py --file message.txt` for a complete subject and body.

## Releases

- Keep the source TOC and first line of `AzerothRoutes/README.txt` on the same `X.Y.Z-dev` version. Actions advances the minor version for routine releases and resets the patch to zero. Reserve an explicit next patch for a severe add-on, gameplay or security regression. Change both files together for that exception. Leave snapshot numbering to Actions. Keep `dist/` out of Git.
- Each push to `main` builds and publishes a numbered GitHub pre-release. Group related changes into a single push and use clear commit subjects for the generated notes. Check the workflow result and verify the downloadable ZIP and tag against the pushed commit.
- Leave `CHANGELOG.md` to the stable publication workflow. The published v3.16.0 tags preserve the historical notes. Keep `changes/` out of the working tree and use commit messages for subsequent releases. Preview with `python3 tools/releases/release.py notes <snapshot-tag>`. The workflow assembles the notes from the previous stable through the tested snapshot and updates the changelog only after GitHub publication succeeds.
- Stable publishing requires the owner's explicit approval for the exact snapshot and matching stable tag through **Publish stable release** on `main`. A normal push only authorizes the automatic snapshot. Preserve published tags and files.
- The CurseForge checkbox defaults to off. Submit only the verified latest stable ZIP when explicitly opted in. Preview with `python3 tools/releases/curseforge.py dry-run <snapshot-tag>` and never use a live upload as a test. Check the author dashboard before retrying any uncertain upload. Keep the author token in GitHub Actions secrets.
- For a missed upload use the owner-only **Publish latest stable to CurseForge** workflow on `main`. Leave its checkbox off for a public file check. Preserve the exact stable tag, checksum validation and duplicate checks. Keep the read-only Core API key separate from the author upload token.
