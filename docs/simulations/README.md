# Simulation handbook

Start with [staircases and floor transitions](staircases.md) for the calibration workflow, replay results and remaining in-game checks. For other reports, use the table below to find a scenario that already exercises the affected code.

## Run a simulation

Run commands from the repository root with Lua 5.1 and Python 3.9 or later. For example, to investigate a map that sends the player back to the bottom of a stair, run the floor, path and map tests separately.

```sh
lua5.1 tests/test-indoor-floors.lua
lua5.1 tests/test-indoor-routing.lua
lua5.1 tests/test-route.lua
```

| Question | Where to start |
| --- | --- |
| Do Wrath routes work across floors and transfers? | [Wrath interiors](wrath-interiors.md) checks floor projections, transfers, boss markers, loot and scripted victories. |
| Why does the guide send me back to a defeated boss? | [Missed victories](encounter-progress.md) replays Faction Champions and checks which later victories can establish a missing prerequisite across the catalog. |
| Why does the arrow stop above a boss? | [Scholomance](scholomance.md) replays the Great Ossuary overlap and both approaches to Jandice and checks the tracker, dots and separate Blood Steward kill. |
| Which bosses need a key, event or summon? | [Encounter access](encounter-access.md) lists sources and explains how to add a short tooltip without duplicating quest text. |
| Which other stairs could have this problem? | [Crossings](../../tests/test-indoor-transitions.lua) replay approaches, ascents and descents. [Ledges](../../tests/test-indoor-ledges.lua) check every floor for nearby paths that are far apart on foot. See the [calibration report](staircases.md) for results. |
| Did the position drift or did the floor change? | [The v3.16.0 investigation](indoor-position.md) compares missing samples, teleports and fixed starting points across releases. [Movement](../../tests/test-indoor-position.lua) covers native coordinates, minimap rotation, pings and death. [Floor selection](../../tests/test-indoor-floors.lua) isolates room labels and overlapping floors. |
| Why do the route dots double back? | [Routing](../../tests/test-indoor-routing.lua) follows the shipped graph to bosses and exits, including [Taragaman’s east bridge](ragefire-bridge.md), Oggleflint’s ledges and Karazhan’s Gatehouse. [Terrain](../../tests/test-indoor-terrain.lua) and [floor art](../../tests/test-floor-art.lua) check walkable areas and marker placement. |
| Did the map and tracker agree? | [Map events](../../tests/test-route.lua) exercise map controls, previews, floor changes and the player arrow. [Pointer](../../tests/test-pointer.lua) checks bearings, distances and target selection. |
| How do I check the way out after a clear? | [Exit routes](exits.md) cover alternate doors, portals, one-way drops and transfers back to a raid entrance. |
| Why was a boss skipped or credited twice? | [Instance visits](../../tests/test-instances.lua) replay deaths, alternate encounters, re-entry and lockout changes. [Repeat runs](../../tests/test-dungeon-runs.lua) and [achievement markers](../../tests/test-indoor-credit.lua) cover separate credit rules. |
| Is the wrong loot showing? | [Loot modes](loot-modes.md) covers the 24 native Wrath maps, Onyxia, Burning Crusade dungeons, boss selection and independent size and difficulty controls. |
| Did the loot or portrait change? | [Boss portraits](../../tests/test-boss-info.lua) and [loot tooltips](../../tests/test-loot-ui.lua) simulate cache responses. [Drop estimates](../../tests/test_loot_rates.py) use small synthetic loot tables. |
| Did a pin or destination go missing? | [Outdoor routes](../../tests/test-route.lua) cover map scale, zone and continent pins, filter combinations and re-entry. [Outland](../../tests/test-outland-exploration.lua) and [Northrend](../../tests/test-northrend-exploration.lua) cover discovery credit. |
| Why did my selection change? | [Options](../../tests/test-options.lua), [command controls](../../tests/test-override-controls.lua) and [saved overrides](../../tests/test-overrides.lua) exercise activity filters, resets and per-character choices. |

The Lua suites exercise add-on code with simulated client inputs. They cannot verify server-specific event timing, live movement accuracy or rendering. Record in-game observations separately.

## Compare memory and package size

Use the same [memory benchmark](../../tools/measure-memory.lua) and Lua executable for both builds. Pass the earlier build’s extracted add-on directory to the first command.

```sh
lua5.1 tools/measure-memory.lua /path/to/previous/AzerothRoutes
lua5.1 tools/measure-memory.lua
```

Compare matching stages in KiB, especially **Karazhan**, **Outside again** and **After 10 more cycles**. The script reports retained Lua memory after collection and simulated UI object counts. Peak usage, native frames and graphics memory require client measurements. Compare ZIP bytes separately with `wc -c` on the two archives.

## Preserve a new case

For an in-game failure on a published stable version, [find or file the issue first](../../CONTRIBUTING.md#track-an-in-game-bug-in-a-stable-release). Link the simulation to the issue and record the in-game retest there. Snapshot-only failures stay in the test or PR discussion.

1. Copy the [report template](template.md) into this directory or extend an existing report. Link the report here. Record the baseline tag, exact inputs, expected outcome and first point of failure.
2. Keep the smallest reproducible case in `tests/`. Put shared inputs in `tests/fixtures/` and resolve their paths relative to the test script so they work against an extracted ZIP. Leave raw recordings and generated logs out of Git.
3. Run `python3 tools/build.py` before publishing. It discovers `tests/test_*.py` and `tests/test-*.lua`, runs the Python checks and runs the Lua suites against both source and the installed ZIP. Pass `--lua /path/to/lua` if needed. Run the memory comparison separately.
4. Commit the report, tests and related changes together. To revisit a decision, run `git log --oneline -- docs/simulations/ tests/` and inspect the relevant commit with `git show`.
