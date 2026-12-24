# Azeroth Routes

## Project

- Target the English World of Warcraft 3.3.5a client (build 12340, Interface 30300) and Lua 5.1. Keep the existing `/aroute` command and per-character `AzerothRoutesSettings`.
- `AzerothRoutes/AzerothRoutes.toc` defines load order. Keep dependencies above their consumers. The client lacks retail APIs such as `C_Map` and `CombatLogGetCurrentEventInfo`.
- `Map.lua` coordinates events and outdoor maps. `Pointer.lua` draws the tracker. `Progress.lua` and `DungeonRuns.lua` handle achievements, overrides and repeats. Preserve saved objective identities, including when route numbers change.
- `Options.lua`, `Browser.lua` and `Commands.lua` expose controls. Tracking filters and the explicitly selected destination are independent. Keep Normal and Heroic credit separate.
- `Instances.lua`, `InstanceMap.lua` and `Indoor*.lua` manage indoor guidance. Boss progress belongs to a visit. Avoid loading loot or scanning achievements on every frame. See `tools/README.md` before regenerating art or data. Read only the relevant sections of large generated files.

## Make and check changes

1. Check the worktree and preserve unrelated changes. Use focused tests during iteration and add regressions for changed behavior. Update the player instructions when behavior changes.
2. Run `python3 tools/build.py` at the repository root before pushing. Use Python 3.9+ and Lua 5.1. Pass `--lua /path/to/lua` or set `LUA` if the interpreter is outside PATH. The command runs Python tests, Lua tests on source, packaging checks and Lua tests on the extracted ZIP.
3. Run `git diff --check` and review the files being committed. The Lua suite uses simulated client APIs. Clearly identify anything still needing in-game verification.

## Releases

- Keep the source TOC and first line of `AzerothRoutes/README.txt` on the same `X.Y.Z-dev` version. Change both together to start a new development series. Leave snapshot numbering to Actions. Keep `dist/` out of Git.
- Each push to `main` builds and publishes a numbered GitHub pre-release. Group related changes into a single push and use clear commit subjects for the generated notes. Check the workflow result and verify the downloadable ZIP and tag against the pushed commit.
- Update the matching `## vX.Y.Z` section in `CHANGELOG.md` with player-facing changes as you work. Keep published sections intact. GitHub stable releases and CurseForge use the same notes from the dispatch commit. For an older snapshot, check that its notes include only features present in that build.
- Stable publishing requires the owner's explicit approval for the exact snapshot and matching stable tag through **Publish stable release** on `main`. A normal push only authorizes the automatic snapshot. Preserve published tags and files.
- The CurseForge checkbox defaults to off. Submit only the verified latest stable ZIP when explicitly opted in. Preview with `python3 tools/curseforge.py dry-run <snapshot-tag>` and never use a live upload as a test. Check the author dashboard before retrying any uncertain upload. Keep the author token in GitHub Actions secrets.
