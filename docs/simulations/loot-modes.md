# Boss loot and difficulty controls

Run these checks from the repository root with Lua 5.1. The shipped catalog is sufficient. Only [regeneration](../../tools/addon/README.md#loot-catalog-and-drop-rates) requires SQL and DBC inputs.

```sh
lua5.1 tests/addon/test-loot-data.lua
lua5.1 tests/addon/test-loot-ui.lua
lua5.1 tests/addon/test-boss-info.lua
lua5.1 tests/addon/test-instances.lua
lua5.1 tests/addon/test-wrath-paths.lua
lua5.1 tests/addon/test-options.lua
lua5.1 tests/addon/test-route.lua
python3 -m unittest discover -s tests -p test_loot_rates.py
```

## What each test checks

- [Catalog](../../tests/addon/test-loot-data.lua) enumerates the route directory and every supported mode. It checks 16 Burning Crusade dungeon menus, Onyxia’s atlas pin and 125 encounters shared by the 24 Wrath previews and built-in maps. Four dungeon encounters only have Heroic loot. The resulting 290 new lists must have distinct entries, valid odds, names and icons. Each source’s list uses the same ordering for items and rates.
- [Loot window](../../tests/addon/test-loot-ui.lua) uses a small synthetic catalog with different drops in each mode. It checks the initial selection even inside a Heroic instance, toggles each checkbox separately, changes bosses, resets pagination, reopens the window and moves between the map and dressing room. Keep the item cache empty for the first hover.
- [Options](../../tests/addon/test-options.lua) checks that browsing leaves the saved destination and credit alone. [Map events](../../tests/addon/test-route.lua) open the loot window on each built-in map, change pins in Icecrown Citadel, switch bosses in a live Halls of Stone visit and check both zoom-out paths. Trial of the Champion and Trial of the Crusader share a map filename. Test their adjacent area IDs with the two client offsets. Simulate a login inside the instance with outdoor navigation suspended.
- [Probability estimates](../../tests/addon/test_loot_rates.py) check grouped draws and conditional references. For a new encounter, check a specific item against the pinned sources and assert its presence and absence in the relevant lists. Never infer drop rates from a single recording.

## Outdoor health previews

Open Icecrown Citadel from outside. Lord Marrowgar starts at `7m (10n)`. Check **25-player** and **Heroic**, close loot and hover over Lady Deathwhisper. Her health should read `26.8m (25h)`. Zoom out and reopen the preview to check the reset. Ulduar shows only the raid size. Hellfire Ramparts shows `(n)` or `(h)`. Fixed-mode instances have no suffix. Repeat inside an instance and confirm that changing loot leaves the live stats alone.

## Live difficulty

Follow the [3.3.5 minimap's difficulty indicator](https://github.com/tekkub/wow-ui-source/blob/3.3.5/FrameXML/Minimap.lua#L458-L488). The [catalog replay](../../tests/addon/test-wrath-paths.lua) checks the active mode for each of 32 dungeons and 9 raids with no active route. The simulated Icecrown visit starts with a 10-player save at difficulty 1. The separate dynamic mode is 1 for Heroic. [Map events](../../tests/addon/test-route.lua) exercises the real tooltip and loot window before a target exists.

| Scenario | Expected result |
| --- | --- |
| Hover over Lady Deathwhisper in 10 Heroic | 6.7m health, 3.3m mana. Only Heroic is checked on opening loot. |
| Check 25-player and receive an unchanged save update | The selection survives switching bosses. The update causes no extra loot lookup. |
| Switch the raid to Normal and fire `PLAYER_DIFFICULTY_CHANGED` | The open tooltip reads 3.3m health. Both boxes clear. Marrowgar's kill and the original save difficulty survive. |
| Simulate a 25 Heroic report via `UPDATE_INSTANCE_INFO` | Both boxes are checked. Deathwhisper has 26.8m health. |
| Enter Heroic Hellfire Ramparts and inspect Omor | 82.6k health and 16.5k mana. Only the Heroic control is available and it is checked. |
| Disable indoor guidance in Heroic Halls of Stone | **Boss loot** still opens on Heroic. |

[Boss tooltips](../../tests/addon/test-boss-info.lua) checks all four Deathwhisper variants, both dungeon modes and the live unit override. These figures are estimates from the bundled templates. Actual server values can differ.

## In-game checks

Start with **Boss loot** in `/aroute options` or on a Wrath map. In The Ruby Sanctum, choose Halion and check the following item IDs. Each belongs to just one mode.

| 25-player | Heroic | Mode | Item |
| --- | --- | --- | --- |
| Off | Off | 10 Normal | 53103 |
| On | Off | 25 Normal | 53125 |
| Off | On | 10 Heroic | 54556 |
| On | On | 25 Heroic | 54576 |

Switch bosses with both boxes checked. The selected mode should stay visible. Close loot and right-click another skull in the same instance. Both boxes should stay checked. Switch floors and repeat. Return to **World map**, reopen the preview and check that 10 Normal is selected. Repeat using Shift-middle-click for the built-in map, then zoom out. Onyxia should only offer the size checkbox. The Nexus and Sethekk Halls should only offer Heroic. Choose Anzu on Normal to see the Heroic-only message, then check Heroic for the mount. Verify that a fullscreen map, a windowed map and the standalone options window all allow boss selection. The simulator cannot check real frame stacking, texture rendering or a realm’s drop settings.

## Loot order and currency labels

The [generator](../../tools/addon/build-loot.py) checks `CurrencyTypes.dbc` before vendor costs. That keeps emblems and badges separate from exchange tokens even when a vendor accepts both. It packs items and their drop rates in the same order so an empty client cache cannot change the pages.

Open Deathbringer Saurfang in Icecrown Citadel on 25-player Normal. The first page should show five pieces of gear and all three Marks of Sanctification labeled **Token**. The second page should show Shadowfrost Shard, Emblem of Frost labeled **Currency** and Primordial Saronite labeled **Trade Goods**, in that order.

The [catalog replay](../../tests/addon/test-loot-data.lua) checks that case, the mount and quest items after the Lich King’s marks, and Lady Vashj’s recipes before the Badge of Justice. Compared with snapshot.28, 296 of 758 nonempty lists changed order. All 11,383 item and rate pairs matched within their original encounter and mode.

## Snapshot.24 measurements

All 45 Python tests passed. The 22 Lua suites passed against source and the extracted ZIP. Comparing the two ZIPs with Lua 5.1 preserved all 392 prior NPC lists, 18 group lists, 410 rate records and the seven original metadata fields on all 3,174 earlier items.

| Local measurement | Snapshot.23 | Snapshot.24 |
| --- | ---: | ---: |
| ZIP size in bytes | 49,041,554 | 49,110,109 |
| Packaged files | 154 | 154 |
| Lua memory after load in KiB | 2,330.2 | 2,684.3 |
| Lua memory after ten more visit cycles in KiB | 3,260.6 | 3,680.3 |

The [benchmark](../../tools/addon/measure-memory.lua) cycles through Ragefire Chasm and Karazhan. A longer local replay with a collection and report every five cycles held at 3,680.8 KiB and 1,702 simulated UI objects from cycles 5 through 40. The measurements exclude native frames and graphics memory.
