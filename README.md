# Azeroth Routes

A World of Warcraft 3.3.5a add-on that plans exploration routes and guides you to unfinished dungeons and raids in Kalimdor, the Eastern Kingdoms, Outland and Northrend. It reads your character’s achievement credit and can lead you from boss to boss inside.

[Player guide](https://self-47.gitbook.io/azeroth-routes/) · [Instance maps and boss loot](https://self-47.gitbook.io/azeroth-routes/instance-maps-and-boss-loot) · [Changelog](CHANGELOG.md)

<!-- stable-release:start -->

## Latest stable release · v3.16.0

[Download v3.16.0 for WoW 3.3.5a](https://github.com/gitvish007/azeroth-routes/releases/download/v3.16.0/AzerothRoutes-v3.16.0-WoW-3.3.5a.zip) · [Full release notes](https://github.com/gitvish007/azeroth-routes/releases/tag/v3.16.0)

- **Follow routes inside 74 dungeons and raids.** Check **Internal maps** in `/aroute options` for each character. Press **M** inside and left-click a skull to choose a boss. Wrath uses the built-in map where available.
- **Plan a run from outside.** Middle-click an instance pin to preview the floors. Right-click a boss to compare loot by difficulty and raid size, check drop estimates or try on gear.
- **Resume a saved run.** Return to the same lockout to pick up where you left off. After the final boss, follow the nearest known usable exit. See the [23 instances with alternate exits](docs/simulations/exits.md).

<!-- stable-release:end -->

## Install

Use the stable ZIP above or download the WoW 3.3.5a add-on from [CurseForge](https://www.curseforge.com/wow/addons/azeroth-routes).

For testing, open [numbered pre-releases](https://github.com/gitvish007/azeroth-routes/releases?q=prerelease%3Atrue) and download the newest `AzerothRoutes-…-WoW-3.3.5a.zip` under **Assets**. The **Source code** archives contain the development repository.

Exit WoW and extract the `AzerothRoutes` folder into `Interface/AddOns/`. Check that the manifest is at `Interface/AddOns/AzerothRoutes/AzerothRoutes.toc`. Enable **Azeroth Routes** at character selection.

If an older test build left an `AzerothRoutes_Loot` folder, remove it. Everything comes in `AzerothRoutes`. Right-click a boss to load its drops. The browser reads item details for the visible page and releases the list when you close it.

At login and after `/reload`, a chat message shows the installed version and the settings and help commands. Type `/aroute` to open your continent map. Click the tracker or type `/aroute next` to open your next stop’s zone map. Type `/aroute help` for the full command list.

## Report an in-game bug

Check your installed version against [published releases](https://github.com/gitvish007/azeroth-routes/releases). For a stable release, [search existing reports](https://github.com/gitvish007/azeroth-routes/issues?q=is%3Aissue) and add details to a match or [report a stable bug](https://github.com/gitvish007/azeroth-routes/issues/new?template=stable-bug.yml). Include the exact version, even for older releases like `v3.15`. Describe the steps you took, what you expected and what happened. Hide names, chat and account details in screenshots or logs.

If a problem only occurs on a snapshot or development build, share it with the person running the test. When retesting a reported stable bug, reply on the same issue with the build and result, even if it still fails. A successful in-game retest on a snapshot containing the fix is enough to close the issue.

## Pick what to track

Click the **Azeroth Routes minimap icon** or type `/aroute options` to open the route window. Left-drag the icon around the rim to move it. Its position is saved for this character. Each tab shows up to 14 entries per list, with the activity’s **Track** checkbox on the first row and the continent or expansion choices below it. You can track several activities at once and switch tabs without changing what the arrow follows.

- **Exploration** shows **Continent → Region → Area**. With only Kalimdor checked, you can browse its regions and areas even when **Track exploration** is off. Select a region to change progress for every area in it.
- **Dungeons** and **Raids** show **Expansion → Dungeon** and **Expansion → Raid**. They share the expansion checkboxes. Check the expansions you want to browse, then select one in the first column to see its instances. Search works within the checked expansions even when tracking is off.

Completed entries stay in settings. Choose **Make current** on a completed dungeon or raid to start a farm run. **Reset / redo** queues any stop for a repeat, **Mark done** removes its pin, and **Use achievement** restores the progress reported by your character.

Burning Crusade and Wrath dungeons show **Complete** when your character has earned both the Normal and Heroic achievements. If you have earned one, the dungeon shows **Partial** and stays on the route. Hover its entry to see which difficulty you still need. One row and one map pin cover both difficulties. Wrath raids with a Heroic difficulty count either a 10- or 25-player Heroic clear.

## Follow the navigation window

**Follow the shortest exploration route.** When you enter a zone with a live position, the tracker plans the shortest route from there through all your unchecked discoveries in that zone. The first stop can be farther away if it saves backtracking. Follow the arrow one stop at a time. The first suggestion may change briefly while the calculation finishes. The tracker replans when your discovery credit changes.

Distances are straight lines between map pins. Roads, mountains and other obstacles can change your actual travel distance. If two routes are equally short, the tracker favors the finish nearest an unchecked discovery in another zone on the same landmass. That discovery serves as the next zone’s entry point. With no such discovery left, the route can finish anywhere.

**Stay in your zone.** Automatic navigation stays local while you have tracked discoveries left, even if a waypoint across the border is closer. If you also track dungeons or raids, a nearby local entrance can still come first. Crossing into a new zone starts a new plan. Browsing another map leaves your zone unchanged. You can still choose a destination by hand.

With no tracked local discoveries left, the tracker favors unfinished stops on your current landmass. In Thunder Bluff, for example, it picks Wailing Caverns before Ragefire Chasm when both are unfinished. Zone and continent maps show the remaining tracked stops, including queued repeats. Pins keep their original numbers when nearby stops disappear. Alternate entrances follow their dungeon’s status.

| Click a pin | Left-click | Right-click |
| --- | --- | --- |
| Continent map | Open its zone map | Open its zone map |
| Zone map | Make it your current destination | Mark it done |

On zone maps, numbered labels move clear of the toolbar and neighboring labels. The dot stays at the actual location. In Silithus, look just above the bottom controls for **#288 Temple of Ahn’Qiraj** when it’s unfinished.

**Middle-click a dungeon or raid pin** on either map to look inside without changing your destination or progress. This also works with **Internal maps** off. For example, middle-click Blackfathom Deeps in Ashenvale, select a floor, hover over skulls for boss details, and right-click for loot. Select **World map** to go back. This preview leaves live navigation and boss tracking off until you enter with **Internal maps** enabled.

For Wrath, middle-click opens the built-in map with clickable skulls where available. Use the game’s floor menu and right-click a skull for loot. **Shift-middle-click** opens the plain client map with a **Boss loot** menu at the lower left. Onyxia’s Lair and instances the client can’t open use the Azeroth Routes preview. You can also open `/aroute options`, select a dungeon or raid and click **Boss loot** without opening the map.

You can also select an area, dungeon, or raid in the route window and click **Make current**. Its pin stays on both map views even if you turn off tracking for that activity or uncheck its continent or expansion. The tracker follows it across map changes and logins. Click the tracker or type `/aroute next` to see its pin. For a destination on another continent, the tracker names the continent and starts giving a bearing once you arrive.

When your character earns the discovery or instance credit, the tracker resumes automatic routing under your filters. **Reset Navigation** releases your current destination immediately. **Global Reset** clears this character’s manual completions, repeat attempts, and current destination across all continents, then rebuilds the route from achievement credit. To revisit a finished area, choose **Reset / redo**, then **Make current**. Reaching its waypoint within 7 yards completes an already credited exploration repeat.

You can keep another continent or zone open on the world map. If the client stops reporting live coordinates, the arrow can use your last position in your current zone or an estimated bearing from its center. From Eversong Woods it can point toward Stratholme or Zul’Mashar in Eastern Plaguelands. Straight-line yardage appears with a live position on the same terrain as the target. Across separate travel regions, follow the bearing and consult the pin’s travel notes for the crossing.

The window starts locked and still opens the target map when clicked. To move it, type `/aroute unlock`, drag it into place and type `/aroute lock`. **Reset position** in settings or `/aroute reset` enables tracking and restores the window near the top center of the screen. Your filters and completion progress are preserved.

Entering a dungeon or raid pauses outdoor navigation and full achievement scans. A lightweight combat listener can record queued repeats of the current instance type. On exit the add-on refreshes credit and resumes your outdoor route.

### Internal maps

Open `/aroute options` and check **Internal maps** on any tab. This option is off by default and saved per character. You can enable it during a run. Press **M** inside to see the boss markers and route.

**Seeing only Boss loot on a Wrath map?** Check **Internal maps** on that character. The plain map still offers loot with the guide off. If the guide is on, check the selected floor. Some floors have no mapped encounters.

The guide covers 74 instances across 163 floors and wings. All 16 Wrath dungeons and nine Wrath raids are included. Onyxia’s Lair uses one shared plan.

- **Use the built-in Wrath map.** Choose a floor from the game’s dropdown. Left-click a skull to route to it or right-click for loot. Floors without a route, such as Frostmourne in Icecrown Citadel, stay open without skulls or dots. Select a supported floor to see them again. The add-on plan opens if the client can’t display the instance map.
- **Read the add-on plan.** The instance name appears in gold at the top left. The map stays north-up. Raised edges and shadows show changes in elevation. Orange marks lava and blue marks water. The emerald arch marks the entrance. A yard scale appears where there’s space. The illustrated scenery around the floor is decorative.
- **Choose any boss.** Automatic routes focus on progression, including encounters that unlock doors, start events or count toward completion. In Ragefire Chasm, the guide starts with **Taragaman the Hungerer**. Left-click any living skull for an optional detour or to join your group mid-run. After the kill, the guide resumes the progression route.
- **Change levels in Wrath.** The map follows the client floor where available. Look below the map for instructions to ride a drake, take a lift, board a gunship or use a portal. One-way drops can require a separate exit.
- **Start Karazhan.** A fresh run heads to **Moroes**. You can still select **Attumen the Huntsman** or the optional animal encounter on the first floor. The Banquet Hall map includes the Grand Ballroom and its stairs. Keep climbing when the floor changes. The arrow guides you to the landing before turning toward the boss.
- **Find the animal boss.** Hyakiss, Shadikith and Rokad share one encounter in the Servants’ Quarters. The map shows all three possible locations until a kill is confirmed. It then keeps the defeated boss’s X and hides the other two for this run. With Attumen, the floor has two encounters.
- **Inspect a boss.** Hover over a skull or the tracker for a portrait, health and mana where applicable. When the client lacks the model, the tooltip shows a boss or creature icon. The map tooltip also shows distance when your position is known. A value of `1.4k` means about 1,400. Before you target a boss, the guide estimates health and mana for your difficulty and raid size at default server rates. Live values take priority when available.
- **Find the way in.** Hover over a boss or the tracker for a short gold hint when an encounter needs a key, an event or a special approach. In Scholomance, take the side stairs down to Jandice. Rattlegore’s key opens the separate Viewing Room. In Karazhan, clear spiders, bats and hounds in the Servants’ Quarters to draw out one of the three beasts. Hints describe the usual steps and cannot tell whether a door is currently open.
- **Browse loot.** Right-click a skull or defeated marker. Gear and other items come first, followed by tokens, mounts and companions, quest items, recipes, currency and trade goods. Marks of Sanctification show **Token**. Emblems and badges show **Currency**. Red right-click text means the boss has no matching drops in the catalog.
- **Check your difficulty.** In Wrath instances and Burning Crusade dungeons, loot opens for your current difficulty and raid size. Outdoor previews start on **Normal** for dungeons and **10-player Normal** for raids. Heroic-only bosses show their Heroic stats. Select **Heroic** to see their drops.
- **Compare loot.** Check **25-player** for the larger raid. **Heroic** is available for Wrath and Burning Crusade dungeons, Trial of the Crusader, Icecrown Citadel and The Ruby Sanctum. Your choices carry across bosses and floors, even if you close and reopen loot. Zooming out, switching instances or changing the actual raid size or difficulty resets them. The list labels faction-specific gear and includes Ulduar hard-mode rewards under the corresponding raid size.
- **Compare boss health.** When browsing from outside, hover over a skull after changing the loot filters. The estimate shows the selected mode beside health, such as `7m (10n)` for Lord Marrowgar on 10-player Normal. Ulduar shows the size alone, like `(10)`. Dungeons with two difficulties show `(n)` or `(h)`. Inside, the filters change loot only. Boss stats follow your actual run.
- **Check drop rates.** Hover over an item to see the estimated chance of at least one copy from the selected boss or eligible chest. A range covers different eligible sources or conditions. Estimates use default AzerothCore rates. Quest requirements, encounter variants and realm settings can affect actual drops. Winning a party loot roll is a separate step.
- **Move the loot window.** Drag its title bar anywhere on screen. The list stays open when you switch to **World map** and browse other zones. Scroll over the list to change pages. Hover over an item for its full tooltip. Shift-click a cached item to link it in chat.
- **Try on gear.** Ctrl-click equipment to open the dressing room. If it replaces the map, your loot list stays open on the same page and difficulty. Ctrl-click more items to compare them. Closing the dressing room dismisses the detached list.
- **Find the way out.** After the final boss of your route or the last non-quest boss, the guide picks the nearest known usable exit. In Trial of the Crusader, follow **Portal to Dalaran** on **The Icy Depths** after Anub’arak and wait for Tirion to open it. Some routes use an orb or teleporter first. Hover over the emerald arch or tracker for instructions. Where no shortcut is mapped, follow the entrance route. See the [exit guide](docs/simulations/exits.md) for coverage.
- **Leave early or keep exploring.** Click the emerald arch or use **Entrance** on floors without a portal. In Ragefire Chasm, Taragaman the Hungerer starts the return even if other bosses are alive. Left-click a living boss to continue the run.
- **Quest summons.** Violet tooltip text explains how to start a quest encounter. In Ragefire Chasm, the skull with a gold **!** near Jergosh marks the [Blood Filled Orb](https://warcraft.wiki.gg/wiki/Blood_Filled_Orb) for **The Path of the Adept**. Click it to route to Zelemar the Wrathful. This optional summon stays out of automatic targeting and the four-boss counter.
- **Red skulls** mark bosses required for achievement credit. In Ragefire Chasm, Taragaman the Hungerer has the red skull. Some achievements have several required bosses.
- **Check boss progress.** An X marks each defeated boss. The counter on the add-on plan covers the displayed floor. The guide checks the combat log, the lockout prompt and any boss names available for a saved instance. A total alone can’t identify which bosses died. To confirm a missed kill, target the corpse or move your cursor over it. If it has disappeared, left-click the next boss to keep going. Choosing a boss leaves kill and achievement credit unchanged.
- **Recover a missed encounter.** In Trial of the Crusader, the guide also listens for Tirion’s Faction Champions victory speech. If that signal is missing, defeating the Twin Val’kyr marks Champions complete and directs you to Anub’arak. Across [36 instances](docs/simulations/encounter-progress.md), a confirmed win can restore earlier fights required to unlock it. These marks update the map and route only. Achievement and repeat credit stay separate.
- **Resume a saved run.** When the server confirms the same active lockout, the guide restores this character’s confirmed kills and any available boss you selected. This works for raids and saved dungeons, including Heroic runs. A reset or a new lockout starts fresh. Difficulty and raid size stay separate. Without a server save, progress lasts for the visit.
- **Follow the dots.** Look for larger bright cyan instructions below the map and on the indoor tracker. Cyan dots follow mapped corridors. When two walkways overlap, the map and tracker can show **Boss above** or **Boss below**. Follow the arrow to the next bend even when your marker covers the skull. **Check level. Walkways overlap here.** replaces misleading yardage when the guide cannot tell which path you took. Keep moving along the corridor or target the living boss to help resolve the level. Amber dots give a bearing where the route is uncertain. Targeting a nearby living boss can replace a long detour with this short bearing when the mapped path is clear.
- **Read the tracker.** The tracker usually shows the destination floor and approximate straight-line range on your floor. Between floors and during an above or below cue, it shows the mapped walking distance. The guide omits yardage over lifts and unmeasured gaps.
- **Follow the stairs.** On a recognized crossing the arrow points toward the next bend and the dots follow the passage. If the stair extends beyond the map, the player marker stays at the edge until the next floor comes into view. You can turn back down the same flight.
- **Browse add-on floors.** The top-right corner shows **Main Floor** on single-floor maps. On multi-floor maps, the dropdown fits the longest floor name. While you inspect another floor, the footer shows where you are. Left-click a living boss to route there and return to your player arrow. Tracking also resumes when you walk onto the displayed floor, select your own floor, click **Follow player** or reopen the map. In instances with separate entrances, choose the wing you entered.
- **Go back on the add-on plan.** Right-click empty map space to step back one floor in the dropdown order. From the first floor or **Main Floor**, you’ll return to the underlying world map. This also works in previews and keeps your destination and progress.
- **Reset run** on the add-on plan restarts guidance before your first boss defeat. A confirmed or restored defeat disables the button. A UI reload preserves your marks.

### Finding your position inside an instance

When you walk in, the guide starts at the entrance. It uses live coordinates when available and estimates movement from minimap offsets, speed and facing. Changing Aspects, mounting or using Nitro Boosts can change your speed. The guide reads that speed directly.

**If you see “Locating your position...”** after a summon, reload, or enabling **Internal maps** inside, keep moving normally. Turns through distinctive corridors help the guide find you. It resumes automatically when it can identify your position. Until then the player marker, route dots, bearing and yardage pause. You can still browse the map, choose a boss and check loot. Standing still, walking straight or circling a small arena may leave several possible locations.

The guide recognizes some teleporters in Black Temple, Ulduar and Icecrown Citadel. In Black Temple, **Halls of Anguish** can be the current floor while **Mother Shahraz** remains the destination. Some teleport pads are just outside the mapped area. Walk onto the floor to resume guidance. After abilities such as Blink or Disengage, the guide checks how far you actually moved. It can also remember a Demonic Circle you placed while it knew your location.

**Optional correction.** Choose **Follow player** if you were browsing. If you know where you are, click empty walkable terrain at your position on the add-on plan. In **Ragefire Chasm**, **Hellfire Ramparts** and **Karazhan**, use **Shift-click** instead. This keeps your run progress. On a built-in Wrath map, return to your current floor for live coordinates.

Only Ragefire Chasm, Hellfire Ramparts and Karazhan can send one fallback minimap ping per solo visit and suppress its sound in the stock UI. The add-on never sends an automatic ping while grouped. Minimap rotation, zoom and ordinary player pings stay unchanged.

## Classic raids

| Continent | Raid entrances |
| --- | --- |
| Kalimdor | Onyxia’s Lair, Ruins of Ahn’Qiraj (AQ20), Temple of Ahn’Qiraj (AQ40) |
| Eastern Kingdoms | Molten Core, Blackwing Lair, Zul’Gurub |

Onyxia’s Lair in Dustwallow Marsh shares one pin and completion record between the Classic and Wrath filters. A level 80 kill in either the 10- or 25-player raid completes it. Naxxramas is in Dragonblight in this client. [Blizzard’s Onyxia update](https://worldofwarcraft.blizzard.com/en-us/news/23969410/heed-the-call-of-the-crusade-update-raid-dungeons-now-live) · [Naxxramas in Wrath](https://worldofwarcraft.blizzard.com/en-us/news/23837381/wrath-classic-naxxramas-eye-of-eternity-and-obsidian-sanctum-now-live)

## Burning Crusade

| Continent | Dungeons | Raids |
| --- | --- | --- |
| Outland | 13 across Hellfire Citadel, Coilfang Reservoir, Auchindoun, and Tempest Keep | Magtheridon’s Lair, Serpentshrine Cavern, Black Temple, The Eye, Gruul’s Lair |
| Kalimdor | Old Hillsbrad Foothills (#269), The Black Morass (#270) | The Battle for Mount Hyjal |
| Eastern Kingdoms | Magisters’ Terrace (#3) | Karazhan, Zul’Aman, Sunwell Plateau |

### Explore Outland

In `/aroute options`, select **Exploration** and **Continent → Outland**. To track only Outland exploration from chat, enter `/aroute filter exploration` followed by `/aroute continent outland`. The arrow follows your zone’s discovery route. When WoW grants exploration credit, the tracker advances. A completed zone achievement clears all its stops.

Flying through the **Twisting Nether** between zones keeps you in Outland. The tracker keeps your previous zone’s route until you enter another zone or finish its discoveries. If WoW stops reporting your position, the destination stays visible and the live distance returns with your coordinates.

Outland includes 137 exploration areas across Hellfire Peninsula, Zangarmarsh, Terokkar Forest, Nagrand, Blade’s Edge Mountains, Netherstorm and Shadowmoon Valley. Shattrath City counts toward Explore Terokkar Forest. Pins **1–18** identify the original dungeon and raid entrances. Pins **19–155** identify exploration stops. Type `/aroute outland` for the continent overview or `/aroute next` for your target’s zone map.

Each waypoint was checked against the outdoor terrain area IDs accepted by its Wrath exploration criterion. [Build 12340 terrain data](https://github.com/Elwynsiaa/data/tree/cefe45546e001f7745022479912dd140861a3647/maps)

## Wrath dungeons and raids

Check **Wrath** in the **Dungeons** or **Raids** tab to browse all 16 dungeons and nine raids. Select an instance, then **Boss loot** to choose an encounter. Northrend pins **132–154** mark the instance entrances. Two Wrath instances are in Kalimdor.

| Entrance zone | Dungeons | Raids |
| --- | --- | --- |
| Borean Tundra | The Nexus, The Oculus | The Eye of Eternity |
| Dalaran | The Violet Hold (street level) | — |
| Dragonblight | Azjol-Nerub, Ahn’kahet: The Old Kingdom | Naxxramas, The Obsidian Sanctum, The Ruby Sanctum |
| Grizzly Hills | Drak’Tharon Keep | — |
| Howling Fjord | Utgarde Keep, Utgarde Pinnacle | — |
| Icecrown | Trial of the Champion, The Forge of Souls, Pit of Saron, Halls of Reflection | Trial of the Crusader, Icecrown Citadel |
| The Storm Peaks | Halls of Stone, Halls of Lightning | Ulduar |
| Wintergrasp | — | Vault of Archavon (requires faction control) |
| Zul’Drak | Gundrak | — |
| Kalimdor | The Culling of Stratholme (Tanaris, #271) | Onyxia’s Lair (Dustwallow Marsh, #286) |

Select **Wrath** in the **Dungeons** tab’s Expansion column to see the **Dungeon Finder** tip below **Search**. To skip the trip to the entrance, open Dungeon Finder, choose **Specific Dungeons**, and queue for the Normal or Heroic difficulty you need if eligible. When the group is ready, accept the invitation to teleport inside. [Blizzard’s Dungeon Finder overview](https://worldofwarcraft.blizzard.com/en-us/news/24013830)

The Northrend pins use outdoor portal coordinates from build 12340 and their corresponding instance destinations. The Violet Hold uses Dalaran’s street-level map. [AzerothCore portal destination records](https://github.com/azerothcore/azerothcore-wotlk/blob/master/data/sql/base/db_world/areatrigger_teleport.sql)

## Explore Northrend

In `/aroute options`, select **Exploration** and **Continent → Northrend**. To track Northrend exploration alone, enter `/aroute filter exploration`, then `/aroute continent northrend`. Open the numbered overview with `/aroute northrend`, or click the tracker to see your next discovery on its zone map.

Pins **1–131** cover the nine zone achievements for **Explore Northrend**. The arrow skips areas your character has discovered and advances when WoW awards the next criterion. Landmarks such as Utgarde Keep, Ulduar and Icecrown Citadel have separate outdoor discovery and instance-clear objectives. [Explore Northrend](https://www.wowhead.com/wotlk/achievement=45/explore-northrend)

## Repeat a dungeon or raid

Choose a completed instance and click **Make current** to farm it. The add-on follows its entrance and waits for fresh encounter credit. If you click **Reset Navigation** or choose another destination before finishing, the instance returns to its previous completion status. To queue a repeat that stays active after switching destinations, use **Reset / redo** or `/aroute redo "name"`.

On a repeat, the add-on checks new boss credit or an increase in the matching clear statistic. Instances with a Heroic completion rule also require Heroic difficulty on repeats. For Ragefire Chasm, your group’s Taragaman the Hungerer kill finishes the repeat, and the tracker shows the next stop on exit. Use `"Scarlet Monastery"` for all four wings or `"Scarlet Monastery Library"` for just the Library.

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

[Developer tools](tools/README.md) · [Addon data and artwork](tools/addon/README.md) · [Release automation](tools/releases/README.md)

See the [test guide](tests/README.md) for focused commands and where to add new tests. Addon behavior and data checks live in `tests/addon/`. Packaging and release automation checks live in `tests/releases/`.

Use the [simulation handbook](docs/simulations/README.md) to reproduce a route, compare memory use or record a new test case. The [staircase report](docs/simulations/staircases.md) explains how to rebuild the calibration and check every instance offline.

Install Python 3.9+ and Lua 5.1. From the repository root run the same build used by GitHub Actions.

```sh
python3 tools/releases/build.py
```

The command runs Python tests, runs all Lua suites on the source, packages the add-on and repeats the Lua suites on the extracted ZIP. It writes the verified ZIP under `dist/`. If needed, use `--lua /path/to/lua` or set `LUA`. To test a specific package version locally, add `--version 3.16.0-snapshot.29`. This only changes the files inside the ZIP.

### Automatic snapshots

Pull requests and pushes to other branches run read-only checks. PRs also validate the proposed squash title, description and [feature registry](Features.md). See [Contributing](CONTRIBUTING.md) for examples. [Publish snapshot](https://github.com/gitvish007/azeroth-routes/actions/workflows/snapshot.yml) validates the actual commits on `main` before creating a numbered pre-release and verifying its ZIP. The latest stable download stays unchanged. Published tags and assets are preserved.

Keep the source manifest and bundled README on the same development version, such as `3.16.0-dev`. Each push increments the snapshot number for the current series. After a stable release the workflow advances the **minor** version and resets the patch to zero. The original tag `v3.15` counts as `v3.15.0` for ordering. For example, the first regular push after `v3.16.0` starts the `v3.17.0` series.

Reserve patch versions for severe add-on, gameplay or security regressions. To test an emergency fix for `v3.16.0`, explicitly set both source versions to `3.16.1-dev`. After `v3.16.1` ships, regular snapshots resume at `v3.17.0-snapshot.1` or the next available number in that series.

If a build fails, inspect the Actions log. Rerunning a completed snapshot checks its existing ZIP. If an interrupted upload leaves a draft, check its tag and assets before cleaning up that unpublished draft and retrying. Never replace a published build.

### Prepare player-facing notes

Write the player-facing change once in your PR title or direct commit subject. For example, `fix(toc.champions): Mark Faction Champions defeated after the Twin Val’kyr fall` uses a registered ID. For several changes use the [grouped format](CONTRIBUTING.md#several-changes-in-one-pr). Add new IDs to [Features.md](Features.md) as `Unreleased` with the implementation. Keep [CHANGELOG.md](CHANGELOG.md) for verified stable releases.

The workflow reads mainline commits after the previous stable tag through the selected snapshot. The latest description per ID wins, new features retain their category, and reverts cancel unpublished changes. Maintenance commits do not appear in player notes. To reproduce v3.16.0, the tool reads the original notes from the snapshot tags and uses the [archived baseline](https://github.com/gitvish007/azeroth-routes/tree/v3.16.0/changes) for snapshots 1–11.

With the full history and tags, run `python3 tools/releases/release.py preview <snapshot-tag>` to review selected, superseded and cancelled revisions. Use `python3 tools/releases/release.py notes <snapshot-tag>` for the exact player text. A maintenance-only snapshot can be tested but cannot become a stable release with empty notes.

### Verify or preview without publishing

As `gitvish007`, open [Publish stable release](https://github.com/gitvish007/azeroth-routes/actions/workflows/release.yml) and select **Run workflow** on `main`. Leave **Dry run only** checked. Both dry-run modes ignore the approval and CurseForge inputs.

- **Leave the snapshot blank** to check the latest stable ZIP, checksum, approved commit, notes, changelog, README and newly introduced feature versions. The job also reads GitBook to verify permissions, the release page, links and pending changes.
- **Enter a snapshot** to see its proposed release notes in the job summary. Try `v3.16.0-snapshot.29` to reproduce the original v3.16.0 text. This mode needs no GitBook or CurseForge credentials.

Both modes test release handling with disposable repositories and simulated services. Neither publishes a release, uploads a file or edits your documentation.

### Approve a stable release

1. Test the numbered pre-release in game and note its exact tag.
2. Sign in as `gitvish007`, open [Publish stable release](https://github.com/gitvish007/azeroth-routes/actions/workflows/release.yml) and select **Run workflow** on `main`.
3. Review the preview for the snapshot you tested. **Uncheck Dry run only** and enter both the tested snapshot tag and matching stable tag. For example, `v3.16.0-snapshot.29` pairs with `v3.16.0`.
4. Leave **Also upload this stable release to CurseForge** unchecked to publish the GitHub release and documentation only. Check it to submit the same ZIP and player-facing changelog to CurseForge after GitHub publication succeeds.
5. Select **Run workflow** to approve the selected destinations.

The workflow builds the selected snapshot commit, checks its public pre-release ZIP, and allows only version text to change in the manifest and bundled README. It publishes the new stable ZIP and marks it **Latest**. Stable publication requires a fresh manual approval. This workflow supports the current single-folder packaging layout introduced with Snapshot 8.

### Keep the README and GitBook current

After GitHub verifies the stable release, two jobs use the approved snapshot’s player notes. They run independently of the optional CurseForge upload. Snapshot pushes leave the stable documentation alone.

- **Update stable changelog, README and feature versions** prepends the notes to `CHANGELOG.md`, updates the marked section of `README.md` and stamps the first stable version on new feature IDs from the approved snapshot. Later features on `main` stay `Unreleased`. Keep both HTML comments around the README section. The job checks for concurrent edits and uses the built-in Actions token so its commits do not start new snapshots.
- **Publish GitBook release notes** adds the full notes as a new page under [Release notes](https://self-47.gitbook.io/azeroth-routes/release-notes). It checks for an existing page before creating a change request and verifies the result after merging. Keep the walkthroughs and troubleshooting examples current when controls change. The job leaves those pages and earlier releases alone.

**One-time setup.** Save a [GitBook API token](https://gitbook.com/docs/developers/gitbook-api/authentication) with permission to edit and merge in the Azeroth Routes space as `GITBOOK_API_TOKEN` in [Actions secrets](https://github.com/gitvish007/azeroth-routes/settings/secrets/actions). Only the GitBook step uses it.

**Recovery.** If a documentation job fails, the stable ZIP stays published. Check the job log and the current files. For a pending GitBook draft, review and merge the correct page or close the unused request before retrying. Once the secret or conflict is resolved, rerun only the failed documentation job while that release is still the latest stable. Do not publish the stable tag again.

### CurseForge setup and recovery

- **One-time setup.** Generate an [author upload token](https://support.curseforge.com/support/solutions/articles/9000197321-curseforge-upload-api) with access to [Azeroth Routes](https://www.curseforge.com/wow/addons/azeroth-routes). In [GitHub Actions secrets](https://github.com/gitvish007/azeroth-routes/settings/secrets/actions), add a repository secret named `CURSEFORGE_API_TOKEN`. Keep the token out of code, chat and logs. GitHub-only releases and snapshots need no CurseForge credentials.
- **Preview.** With the snapshot tag fetched locally, run `python3 tools/releases/curseforge.py dry-run v3.16.0-snapshot.29`. Set `LUA` if needed. This downloads the public GitHub snapshot, tests a temporary stable build, compares its contents and prepares the upload in memory. It never creates a tag or sends a file. It cannot verify CurseForge credentials or moderation.
- **Submission.** The optional upload checks that the approved release is still GitHub's latest stable release and verifies its ZIP checksum. It targets project `1878796`, game version `3.3.5`, release type **Release**. The Actions job summary records the returned file ID. CurseForge reviews the file before making it available.
- **Retry.** If the upload fails, the GitHub release stays published. There are no automatic submission retries. Use the standalone action below to check for a public copy before retrying.

### Publish the latest stable ZIP to CurseForge

Use [Publish latest stable to CurseForge](https://github.com/gitvish007/azeroth-routes/actions/workflows/curseforge.yml) after a missed or failed submission. It uses the ZIP and player notes from the latest published GitHub release. It leaves GitHub tags, releases and the changelog unchanged.

The standalone check uses a [CurseForge Core API key](https://support.curseforge.com/support/solutions/articles/9000208346) to read the [public file list](https://docs.curseforge.com/rest-api/#get-mod-files). Save the key as `CURSEFORGE_API_KEY` in [Actions secrets](https://github.com/gitvish007/azeroth-routes/settings/secrets/actions). The existing `CURSEFORGE_API_TOKEN` author token is only used for submissions. The normal stable workflow still uses only the author token for its optional upload.

1. Sign in as `gitvish007`, open the standalone workflow and select **Run workflow** on `main`.
2. Enter the exact [latest stable tag](https://github.com/gitvish007/azeroth-routes/releases/latest), including the `v`. Leave the checkbox off to check without uploading.
3. Check the [author dashboard](https://authors.curseforge.com/) for pending submissions, especially after a timeout. A file under review can be missing from the public listing. If there is no submission, start a fresh run with the same tag and check **I checked for pending files. Upload if missing**.

The action skips a public match, including equivalent tags such as `v3.15` and `v3.15.0`. It verifies the ZIP checksum and checks the public files again before submitting. A failed or incomplete lookup stops the run. Only a fresh owner dispatch can publish. Forks, ordinary pushes and reruns cannot trigger this upload.

### Route data

The routes track 960 objectives across 879 exploration stops, 58 dungeon entrances and 23 raid entrances. The add-on matches character credit by the numeric achievement and criterion IDs from Wrath build 12340. [In-game add-on guide](AzerothRoutes/README.txt)

### Interior data

The add-on keeps a compact directory and packed data in the same folder. A preview reads the encounters on the floors you open. Live guidance builds walking routes and reads terrain as needed for the current visit. Leaving the instance or turning off **Internal maps** releases that navigation data. The outdoor map reuses labels, dots and connectors, so the client can keep some UI objects after you close it.

`InteriorData.lua` and `WrathData.lua` group encounters by instance ID and floor. The transparent plans in `Interiors/<id>-<floor>.tga` use 1024 × 512 textures for the original atlas and 512 × 256 for Wrath additions. The renderer uses [navigation polygons](https://github.com/Elwynsiaa/data/tree/cefe45546e001f7745022479912dd140861a3647/mmaps). The [artwork build guide](tools/addon/README.md) describes how to regenerate the maps and their placement data. The plans group nearby walkways by encounter and elevation, so stairs, overlapping rooms and some boundaries are approximate. Pins for patrols, random encounters and summons mark a representative location or trigger.

Encounter IDs, entrance locations and boss positions use [AzerothCore world data](https://github.com/azerothcore/azerothcore-wotlk/tree/master/data/sql/base/db_world) and [encounter scripts](https://github.com/azerothcore/azerothcore-wotlk/tree/master/src/server/scripts). Optional coordinate transforms use [WDM map bounds](https://github.com/Trimitor/WDM-patch). Azeroth Routes works without a client patch or external add-on.

[`tools/addon/build-loot.py`](tools/addon/build-loot.py) builds the bundled loot catalog and a per-boss availability index from [AzerothCore loot tables](https://www.azerothcore.org/wiki/loot_template) and client icon references. The catalog covers 6,825 items across 486 of the 489 atlas markers. All 125 encounters on the Wrath maps share their loot lists with the built-in map browser. The generator checks token and quest metadata as well as rare, epic and legendary quality. It calculates [drop estimates](tools/addon/README.md#loot-catalog-and-drop-rates) and sorts each difficulty by item type before packaging. Oggleflint, Bazzalan and Hamhock have no matching entries. The catalog omits random world drops.

[`tools/addon/build-boss-stats.py`](tools/addon/build-boss-stats.py) generates `BossStats.lua` from [AzerothCore creature templates and level data](https://github.com/azerothcore/azerothcore-wotlk/tree/7c830e60a03ba65eb13b4cf6542f3de476f7d049/data/sql/base/db_world). The estimates use each creature’s highest spawn level and a 1× health multiplier. Encounter scripts and server settings can change these values.

`IndoorPaths.lua` links walkable corridors to boss positions and floor transitions. `IndoorFloors.lua` reads walkable areas from `IndoorTerrain.lua`. Karazhan room labels come from [WMOAreaTable](https://github.com/Elwynsiaa/data/blob/cefe45546e001f7745022479912dd140861a3647/dbc/WMOAreaTable.dbc). The minimap displacement approach was inspired by [Zugbonk’s Advanced Maps](https://www.curseforge.com/wow/addons/frosty-zugbonk-advanced-maps).
