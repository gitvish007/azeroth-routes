# Scholomance and overlapping boss rooms

The baseline is [snapshot.22](https://github.com/gitvish007/azeroth-routes/tree/v3.16.0-snapshot.22). This case covers boss guidance within one floor plan and across different floor plans. For actual stair crossings, see the [transition replays](staircases.md). For keys, optional encounters and summons, see [encounter access](encounter-access.md).

## Evidence from the run

| Capture | Observation |
| --- | --- |
| Initial entrance | Rattlegore is selected. The Reliquary shows 0/4. |
| Before the boss | Jandice is selected at 27 yards. The Blood Steward’s southeast marker already has an X and the count is 1/4. |
| Over the skull | At 7 yards the nearby bearing replaces the corridor. The basement and the hall above it use the same plan. |
| Moving forward | At 25 yards the cyan detour returns. The first X is still present. |
| After Jandice | The map shows 2/4 and switches back to Rattlegore. |
| Closed-door recording | The plan changes near the green rug. At 1:56 the door tooltip identifies the Viewing Room Door and its key. |
| Successful approach | The player takes the side passage near the green rug, descends around 0:10 and reaches the basement. Jandice is visible around 0:31. The target switches after the fight. |

Both recordings begin after the first X appears. They do not establish which event recorded it. The [visit tests](../../tests/addon/test-instances.lua) start both with and without a separate Blood Steward kill. NPC 10503 adds Jandice once, including after duplicate combat events, a named lockout update or a reload. Her illusion 11439 is ignored. NPC 14861 has its own state. The test also checks corpse targeting. Keep this distinction when adding encounter aliases.

## Reproduce and extend

Run from the repository root with Lua 5.1.

```sh
lua5.1 tests/addon/test-boss-levels.lua
lua5.1 tests/addon/test-instances.lua
lua5.1 tests/addon/test-route.lua
lua5.1 tests/addon/test-indoor-routing.lua
python3 tools/releases/build.py --lua lua5.1
```

The [level replay](../../tests/addon/test-boss-levels.lua) starts 28 yards east of Jandice, then walks west at four offsets. The [map replay](../../tests/addon/test-route.lua) opens over the boss with recent positions 27, 17 and 9 yards east. These are synthetic approaches based on the screenshots. They are not measured player coordinates. Check the following outcomes.

- Upstairs, the cyan walking route stays visible. The tracker shows **Boss below** and aims along the corridor, including directly over the skull. The distance is the length of the mapped path, which can be longer than a player’s preferred shortcut.
- In the basement, approaching the same skull from the west allows a normal arrival. A single unconfirmed sample on the upper path shows **Check level**. Leaving the overlap restores ordinary guidance.
- A separate case walks over and under the rooms of the study on plans 3 and 4. Floor numbers alone do not determine the direction of a height change.

## Follow-up recording on snapshot.23

At 0:28 Jandice is targeted through the doorway. The tracker briefly shows **Boss below** and 374 yards before returning to 15 yards at 0:29. The later screenshot shows how little space the Headmaster’s Study instruction has between the legend and Reset run.

The level and visit tests replay a live, matching target within interaction range on the same plan. Inside the 20-yard horizontal overlap, a clear mapped bearing can replace the detour with amber guidance. A different target, a corpse, a missing range API, a gap or another floor plan must preserve the normal level checks. The client’s range test cannot establish altitude or line of sight. In game, compare the upper walkway with the basement approach, both with Jandice targeted and with no target.

The map regression checks the exact **Continue to Headmaster’s Study • upper** text, its 14-point cyan font and the space for two lines between the controls. The tracker test checks that the larger indoor detail returns to its outdoor style after leaving.

## Regenerate the data

Use the [pinned tiles](../../tools/addon/README.md#terrain) only when changing the graph, floor masks or encounter positions. The normal tests need no external tiles.

```sh
python3 tools/addon/trace-boss-levels.py /path/to/mmaps --lua lua5.1
python3 tools/addon/trace-boss-levels.py /path/to/mmaps --lua lua5.1 --check
```

The [generator](../../tools/addon/trace-boss-levels.py) matches junctions and bends to polygon centers and edge midpoints. It checks adjoining corridors when heights conflict. A short single connection can supply a height for a boss pin just off the mesh. It keeps nodes within 30 horizontal yards of the target and at least eight vertical yards apart. A positive node ID means the boss is higher. A negative one means the boss is lower. The resulting text in [InteriorData.lua](../../AzerothRoutes/InteriorData.lua) covers 99 bosses on 28 of the 50 maps reviewed. Only the active target needs a decoded lookup.

The client supplies horizontal position. Within 20 yards of a boss, [routing](../../AzerothRoutes/IndoorRouting.lua) checks the corridor, walking distance, gaps and transfers. Two levels on a shared plan need an approach from outside that radius before the guide claims a direction. A roof, wall or long route alone cannot establish one. Lifts and known staircase guidance keep priority.

## Snapshot.23 results

All 45 Python tests and 22 Lua suites passed. The Lua suites ran on source and the extracted ZIP, including 248 directed crossings, 1,205 route replays and 113 ledge walks. Compared with snapshot.22, the local ZIP grew by 2,032 bytes and still contained 154 files. The [Lua benchmark](../../tools/addon/measure-memory.lua) measured 7.8 KiB more after loading and after ten further visit cycles, and 8.8 KiB more inside Karazhan. The simulated UI object count stayed the same.

Live testing remains useful for the exact rug approach, server-specific door conditions and how quickly the client reports motion on a return trip. If a mark appears unexpectedly, capture the counter before the first library pull and the combat events through the first change.

## Rattlegore in the Great Ossuary

In snapshot.24 the player marker covered Rattlegore’s skull and the tracker showed one yard from the upper hatchling room. The two walkways share horizontal coordinates on The Reliquary plan. The old height lookup discarded ambiguous polygon centers.

The [height generator](../../tools/addon/trace-boss-levels.py) now checks adjoining corridors before accepting a height. The [visit replay](../../tests/addon/test-instances.lua) projects a living target one yard from the marker. With no trail, both surfaces show **Check level. Walkways overlap here.** and omit yardage. An approach from the upper room shows **Boss below** and more than 150 yards along the stairs. A short-range target on the lower level allows the ordinary one-yard arrival. The [level tests](../../tests/addon/test-boss-levels.lua) also check a lower approach without a target.

To verify in game, open the map over the skull before and after descending. Target Rattlegore on both levels. The client has no direct altitude reading, and a realm’s interaction range can differ from the simulated return values.
