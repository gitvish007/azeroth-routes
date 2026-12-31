# Azeroth Routes

## Project

- Target the English World of Warcraft 3.3.5a client (build 12340, Interface 30300) and Lua 5.1. Keep the existing `/aroute` command and per-character `AzerothRoutesSettings`.
- `AzerothRoutes/AzerothRoutes.toc` defines load order. Keep dependencies above their consumers. The client lacks retail APIs such as `C_Map` and `CombatLogGetCurrentEventInfo`.
- `Map.lua` coordinates events and outdoor maps. `Pointer.lua` draws the tracker. `Progress.lua` and `DungeonRuns.lua` handle achievements, overrides and repeats. Preserve saved objective identities, including when route numbers change.
- `Options.lua`, `Browser.lua` and `Commands.lua` expose controls. Tracking filters and the explicitly selected destination are independent. Keep Normal and Heroic credit separate.
- `Instances.lua`, `InstanceMap.lua` and `Indoor*.lua` manage indoor guidance. Boss progress belongs to a visit. Avoid loading loot or scanning achievements on every frame. See `tools/README.md` before regenerating art or data. Read only the relevant sections of large generated files.

## Make and check changes

Read [CONTRIBUTING.md](CONTRIBUTING.md) and search [Features.md](Features.md) before implementing a player-facing change. Run `python3 tools/features.py search loot` to look up a topic. Reuse existing IDs. Register new capabilities in the same change with a unique `module.topic` ID and `Unreleased`. The stable documentation job stamps only the features that shipped in the approved snapshot.

1. Check the worktree and preserve unrelated changes. Use focused tests during iteration and add regressions for changed behavior. Update the player instructions when behavior changes.
2. Run `python3 tools/build.py` at the repository root before pushing. Use Python 3.9+ and Lua 5.1. Pass `--lua /path/to/lua` or set `LUA` if the interpreter is outside PATH. The command runs Python tests, Lua tests on source, packaging checks and Lua tests on the extracted ZIP.
3. Run `git diff --check` and review the files being committed. The Lua suite uses simulated client APIs. Clearly identify anything still needing in-game verification.

## Commit and PR messages

- Use `kind(module.topic): Player-friendly description` for each direct commit to `main` and each PR title. Kinds are `feat`, `improve`, `fix`, `perf`, `remove` and `revert`. The last description for an ID must cover the full change since the previous stable release. Give independent changes distinct IDs.
- For several topics use `update: Summary` with a `## Release changes` section in the body and at least two `- kind(module.topic): Description` lines. Preserve the title and description on squash merge. Maintenance uses `ci`, `docs`, `test`, `refactor` or `chore` with an optional scope.
- Before committing, validate the proposed message against the working tree with `python3 tools/validate_commits.py "<subject>"` or `python3 tools/validate_commits.py --file message.txt` for a complete subject and body.

## Releases

- Keep the source TOC and first line of `AzerothRoutes/README.txt` on the same `X.Y.Z-dev` version. Actions advances the minor version for routine releases and resets the patch to zero. Reserve an explicit next patch for a severe add-on, gameplay or security regression. Change both files together for that exception. Leave snapshot numbering to Actions. Keep `dist/` out of Git.
- Each push to `main` builds and publishes a numbered GitHub pre-release. Group related changes into a single push and use clear commit subjects for the generated notes. Check the workflow result and verify the downloadable ZIP and tag against the pushed commit.
- Leave `CHANGELOG.md` to the stable publication workflow. The published v3.16.0 tags preserve the historical notes. Keep `changes/` out of the working tree and use commit messages for subsequent releases. Preview with `python3 tools/release.py notes <snapshot-tag>`. The workflow assembles the notes from the previous stable through the tested snapshot and updates the changelog only after GitHub publication succeeds.
- Stable publishing requires the owner's explicit approval for the exact snapshot and matching stable tag through **Publish stable release** on `main`. A normal push only authorizes the automatic snapshot. Preserve published tags and files.
- The CurseForge checkbox defaults to off. Submit only the verified latest stable ZIP when explicitly opted in. Preview with `python3 tools/curseforge.py dry-run <snapshot-tag>` and never use a live upload as a test. Check the author dashboard before retrying any uncertain upload. Keep the author token in GitHub Actions secrets.
- For a missed upload use the owner-only **Publish latest stable to CurseForge** workflow on `main`. Leave its checkbox off for a public file check. Preserve the exact stable tag, checksum validation and duplicate checks. Keep the read-only Core API key separate from the author upload token.
