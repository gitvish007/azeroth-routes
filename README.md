# Azeroth Routes

A World of Warcraft 3.3.5a add-on that points to the nearest unfinished exploration area in Kalimdor, the Eastern Kingdoms, Outland and Northrend. Kalimdor, the Eastern Kingdoms and Outland also have dungeon and raid routes. The add-on detects your continent and reads your character’s Wrath achievement credit.

## Install

Download the add-on ZIP under **Assets** on the [latest GitHub release](https://github.com/gvishaal7/azeroth-routes/releases/latest).

Exit WoW and extract the `AzerothRoutes` folder into `Interface/AddOns/`. Check that the manifest is at `Interface/AddOns/AzerothRoutes/AzerothRoutes.toc`. Enable **Azeroth Routes** at character selection.

At login and after `/reload`, a chat message shows the installed version and the settings and help commands. Type `/aroute` to open your continent map. Click the tracker or type `/aroute next` to open your next stop’s zone map. Type `/aroute help` for the full command list.

## Pick what to track

Click the **Azeroth Routes minimap icon** or type `/aroute options` to open the route window. Left-drag the icon around the rim to move it. Its position is saved for this character. Each tab shows up to 14 entries per list, with the activity’s **Track** checkbox on the first row and the continent or expansion choices below it. You can track several activities at once and switch tabs without changing what the arrow follows.

- **Exploration** shows **Continent → Region → Area**. With only Kalimdor checked, you can browse its regions and areas even when **Track exploration** is off. Select a region to change progress for every area in it.
- **Dungeons** and **Raids** show **Expansion → Dungeon** and **Expansion → Raid**. They share the expansion checkboxes. Check the expansions you want to browse, then select one in the first column to see its instances. Search works within the checked expansions even when tracking is off.

Completed entries stay in settings. Select one and choose **Reset / redo** to put it back on the map when its tracking filters are enabled. **Mark done** removes its pin. **Use achievement** restores the progress reported by your character.

## Follow the navigation window

By default, the tracker checks unfinished stops as you move and gives priority to those on your current landmass. In Thunder Bluff, for example, it picks Wailing Caverns before Ragefire Chasm when both are unfinished. Zone and continent maps show the remaining tracked stops, including queued repeats. Pins keep their original numbers when nearby stops disappear. Alternate entrances follow their dungeon’s status.

| Click a pin | Left-click | Right-click |
| --- | --- | --- |
| Continent map | Open its zone map | Open its zone map |
| Zone map | Make it your current destination | Mark it done |

You can also select an area, dungeon, or raid in the route window and click **Make current**. Its pin stays on both map views even if you turn off tracking for that activity or uncheck its continent or expansion. The tracker follows it across map changes and logins. Click the tracker or type `/aroute next` to see its pin. For a destination on another continent, the tracker names the continent and starts giving a bearing once you arrive.

When your character earns the discovery or instance credit, the tracker returns to the nearest unfinished stop under your filters. **Reset Navigation** releases your current destination immediately. **Global Reset** clears this character’s manual completions, repeat attempts, and current destination across all continents, then rebuilds the route from achievement credit. To revisit a finished area, choose **Reset / redo**, then **Make current**. Reaching its waypoint within 7 yards completes an already credited exploration repeat.

You can keep another continent or zone open on the world map. If the client stops reporting live coordinates, the arrow can use your last position in your current zone or an estimated bearing from its center. From Eversong Woods it can point toward Stratholme or Zul’Mashar in Eastern Plaguelands. Straight-line yardage appears with a live position on the same terrain as the target. Across separate travel regions, follow the bearing and consult the pin’s travel notes for the crossing.

The window starts locked and still opens the target map when clicked. To move it, type `/aroute unlock`, drag it into place and type `/aroute lock`. **Reset position** in settings or `/aroute reset` enables tracking and restores the window near the top center of the screen. Your filters and completion progress are preserved.

Entering a dungeon or raid puts navigation in standby. The map overlay and arrow disappear, position polling and full achievement scans stop, and the add-on releases its active route texture. A lightweight combat listener can record queued repeats of the current instance type. On exit the add-on refreshes credit and resumes your saved visibility and categories.

## Classic raids

| Continent | Raid entrances |
| --- | --- |
| Kalimdor | Onyxia’s Lair, Ruins of Ahn’Qiraj (AQ20), Temple of Ahn’Qiraj (AQ40) |
| Eastern Kingdoms | Molten Core, Blackwing Lair, Zul’Gurub |

Onyxia’s original raid location hosts the level 80 encounter in Wrath. The tracker accepts an earned level 60 clear or the 10- or 25-player achievement. Naxxramas is in Northrend in this client. [Blizzard’s Onyxia update](https://worldofwarcraft.blizzard.com/en-us/news/23969410/heed-the-call-of-the-crusade-update-raid-dungeons-now-live) · [Naxxramas in Wrath](https://worldofwarcraft.blizzard.com/en-us/news/23837381/wrath-classic-naxxramas-eye-of-eternity-and-obsidian-sanctum-now-live)

## Burning Crusade

| Continent | Dungeons | Raids |
| --- | --- | --- |
| Outland | 13 across Hellfire Citadel, Coilfang Reservoir, Auchindoun, and Tempest Keep | Magtheridon’s Lair, Serpentshrine Cavern, Black Temple, The Eye, Gruul’s Lair |
| Kalimdor | Old Hillsbrad Foothills (#269), The Black Morass (#270) | The Battle for Mount Hyjal |
| Eastern Kingdoms | Magisters’ Terrace (#3) | Karazhan, Zul’Aman, Sunwell Plateau |

### Explore Outland

In `/aroute options`, select **Exploration** and **Continent → Outland**. To track only Outland exploration from chat, enter `/aroute filter exploration` followed by `/aroute continent outland`. While outdoors in Outland, the arrow points to the nearest area your character still needs. When WoW grants exploration credit, the tracker advances. A completed zone achievement clears all its stops.

Outland includes 137 exploration areas across Hellfire Peninsula, Zangarmarsh, Terokkar Forest, Nagrand, Blade’s Edge Mountains, Netherstorm and Shadowmoon Valley. Shattrath City counts toward Explore Terokkar Forest. Pins **1–18** identify the original dungeon and raid entrances. Pins **19–155** identify exploration stops. Type `/aroute outland` for the continent overview or `/aroute next` for your target’s zone map.

Each waypoint was checked against the outdoor terrain area IDs accepted by its Wrath exploration criterion. [Build 12340 terrain data](https://github.com/Elwynsiaa/data/tree/cefe45546e001f7745022479912dd140861a3647/maps)

The expansion filter uses each instance’s original expansion. Onyxia appears under Classic and The Culling of Stratholme appears under Wrath.

## Explore Northrend

In `/aroute options`, select **Exploration** and **Continent → Northrend**. To track Northrend exploration alone, enter `/aroute filter exploration`, then `/aroute continent northrend`. Open the numbered overview with `/aroute northrend`, or click the tracker to see your nearest unfinished area on its zone map.

The 131 pins cover the nine zone achievements for **Explore Northrend**. The arrow skips areas your character has discovered and advances when WoW awards the next criterion. Named landmarks such as Utgarde Keep, Ulduar and Icecrown Citadel use outdoor exploration credit. [Explore Northrend](https://www.wowhead.com/wotlk/achievement=45/explore-northrend)

## Repeat a dungeon or raid

Type `/aroute redo "Ragefire Chasm"` or select the dungeon in the route window and click **Reset / redo**. Killing Taragaman the Hungerer on the repeat completes the objective. The tracker shows the next stop when you leave the instance. First clears use the character’s earned achievement or wing criteria. Repeats use fresh encounter credit seen by the add-on. Use `"Scarlet Monastery"` for all four wings or `"Scarlet Monastery Library"` for just the Library.

| Command | What it does |
| --- | --- |
| `/aroute help` | Print one bullet per command in chat. |
| `/aroute next` | Open the map at the current target. |
| `/aroute expansion tbc` | Select Burning Crusade instances. Other presets are `classic`, `wrath`, `all`, and `none`. |
| `/aroute continent northrend` | Select Northrend exploration. Other presets are `ek`, `kalimdor`, `outland`, `all`, and `none`. |
| `/aroute filter raids` | Track only raids. Other presets are `dungeons`, `exploration`, `all`, and `none`. Use the checkboxes for a mix. |
| `/aroute redo "Molten Core"` | Queue a repeat. Your group’s Ragnaros kill completes it. |
| `/aroute redo "Ragefire Chasm"` | Reopen a dungeon, even with an earned achievement. |
| `/aroute done "Ragefire Chasm"` | Mark it complete manually. |
| `/aroute auto "Ragefire Chasm"` | Remove the override and use earned achievement credit. |
| `/aroute redo zone "Durotar"` | Reopen the zone’s exploration stops. The same syntax accepts `done` and `auto`. |

Names work across all four continents. Shift-right-click a zone-map pin to restore achievement tracking for that stop. Reopen a finished stop from its settings tab or with `/aroute redo "name"`.

## Build and test

Run `python3 tools/package.py` from the repository to create an installable ZIP under `dist/`. Run the Lua 5.1 tests from the repository root.

```sh
for test in tests/test-*.lua; do lua5.1 "$test" || exit 1; done
```

The routes track 937 objectives across 879 exploration stops, 43 dungeon entrances and 15 raid entrances. The add-on matches character credit by the numeric achievement and criterion IDs from Wrath build 12340. Expanded map controls, dungeon wing rules, and travel instructions are in [the in-game add-on guide](AzerothRoutes/README.txt).
