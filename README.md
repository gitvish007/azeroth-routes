# Azeroth Routes

A World of Warcraft 3.3.5a add-on for following dungeon, raid and exploration routes in Kalimdor, the Eastern Kingdoms and Outland. It detects your character’s continent, reads Wrath achievement credit, and points to the nearest unfinished objective on your continent. Kalimdor starts at Orgrimmar. Eastern Kingdoms starts at Silvermoon. Outland’s numbered tour begins at Hellfire Citadel.

## Install

Download the add-on ZIP under **Assets** on the [latest GitHub release](https://github.com/gvishaal7/wow-dungeon-routes/releases/latest).

Exit WoW and extract the `AzerothRoutes` folder into `Interface/AddOns/`. Check that the manifest is at `Interface/AddOns/AzerothRoutes/AzerothRoutes.toc`. Enable **Azeroth Routes** at character selection. Click the tracker or type `/aroute next` to open your next stop’s zone map. Starting with v3.6, replace `/kroute` with `/aroute` in existing macros.

### Upgrading from KalimdorRoute (v3.1 or earlier)

1. With WoW closed, move the old `KalimdorRoute` add-on folder out of `Interface/AddOns/` and install `AzerothRoutes` as described above.
2. To keep manual route overrides and tracker settings, open `WTF/Account/<account>/<realm>/<character>/SavedVariables/` for each character before the first v3.2 login.
3. Copy `KalimdorRoute.lua` to `AzerothRoutes.lua` in that same directory. Keep the original as a backup. If `AzerothRoutes.lua` already exists, keep that file to retain the character’s current settings.

The add-on reads earned dungeon, raid and exploration achievements from WoW when navigation starts, even when you start with fresh settings.

## Pick what to track

Open **Interface → AddOns → Azeroth Routes**, or type `/aroute options`. Check any combination of **Dungeons**, **Raids**, and **Exploration**.

- **Dungeons or Raids** shows **Expansion**. Choose any combination of Classic, Burning Crusade and Wrath for instance entrances.
- **Exploration** shows **Continent**. Choose Eastern Kingdoms, Kalimdor or both. Eastern Kingdoms includes Eversong Woods and Ghostlands. Outland currently offers dungeon and raid entrances only.
- **Mixed activities** show both filters. To explore Eastern Kingdoms while running Classic dungeons, check **Dungeons** and **Exploration**, then select only **Classic** under Expansion and only **Eastern Kingdoms** under Continent.

Map pins, the progress count and the tracker use this character’s selections. Both exploration continents start enabled. To change progress, search for a stop or choose **Whole zones**, select an item and use **Reset / redo**, **Mark done**, or **Use achievement**.

## Follow the navigation window

The tracker checks unfinished stops as you move and gives priority to those on your current landmass. In Thunder Bluff, for example, it picks Wailing Caverns before Ragefire Chasm when both are unfinished. Map numbers identify the original route order.

The arrow gives a compass bearing across zones on your continent. From Eversong Woods it can point toward Stratholme or Zul’Mashar in Eastern Plaguelands. Straight-line yardage appears when you and the target share the same terrain. Across separate travel regions, follow the bearing and consult the pin’s travel notes for the crossing.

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

Type `/aroute outland` to browse all 18 Outland entrances, or `/aroute outland next` to open the nearest unfinished entrance matching your filters when you are in Outland. Dotted links on its overview show direct connections between entrances. Hover a pin for directions through underwater passages, raised platforms, or separate wings.

The expansion filter uses each instance’s original expansion. Onyxia appears under Classic and The Culling of Stratholme appears under Wrath.

## Repeat a dungeon or raid

Type `/aroute redo "Ragefire Chasm"` or select the dungeon in Interface Options. Killing Taragaman the Hungerer on the repeat completes the objective. The tracker shows the next stop when you leave the instance. First clears use the character’s earned achievement or wing criteria. Repeats use fresh encounter credit seen by the add-on. Use `"Scarlet Monastery"` for all four wings or `"Scarlet Monastery Library"` for just the Library.

| Command | What it does |
| --- | --- |
| `/aroute help` | Print one bullet per command in chat. |
| `/aroute next` | Open the map at the current target. |
| `/aroute expansion tbc` | Select Burning Crusade instances. Other presets are `classic`, `wrath`, `all`, and `none`. |
| `/aroute continent ek` | Select Eastern Kingdoms exploration. Other presets are `kalimdor`, `all`, and `none`. |
| `/aroute filter raids` | Track only raids. Other presets are `dungeons`, `exploration`, `all`, and `none`. Use the checkboxes for a mix. |
| `/aroute redo "Molten Core"` | Queue a repeat. Your group’s Ragnaros kill completes it. |
| `/aroute redo "Ragefire Chasm"` | Reopen a dungeon, even with an earned achievement. |
| `/aroute done "Ragefire Chasm"` | Mark it complete manually. |
| `/aroute auto "Ragefire Chasm"` | Remove the override and use earned achievement credit. |
| `/aroute redo zone "Durotar"` | Reopen the zone’s exploration stops. The same syntax accepts `done` and `auto`. |

Names work across all three continents. You can also right-click a numbered map pin to reopen or finish it, or Shift-right-click to restore achievement tracking. For a revisit to an already discovered area, use **Mark done** after visiting.

## Build and test

Run `python3 tools/package.py` from the repository to create an installable ZIP under `dist/`. Run the Lua 5.1 tests from the repository root.

```sh
for test in tests/test-*.lua; do lua5.1 "$test" || exit 1; done
```

The routes track 669 objectives across 611 exploration stops, 43 dungeon entrances and 15 raid entrances. The add-on matches character credit by the numeric achievement and criterion IDs from Wrath build 12340. Expanded map controls, dungeon wing rules, and travel instructions are in [the in-game add-on guide](AzerothRoutes/README.txt).
