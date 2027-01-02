# Simulation handbook

Start with [staircases and floor transitions](staircases.md) for the calibration workflow, replay results and remaining in-game checks. For other reports, use the table below to find a scenario that already exercises the affected code.

## Run a simulation

Run commands from the repository root with Lua 5.1 and Python 3.9 or later. For example, to investigate a map that sends the player back to the bottom of a stair, run the floor, path and map tests separately.

```sh
lua5.1 tests/addon/test-indoor-floors.lua
lua5.1 tests/addon/test-indoor-motion.lua
lua5.1 tests/addon/test-indoor-recovery.lua --report
lua5.1 tests/addon/test-indoor-routing.lua
lua5.1 tests/addon/test-route.lua
```

| Question | Where to start |
| --- | --- |
| Do Wrath routes work across floors and transfers? | [Wrath interiors](wrath-interiors.md) checks floor projections, transfers, boss markers, loot and scripted victories. |
| Why does the guide send me back to a defeated boss? | [Missed victories](encounter-progress.md) replays Faction Champions and checks which later victories can establish a missing prerequisite across the catalog. |
| Why does the arrow stop above a boss? | [Scholomance](scholomance.md) replays the Great Ossuary overlap and both approaches to Jandice and checks the tracker, dots and separate Blood Steward kill. |
| Which bosses need a key, event or summon? | [Encounter access](encounter-access.md) lists sources and explains how to add a short tooltip without duplicating quest text. |
| Which other stairs could have this problem? | [Crossings](../../tests/addon/test-indoor-transitions.lua) replay approaches, ascents and descents. [Ledges](../../tests/addon/test-indoor-ledges.lua) check every floor for nearby paths that are far apart on foot. See the [calibration report](staircases.md) for results. |
| Did the position drift or did the floor change? | [The v3.16.0 investigation](indoor-position.md) compares missing samples, teleports and fixed starting points across releases. [Movement](../../tests/addon/test-indoor-position.lua) covers native coordinates, minimap rotation, pings and death. [Floor selection](../../tests/addon/test-indoor-floors.lua) isolates room labels and overlapping floors. |
| Can the guide locate me after a summon or reload? | [Recovery simulations](indoor-position.md#automatic-recovery) compare measured and estimated movement in all 74 instances. [Motion events](../../tests/addon/test-indoor-motion.lua) cover summon acceptance, movement spells and teleporter targets. |
| Why do the route dots double back? | [Routing](../../tests/addon/test-indoor-routing.lua) follows the shipped graph to bosses and exits, including [Taragaman’s east bridge](ragefire-bridge.md), Oggleflint’s ledges and Karazhan’s Gatehouse. [Terrain](../../tests/addon/test-indoor-terrain.lua) and [floor art](../../tests/addon/test-floor-art.lua) check walkable areas and marker placement. |
| Did the map and tracker agree? | [Map events](../../tests/addon/test-route.lua) exercise map controls, previews, floor changes and the player arrow. [Pointer](../../tests/addon/test-pointer.lua) checks bearings, distances and target selection. |
| Why does exploration suggest a farther stop first? | [Zone routes](../../tests/addon/test-zone-route.lua) compare 61 complete discovery routes with nearest-first travel and check equal-length finishes against the nearest pending discovery in another zone. [Map events](../../tests/addon/test-route.lua) replay Netherstorm, browsing and flights through the Twisting Nether. |
| How do I check the way out after a clear? | [Exit routes](exits.md) cover alternate doors, portals, one-way drops and transfers back to a raid entrance. |
| Why was a boss skipped or credited twice? | [Instance visits](../../tests/addon/test-instances.lua) replay deaths, alternate encounters, re-entry and lockout changes. [Repeat runs](../../tests/addon/test-dungeon-runs.lua) and [achievement markers](../../tests/addon/test-indoor-credit.lua) cover separate credit rules. |
| Is the wrong loot showing? | [Loot modes](loot-modes.md) covers the 24 native Wrath maps, Onyxia, Burning Crusade dungeons, boss selection and independent size and difficulty controls. |
| Did the loot or portrait change? | [Boss portraits](../../tests/addon/test-boss-info.lua) and [loot tooltips](../../tests/addon/test-loot-ui.lua) simulate cache responses. [Drop estimates](../../tests/addon/test_loot_rates.py) use small synthetic loot tables. |
| Did a pin or destination go missing? | [Outdoor routes](../../tests/addon/test-route.lua) cover map scale, zone and continent pins, filter combinations and re-entry. [Outland](../../tests/addon/test-outland-exploration.lua) and [Northrend](../../tests/addon/test-northrend-exploration.lua) cover discovery credit. |
| Why did my selection change? | [Options](../../tests/addon/test-options.lua), [command controls](../../tests/addon/test-override-controls.lua) and [saved overrides](../../tests/addon/test-overrides.lua) exercise activity filters, resets and per-character choices. |

The Lua suites exercise add-on code with simulated client inputs. They cannot verify server-specific event timing, live movement accuracy or rendering. Record in-game observations separately.

## Compare memory and package size

Use the same [memory benchmark](../../tools/addon/measure-memory.lua) and Lua executable for both builds. Pass the earlier build’s extracted add-on directory to the first command.

```sh
lua5.1 tools/addon/measure-memory.lua /path/to/previous/AzerothRoutes
lua5.1 tools/addon/measure-memory.lua
```

Compare matching stages in KiB, especially **Karazhan**, **Outside again** and **After 10 more cycles**. The script reports retained Lua memory after collection and simulated UI object counts. Peak usage, native frames and graphics memory require client measurements. Compare ZIP bytes separately with `wc -c` on the two archives.

## Preserve a new case

For an in-game failure on a published stable version, [find or file the issue first](../../CONTRIBUTING.md#track-an-in-game-bug-in-a-stable-release). Link the simulation to the issue and record the in-game retest there. Snapshot-only failures stay in the test or PR discussion.

1. Copy the [report template](template.md) into this directory or extend an existing report. Link the report here. Record the baseline tag, exact inputs, expected outcome and first point of failure.
2. Keep the smallest reproducible case in [tests/addon/](../../tests/addon/). Follow the [test placement guide](../../tests/README.md) for filenames and release checks. Put shared inputs in `tests/addon/fixtures/` and resolve their paths relative to the test script so they work against an extracted ZIP. Leave raw recordings and generated logs out of Git.
3. Run `python3 tools/releases/build.py` before publishing. It runs the Python checks in both test folders, then runs `tests/addon/test-*.lua` against both source and the installed ZIP. Pass `--lua /path/to/lua` if needed. Run the memory comparison separately.
4. Commit the report, tests and related changes together. To revisit a decision, run `git log --oneline -- docs/simulations/ tests/` and inspect the relevant commit with `git show`.
