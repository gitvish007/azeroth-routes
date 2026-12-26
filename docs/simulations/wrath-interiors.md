# Wrath route and loot checks

The guide adds 50 plans across 16 dungeons and eight raids. Onyxia’s Lair already had an atlas entry and shares it with the Wrath filter. Each of the 125 new encounter pins uses the same primary NPC and mode tables as the boss menu. A menu can show more encounters than a live run because it includes Heroic-only bosses and alternative spawns.

## Repeat the checks

From the repository root, use Lua 5.1. The shipped data is sufficient for these checks. The [offline build instructions](../../tools/README.md#wrath-terrain) cover changes to the geometry.

```sh
lua5.1 tests/test-wrath-paths.lua
lua5.1 tests/test-wrath-events.lua
lua5.1 tests/test-route.lua
lua5.1 tests/test-loot-ui.lua
lua5.1 tests/test-options.lua
python3 tools/build.py
```

| Scenario | What the simulator checks |
| --- | --- |
| Player stands at each encounter | [Paths](../../tests/test-wrath-paths.lua) projects native coordinates into each plan, including the reversed levels of Azjol-Nerub and the two Icecrown wings that share level 5. |
| Walk from entrance to skull and return | Every approach ends within ten yards of its marker. Walkable edges stay on the terrain. A separate graph traversal checks which destinations require a transfer or an uncertain crossing. Both directions are tested for graph connectivity. One-way drops still need an alternate exit in game. |
| Player stands under the Trial arena | The lower arrival overlaps Lord Jaraxxus in the arena above. Both map and tracker report **Boss above** and omit a walking distance through the collapsed floor. See also [Rattlegore and Jandice](scholomance.md) for levels on a single plan. |
| A boss surrenders, a rescue ends or a vehicle dies | [Scripted victories](../../tests/test-wrath-events.lua) replays combat-log arguments, duplicate notifications, alternate casters, faction and difficulty variants and unrelated casts. The test checks visit credit separately from permanent achievements. |
| Loot changes while browsing | [Map events](../../tests/test-route.lua) tests previews, live skulls and the built-in map. [Loot modes](loot-modes.md) checks size, difficulty, menu changes and the dressing room. |

## Snapshot.25 measurements

The local build passed 45 Python tests and 24 Lua suites. The suites ran on the source and again on the extracted ZIP. Regenerating the Wrath data and all 50 textures produced identical files.

| Local measurement | Snapshot.24 | Snapshot.25 |
| --- | ---: | ---: |
| ZIP size in bytes | 49,110,109 | 55,001,787 |
| Packaged files | 154 | 206 |
| Lua memory after load in KiB | 2,684.3 | 3,040.2 |
| Lua memory after ten more visit cycles in KiB | 3,680.3 | 4,035.9 |

The [Lua benchmark](../../tools/measure-memory.lua) repeats Ragefire Chasm and Karazhan for comparison with earlier snapshots. Both builds ended with 1,702 simulated UI objects. These numbers exclude native frames and graphics memory.

## In-game checks

1. Middle-click an Icecrown entrance, right-click Lord Marrowgar, check both boxes and inspect Lady Deathwhisper. Go back to **World map** and open Icecrown again. Expect 10-player Normal. Repeat on the built-in map with Shift-middle-click.
2. Enter with **Internal maps** enabled. Compare the map and tracker before and after a lift, a portal or a drake flight. Check whether the client changes the floor and whether the marker follows it. In Icecrown, check the return from the Royal Quarters to the Frostwing Halls.
3. For a scripted victory, record the encounter, difficulty, caster and spell ID if available. Compare the skull and next target before and after leaving the instance. A realm may omit a victory signal. Proximity alone should never grant credit.

The simulator checks the packaged graph and synthetic client events. It cannot prove door states, which way a group actually travels, server broadcasts or live client frame layering. Approximate arena floors and flight destinations need particular attention.
