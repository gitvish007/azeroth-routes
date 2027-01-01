# Developer tools

Run commands from the repository root. A normal build uses the data already in [AzerothRoutes/](../AzerothRoutes/). The build requires Python 3.9+ and Lua 5.1.

```sh
python3 tools/releases/build.py
```

Set `LUA` or pass `--lua /path/to/lua` if Lua 5.1 is outside your path. The verified ZIP goes in `dist/`.

## Choose a tool

| Task | Guide | Tests |
| --- | --- | --- |
| Generate maps, loot or boss data, pack artwork or measure memory | [Addon tools](addon/README.md) | [Addon simulations and data checks](../tests/addon/) |
| Build a ZIP, validate a contribution, preview notes or check a release | [Release tools](releases/README.md) | [Release automation checks](../tests/releases/) |

## Common commands

```sh
# Find feature IDs before contributing
python3 tools/releases/features.py search loot

# Check a proposed commit message
python3 tools/releases/validate_commits.py --file message.txt

# Measure retained memory in the simulated client
lua5.1 tools/addon/measure-memory.lua
```

## Add a tool

Keep scripts in `tools/addon/` or `tools/releases/` and document each command in the corresponding guide. Put small addon inputs in `addon/data/`, artwork in `addon/assets/` and the original prompts in `addon/assets/prompts/`. Keep downloaded source data outside the repository and intermediate output in `dist/`.

Add checks to the [matching test folder](../tests/README.md). If a command moves, update its callers, workflow steps, generated source markers and documentation together.
