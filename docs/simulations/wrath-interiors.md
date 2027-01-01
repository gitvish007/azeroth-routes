# Wrath route and loot checks

The guide adds 50 plans across 16 dungeons and eight raids. Onyxia’s Lair already had an atlas entry and shares it with the Wrath filter. Each of the 125 new encounter pins uses the same primary NPC and mode tables as the boss menu. A menu can show more encounters than a live run because it includes Heroic-only bosses and alternative spawns.

## Repeat the checks

From the repository root, use Lua 5.1. The shipped data is sufficient for these checks. The [offline build instructions](../../tools/addon/README.md#wrath-terrain) cover changes to the geometry.

```sh
lua5.1 tests/addon/test-wrath-paths.lua
lua5.1 tests/addon/test-wrath-events.lua
lua5.1 tests/addon/test-route.lua
lua5.1 tests/addon/test-boss-info.lua
lua5.1 tests/addon/test-loot-ui.lua
lua5.1 tests/addon/test-options.lua
python3 tools/releases/build.py
```

| Scenario | What the simulator checks |
| --- | --- |
| Player stands at each encounter | [Paths](../../tests/addon/test-wrath-paths.lua) projects native coordinates into each plan, including the reversed levels of Azjol-Nerub and the two Icecrown wings that share level 5. |
| Walk from entrance to skull and return | Every approach ends within ten yards of its marker. Walkable edges stay on the terrain. A separate graph traversal checks which destinations require a transfer or an uncertain crossing. Both directions are tested for graph connectivity. One-way drops still need an alternate exit in game. |
| Player stands under the Trial arena | The lower arrival overlaps Lord Jaraxxus in the arena above. Both map and tracker report **Boss above** and omit a walking distance through the collapsed floor. See also [Rattlegore and Jandice](scholomance.md) for levels on a single plan. |
| A boss surrenders, a rescue ends or a vehicle dies | [Scripted victories](../../tests/addon/test-wrath-events.lua) replays combat-log arguments, duplicate notifications, alternate casters, faction and difficulty variants and unrelated casts. The test checks visit credit separately from permanent achievements. |
| Loot changes while browsing | [Map events](../../tests/addon/test-route.lua) tests previews, live skulls and the built-in map. [Loot modes](loot-modes.md) checks size, difficulty, menu changes and the dressing room. |

## Built-in map overlays

[Map events](../../tests/addon/test-route.lua) replays 51 native views for the 24 Wrath maps. The test checks the projected centers of all 125 boss pins, both Icecrown wings on level 5, the Naxxramas overview and the approach to Stratholme. It also changes floor while inspecting loot, selects a boss on a different floor and zooms out. A separate pass checks the original gold title on all 163 add-on plans with the client's map selection disabled.

Use the same terrain adjustment as the [3.3.5 world map](https://github.com/tekkub/wow-ui-source/blob/3.3.5/FrameXML/WorldMapFrame.lua#L235-L244). Where the terrain occupies the first dropdown row, subtract one before indexing the bounds. The [position replay](../../tests/addon/test-wrath-paths.lua) runs the inverse transform with this offset. The entrance locations for Utgarde Pinnacle, the Stratholme city map and the Violet Hold fall outside their native plans. The overlay omits off-map entrances.

### Frostmourne

Icecrown's eighth client level has coordinates but no route of its own. The eighth add-on plan is the Frozen Throne on client level 7. Reusing that plan, or opening the player's current plan over the game map, would show the wrong floor.

1. Open Icecrown from another zone with the map still visible. Confirm that the client selects Icecrown and only its own floor menu remains.
2. Select Lady Deathwhisper. Change the client level from 1 to 8, repeat the map event, then return to 1. On level 8 the route, pins, tooltip and map update timer should disappear. The selection and dots return on level 1. Repeat in an outdoor preview with loot open.
3. Keep returning the last Lower Citadel player coordinates on level 8. The position replay checks that browsing Frostmourne leaves the player in place. Also try an unknown level on each Wrath map. The client keeps control of the map. If the client cannot open the instance at all, the add-on plan remains available.

## Snapshot.25 measurements

The local build passed 45 Python tests and 24 Lua suites. The suites ran on the source and again on the extracted ZIP. Regenerating the Wrath data and all 50 textures produced identical files.

| Local measurement | Snapshot.24 | Snapshot.25 |
| --- | ---: | ---: |
| ZIP size in bytes | 49,110,109 | 55,001,787 |
| Packaged files | 154 | 206 |
| Lua memory after load in KiB | 2,684.3 | 3,040.2 |
| Lua memory after ten more visit cycles in KiB | 3,680.3 | 4,035.9 |

The [Lua benchmark](../../tools/addon/measure-memory.lua) repeats Ragefire Chasm and Karazhan for comparison with earlier snapshots. Both builds ended with 1,702 simulated UI objects. These numbers exclude native frames and graphics memory.

## Snapshot.26 measurements

The 45 Python tests and 24 Lua suites passed, including the second Lua run on the installed ZIP. The new ZIP contains 207 files and weighs 55,030,087 bytes, an increase of 28,300 bytes. The same benchmark measured 3,055.6 KiB on load and 4,052.1 KiB after ten more visits. It does not measure a live client rendering the native map.

## Snapshot.27 measurements

All 45 Python tests passed. All 24 Lua suites passed on both the source and the installed ZIP. Removing the title texture brought the package down to 206 files and 55,005,298 bytes, 24,789 bytes smaller than snapshot.26. The Lua benchmark measured 3,060.7 KiB on load and 4,055.7 KiB after ten more visits, increases of 5.1 and 3.6 KiB respectively. It finished with 1,702 simulated UI objects.

## In-game checks

1. Middle-click an Icecrown entrance, right-click Lord Marrowgar, check both boxes and inspect Lady Deathwhisper. Go back to **World map** and open Icecrown again. Expect 10-player Normal. Repeat with Shift-middle-click and the **Boss loot** menu.
2. Enter with **Internal maps** enabled. Compare the map and tracker before and after a lift, a portal or a drake flight. Check whether the client changes the floor and whether the marker follows it. In Icecrown, check the return from the Royal Quarters to the Frostwing Halls.
3. In Icecrown, select Frostmourne, then The Lower Citadel. Verify that the game keeps its selected floor with no duplicate menu or **Instance map** button. Compare the boss tooltip and loot with the [active difficulty](loot-modes.md#live-difficulty).
4. For a scripted victory, record the encounter, difficulty, caster and spell ID if available. Compare the skull and next target before and after leaving the instance. A realm may omit a victory signal. Proximity alone should never grant credit.

The simulator checks the packaged graph and synthetic client events. It cannot prove door states, which way a group actually travels, server broadcasts or live client frame layering. Approximate arena floors and flight destinations need particular attention.
