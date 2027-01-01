# Staircases and floor transitions

[Simulation handbook](README.md) · [Baseline snapshot.21](https://github.com/gitvish007/azeroth-routes/releases/tag/v3.16.0-snapshot.21) · [Map data](../../tools/addon/README.md#terrain)

## What failed

Karazhan’s Gatehouse showed how a stair and the corridor beneath it can share the same horizontal coordinates. Picking the closest corridor can make the dots double back, leave the marker on the wrong floor or hide it beyond the edge of the artwork. The initial snapshot.21 audit also found wrong arrival floors in Scholomance, Sunwell Plateau, Black Temple and the Temple of Atal’Hakkar.

The guide now recognizes an approach near a mapped landing, follows consecutive bends in either direction and changes floor at the far landing. Room labels still take precedence in Karazhan where they agree with the terrain. The four existing Gatehouse lanes keep their own handling. A stationary point or a jump of more than 15 yards cannot establish a motion match.

## Repeat the checks

From the repository root, use Lua 5.1 and Python 3.9 or later. No client, downloaded tiles or network access are needed for these commands.

```sh
lua5.1 tests/addon/test-indoor-transitions.lua --report
lua5.1 tests/addon/test-indoor-position.lua
lua5.1 tests/addon/test-indoor-ledges.lua
lua5.1 tests/addon/test-indoor-routing.lua
lua5.1 tests/addon/test-route.lua
python3 tools/releases/build.py --lua lua5.1
```

The build automatically checks the generated data and replays the routes on source and again against the extracted ZIP. The optional `--report` switch adds a comparison with motion matching disabled. The report prints a row for each route that failed in either mode. A failure with matching enabled includes the step length, offset and expected and observed floor numbers.

## Snapshot.22 results

[Route replay](../../tests/addon/test-indoor-transitions.lua) takes the shipped planner’s routes and inserts full-resolution reference walks between floor endpoints. The selector receives horizontal movement and the starting floor. It receives no elevation, room name or boss hint. Both comparison columns use the same planner, route lengths and movement samples. This isolates motion matching. It does not compare two different ZIPs.

| Progression leg | Wrong arrival floor without matching | With matching |
| --- | ---: | ---: |
| Scholomance · Ras Frostwhisper → Instructor Malicia | 15 / 15 | 0 / 15 |
| Sunwell Plateau · Eredar Twins → M’uru | 15 / 15 | 0 / 15 |
| Black Temple · Mother Shahraz → Illidari Council | 15 / 15 | 0 / 15 |
| The Temple of Atal’Hakkar · Zolo → Jammal’an and Ogom | 12 / 15 | 0 / 15 |
| Karazhan · Opera Hall → The Curator | 15 / 15 | 0 / 15 |
| All other progression and entrance/exit trials | 8 / 1,130 | 0 / 1,130 |
| **All route trials** | **80 / 1,205** | **0 / 1,205** |

- The 65 cross-floor progression legs each get 15 trials. Sample spacing is capped at 0.5, 1 or 2 yards. Each spacing is tested on center and with a constant one-yard offset in each cardinal direction. The remaining 230 trials cover cross-floor trips from entrances to bosses and back. Same-floor trips, nearby bearings, lifts and gaps are excluded from that count.
- All 124 generated walks passed in both directions. Each of the 248 direct crossings ended on the intended floor with exactly one change. The [position sampler](../../tests/addon/test-indoor-position.lua) also completed all 248 using only simulated facing and speed at 100 ms intervals and finished within 0.1 yard of each reference endpoint.
- The [ledge test](../../tests/addon/test-indoor-ledges.lua) exercised approach, sideways displacement and reversal on each of 113 plans. On 34 plans, including seven single-plan instances, it found nearby corridors separated by a long walk. A wall can also cause that pattern.
- [Sethekk Halls](../../tests/addon/test-indoor-position.lua) checks both directions, hovering a different boss, opening the map midway, turning back and teleporting. The longer of two valid flights must still guide forward. The [map test](../../tests/addon/test-route.lua) checks the marker at the cropped edge, floor handoff and release of decoded bends. [Gatehouse tests](../../tests/addon/test-indoor-routing.lua) include ascent, descent and the path underneath.
- The full build passed 45 Python tests and 21 Lua suites on each of source and extracted ZIP.

## Coverage of all 50 instances

A walking link can represent stairs, a ramp or a passage between two drawn plans. Counts describe connections in the route graph. Several connections can share the same physical stair.

| Instance | Generated links | Instance | Generated links |
| --- | ---: | --- | ---: |
| Shadowfang Keep | 2 | Dire Maul | 4 |
| The Deadmines | 1 | Blackwing Lair | 3 |
| Wailing Caverns | 3 | Temple of Ahn’Qiraj | 2 |
| Blackfathom Deeps | 1 | Karazhan | 12 |
| Uldaman | 1 | The Battle for Mount Hyjal | 2 |
| Gnomeregan | 11 | The Blood Furnace | 2 |
| The Temple of Atal’Hakkar | 5 | Hellfire Ramparts | 1 |
| Blackrock Spire | 2 | The Arcatraz | 7 |
| Blackrock Depths | 9 | Sethekk Halls | 2 |
| Scholomance | 7 | Black Temple | 36 |
| Stratholme | 2 | Sunwell Plateau | 5 |
| Maraudon | 3 | Magisters’ Terrace | 1 |

**Two multi-plan exceptions.** The Mechanar uses a lift. Scarlet Monastery has separate wings. Both retain their dedicated routing checks. No stair is drawn between disconnected plans.

**The 24 single-plan instances** get ledge and routing checks without extra crossing data. These are Auchenai Crypts, Gruul’s Lair, Magtheridon’s Lair, Mana-Tombs, Molten Core, Old Hillsbrad Foothills, Onyxia’s Lair, Ragefire Chasm, Razorfen Downs, Razorfen Kraul, Ruins of Ahn’Qiraj, Serpentshrine Cavern, Shadow Labyrinth, The Black Morass, The Botanica, The Eye, The Shattered Halls, The Slave Pens, The Steamvault, The Stockade, The Underbog, Zul’Aman, Zul’Farrak and Zul’Gurub.

## Rebuild the calibration

1. When navigation geometry, floor masks or graph endpoints change, use the [pinned tiles](../../tools/addon/README.md#terrain) outside the repository. [The exporter](../../tools/addon/trace-transitions.py) verifies tile checksums, matches each landing to a polygon on its floor, then searches connected polygons with a vertical weight of 1.3. The [reference file](../../tests/addon/fixtures/transitions.tsv) contains 5,564 west, north and elevation triples in yards. Use `--check` alone to compare a local tile set with the committed fixture without replacing it.
2. Run [the calibration generator](../../tests/addon/support/calibrate.lua) from the root. If only the simplification or encoding changed, skip the Python exporter. The generator checks both endpoints, simplifies horizontal bends to a two-yard tolerance before rounding, and packs signed deltas in tenths of a yard. Do not edit [TransitionData.lua](../../AzerothRoutes/TransitionData.lua) by hand.
3. Review changed routes and counts. Investigate any missing landing or newly skipped leg before updating coverage assertions. Rerun the checks above and commit the fixture, generated data, test and report together.

```sh
python3 tools/addon/trace-transitions.py /path/to/mmaps --lua lua5.1
python3 tools/addon/trace-transitions.py /path/to/mmaps --lua lua5.1 --check
lua5.1 tests/addon/support/calibrate.lua --write
lua5.1 tests/addon/test-indoor-transitions.lua --report
python3 tools/releases/build.py --lua lua5.1
```

## Size and retained memory

The two locally built ZIPs were extracted separately and measured with the same [Lua 5.1 benchmark](../../tools/addon/measure-memory.lua). See the [comparison commands](README.md#compare-memory-and-package-size). The game receives compact paths and the [motion matcher](../../AzerothRoutes/IndoorTravel.lua). Only the current visit indexes its landings. The guide expands nearby paths and releases bends after moving away. It records no movement history in saved variables.

| Measurement | Snapshot.21 | Snapshot.22 | Change |
| --- | ---: | ---: | ---: |
| ZIP bytes | 49,030,613 | 49,039,522 | +8,909 |
| Installed bytes | 261,696,589 | 261,721,837 | +25,248 |
| Loaded, KiB | 2,290.4 | 2,322.4 | +32.0 |
| Karazhan, KiB | 3,627.1 | 3,667.6 | +40.5 |
| Outside again, KiB | 3,220.6 | 3,252.6 | +32.0 |
| After ten more cycles, KiB | 3,220.8 | 3,252.8 | +32.0 |

The UI object count stayed at 1,698 in both runs after ten cycles. These figures measure retained Lua allocations with simulated frames. Native memory, texture usage and peak allocation require a live client.

## When to use an in-game check

The replay uses the same geometry as the calibration, at higher resolution. It verifies the logic and catches regressions. It cannot prove that the server’s doors, actual player movement, minimap drift or room changes match the reference walk. A correct arrival alone cannot rule out a brief detour midway.

For a short spot check, try the approach to Instructor Malicia in Scholomance or the Eredar Twins to M’uru in Sunwell Plateau. Pause on a bend, open the map and turn around. Check that the marker stays visible, the route follows the same passage and the floor settles at the landing. If a discrepancy appears, record the instance, direction, boss, room label and first incorrect point. Add the smallest reproduction to the relevant test and update this report.
