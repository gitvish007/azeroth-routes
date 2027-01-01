# Azeroth Routes tests

Choose the folder by what could break. Both folders contain Python tests. Keep checks for [addon generators](../tools/addon/README.md) in `tests/addon/` and checks for [release tools](../tools/releases/README.md) in `tests/releases/`.

| What you are checking | Where to put it | Example |
| --- | --- | --- |
| Addon behavior in a simulated WoW client, including navigation, boss credit, maps and loot UI | `tests/addon/test-*.lua` | [Player position](addon/test-indoor-position.lua) |
| Data used by the addon, including loot probabilities and terrain calculations | `tests/addon/test_*.py` | [Loot rates](addon/test_loot_rates.py) |
| ZIP packaging, versioning, commit rules, release notes, publishing, recovery and documentation automation | `tests/releases/test_*.py` | [ZIP packaging](releases/test_build.py) |

## Add a regression

- Extend a related test first. Place new suites directly in the appropriate folder. Use lowercase names, hyphens for Lua and underscores for Python.
- Keep addon inputs in [addon/fixtures/](addon/fixtures/) and helpers in [addon/support/](addon/support/). Lua tests run from two working directories. Locate test inputs relative to the script and load addon files from `AzerothRoutes/` in the current directory. See the [transition replay](addon/test-indoor-transitions.lua).
- Use temporary files and simulated services for release checks. Keep credentials, network requests and live publishing out of the tests.
- If one change affects gameplay and packaging, cover each behavior in its own folder. Record in-game observations separately using the [simulation handbook](../docs/simulations/README.md).

## Run focused checks

Run from the repository root with Python 3.9+ and Lua 5.1.

```sh
# Release automation
python3 -m unittest discover -s tests/releases -p 'test_*.py'

# Addon data
python3 -m unittest discover -s tests/addon -p 'test_*.py'

# One addon simulation
lua5.1 tests/addon/test-route.lua

# All Python checks, as in the stable dry run
python3 -m unittest discover -s tests -p 'test_*.py'
```

## Run the full build

```sh
python3 tools/releases/build.py
```

Pass `--lua /path/to/lua` or set `LUA` if needed. The build runs Python tests from both folders, runs the Lua suites against the source, packages the addon and repeats the Lua suites against the extracted ZIP. Tests and fixtures stay outside the ZIP.

Stable builds use the Lua tests from the approved snapshot. The builder still reads older snapshots with Lua suites directly under `tests/`. Keep new suites in the two folders above.
