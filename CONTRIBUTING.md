# Contributing to Azeroth Routes

Use the same review process for hand-written and AI-assisted changes. As the author, review the diff, run the checks and explain what you verified. Coding agents should also read [AGENTS.md](AGENTS.md).

## Find the right feature

Search [Features.md](Features.md) before you start. From the repository root you can also run `python3 tools/features.py search loot`.

- Reuse an ID when you change the same behavior. For example, `loot.order` covers sorting and `loot.droprates` covers drop estimates. Independent changes need separate IDs so one release entry cannot overwrite another.
- For a new capability, add one row under the relevant heading in the **same PR** as the implementation. Use `module.topic`. Each part starts with a lowercase letter and can contain lowercase letters, digits and internal hyphens. Keep IDs stable across releases.
- Use `Unreleased` for a new row. Merging the PR registers the feature. After GitHub verifies a stable release, the documentation job stamps the version for new features in the approved snapshot. Later additions on `main` stay `Unreleased`. Fixes and enhancements keep the original introduction version.

For example, a hypothetical search feature would add this row.

```markdown
| loot.search | Search for equipment across boss loot tables | Unreleased |
```

## Write the release message once

Use `kind(module.topic): Description` as your PR title or direct commit subject. The description becomes a release bullet. Name the action and the effect a player will see. Put implementation details, test evidence and screenshots in the body.

| Kind | When to use it | Example title |
| --- | --- | --- |
| `feat` | Introduce a registered capability | `feat(loot.search): Search for equipment across boss loot tables` |
| `improve` | Enhance existing behavior | `improve(loot.order): Display equipment before tokens and currencies` |
| `fix` | Correct a player-visible problem | `fix(toc.champions): Mark Faction Champions defeated after the Twin Val’kyr fall` |
| `perf` | Improve performance for players | `perf(maps.preview): Reduce memory use when switching instance previews` |
| `remove` | Remove a previously shipped feature and mark its row `Retired` | `remove(loot.dressingroom): Remove equipment previews from the loot window` |
| `revert` | Cancel all unpublished changes to a topic | `revert(loot.search): Withdraw the proposed loot search` |

For `revert`, restore the previous behavior in code. Withdraw a new feature by deleting its `Unreleased` row. Undo a pending removal by restoring the original introduction version. Keep retired IDs reserved.

For maintenance use `ci`, `docs`, `test`, `refactor` or `chore` with an optional scope, such as `ci(release): Verify the snapshot ZIP`. Maintenance entries stay out of player notes.

### Several changes in one PR

Use `update: Summary` as the title and put the following section before `## Testing` in the description. For a direct commit put it in the body. Include at least two entries, one per ID. Keep other details under separate headings.

```markdown
## Release changes

- fix(toc.champions): Mark Faction Champions defeated after the Twin Val’kyr fall
- improve(loot.order): Display equipment before tokens and currencies
```

For a direct commit, `git commit --cleanup=whitespace -F message.txt` keeps the Markdown heading. Some editor configurations strip lines starting with `#`.

The release tool reads through the approved snapshot, starting after the previous stable tag. For repeated IDs, the latest description must cover the **full change since that stable release**. A feature introduced and then fixed in the same cycle stays in the new features section. A later `revert` drops that topic for this cycle. Grouping starts fresh after each stable release.

## Check your contribution

Target English WoW 3.3.5a, build 12340. Use Python 3.9+ and Lua 5.1. Add regressions for changed behavior and update player instructions when controls or behavior change. See the [simulation handbook](docs/simulations/README.md) and [data generation guide](tools/README.md).

Before committing, validate your proposed message against the working tree and `HEAD`. Choose the single-line command or save a complete subject and body in a temporary file for the second command.

```sh
python3 tools/validate_commits.py 'fix(loot.order): Display equipment first'
python3 tools/validate_commits.py --file message.txt
```

Run the build and review the diff before pushing.

```sh
python3 tools/build.py
git diff --check
```

If Lua is outside your path, pass `--lua /path/to/lua` to the build. The build runs Python tests and simulates the client against the source and the extracted add-on ZIP. Keep `dist/` out of Git. Report in-game results separately, including anything still untested.

## Submit and review

1. Push your branch to your fork and open a PR against `main`. Work-in-progress commits on the branch can use informal messages. CI checks the PR title and description together, plus the registry changes. Edit the PR if validation fails.
2. Reviewers should check that the description is accurate, each ID matches the behavior and the tests cover the change. Review the generated release wording even when automated checks pass.
3. Maintainers should **squash and merge** using the approved PR title and description. Preserve the `## Release changes` section for a grouped update. The snapshot workflow checks the resulting commits on `main`. For direct pushes, format each commit individually.

Keep `CHANGELOG.md` for the stable publication workflow. Use commit messages for new changes. The [v3.16.0 archive](https://github.com/gitvish007/azeroth-routes/tree/v3.16.0/changes) preserves the historical Markdown notes in Git. To preview notes for a fetched snapshot tag, run `python3 tools/release.py notes <snapshot-tag>`. See [release instructions](README.md#automatic-snapshots) for the publication process.

## Maintainer setup

GitHub repository settings control merge enforcement. Enable squash merging with **Pull request title and description** as the default message and disable merge commits and rebase merges. After CI has run, configure the `main` ruleset to require maintainer review and both **Validate contribution** and **test** checks for PRs. Require review conversations to be resolved and block force pushes.

Before enforcing the ruleset, verify that owner direct pushes and the stable documentation workflow can still update `main`. Scope any exceptions to those authorized paths. PR checks from forks must run without publication secrets or write access.
