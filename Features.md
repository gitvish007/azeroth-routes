# Azeroth Routes feature registry

Find the closest player-facing behavior below and use its ID in your commit or PR title. For example, `fix(navigation.position)` covers a misplaced player marker, while `fix(navigation.exits)` covers a wrong exit. Changes to the same ID in one release share a single release note, so choose distinct IDs for independently useful changes.

Add a row in the same PR as a new feature. Use a unique lowercase `module.topic` ID, a short description and `Unreleased` in the **Introduced** column. Stable publication fills in the version for features in the approved snapshot. Keep retired IDs reserved with `Retired` in that column. See [Contributing](CONTRIBUTING.md) for the message format.

Descriptions reflect current behavior. Versions identify the first stable tag with the capability, even if its controls changed later. The earliest available tag is v3.1, when the add-on folder was still called `KalimdorRoute`. See the [player guide](README.md) for instructions and the [changelog](CHANGELOG.md) for individual releases.

## Route coverage

| Feature ID | Description | Introduced |
| --- | --- | --- |
| exploration.kalimdor | Track missing exploration areas in Kalimdor. | v3.1 |
| exploration.ek | Track missing areas in the Eastern Kingdoms, including the Isle of Quel’Danas. | v3.1 |
| exploration.outland | Track discoveries across all seven Outland zones, including Shattrath in Terokkar Forest. | v3.7 |
| exploration.northrend | Track all nine Northrend exploration achievements, including outdoor landmarks named after instances. | v3.8 |
| dungeons.classic | Locate Classic dungeon entrances, wings and alternate approaches. | v3.1 |
| dungeons.tbc | Locate Burning Crusade dungeons in Outland and Azeroth. | v3.5 |
| dungeons.wrath | Locate all 16 Wrath dungeons, including the Violet Hold in Dalaran and the Culling of Stratholme in Tanaris. | v3.13 |
| dungeons.finder | Explain how to queue for a specific Normal or Heroic Wrath dungeon and teleport inside when eligible. | v3.13 |
| raids.classic | Locate the six Classic raids in Kalimdor and the Eastern Kingdoms. | v3.4 |
| raids.tbc | Locate the five Outland raids and four Burning Crusade raids in Azeroth. | v3.5 |
| raids.wrath | Locate the nine Wrath raids, including the faction-controlled Vault of Archavon. | v3.13 |
| raids.onyxia | Share one Onyxia’s Lair pin and level 80 completion record across Classic and Wrath. | v3.13 |

## Commands and settings

| Feature ID | Description | Introduced |
| --- | --- | --- |
| commands.aroute | Open the current continent with `/aroute` and use the Azeroth Routes command namespace. | v3.2 |
| commands.browse | Open a specific continent, the next target or an individual numbered pin from chat. | v3.1 |
| commands.help | List available commands and their uses with `/aroute help`. | v3.3 |
| commands.names | Apply redo, done or auto by name, including all wings of a dungeon or one named wing. | v3.3 |
| commands.aliases | Resolve alternate instance names such as Tempest Keep and distinguish shared place names. | v3.5 |
| commands.filters | Select tracking presets from chat with filter, expansion and continent commands. | v3.3 |
| commands.login | Show the installed version and shortcuts for settings and help on login or reload. | v3.11 |
| settings.character | Save tracker preferences and progress overrides separately for each character. | v3.1 |
| settings.options | Open settings with `/aroute options` and manage progress for individual stops or whole zones. | v3.3 |
| settings.window | Move the standalone route window and let it scale to fit the screen. | v3.10 |
| settings.minimap | Open or close settings from the minimap button. | v3.10 |
| settings.minimap-position | Drag the minimap button around the rim and remember its position per character. | v3.11 |
| settings.compass | Identify the minimap button by the Wrath Azeroth compass artwork. | v3.14 |
| filters.activity | Choose which activities supply map pins, objectives and completion counts. | v3.3 |
| filters.mixed | Track any combination of exploration, dungeons and raids, or turn all three off. | v3.4 |
| filters.expansion | Share Classic, Burning Crusade and Wrath expansion filters across dungeons and raids. | v3.5 |
| filters.continent | Set exploration continents independently of instance expansion filters. | v3.6 |
| browser.search | Find destinations by name and inspect their location and completion status. | v3.3 |
| browser.pages | Page or scroll through long lists of stops and regions. | v3.3 |
| browser.tabs | Switch between Exploration, Dungeons and Raids without changing which activities are tracked. | v3.9 |
| browser.exploration | Browse Continent, Region and Area columns and review completion totals by region. | v3.9 |
| browser.instances | Choose an expansion and browse its dungeon or raid list, including completed entries. | v3.12 |
| browser.scope | Limit browsing and search to checked continents or expansions even when tracking is off. | v3.12 |

## Outdoor maps and navigation

| Feature ID | Description | Introduced |
| --- | --- | --- |
| outdoor.continent | Detect the character’s physical continent and keep following it while other maps are open. | v3.1 |
| outdoor.overview | Show the numbered route and connecting paths on an unfiltered continent overview. | v3.1 |
| outdoor.pins | Show numbered zone and continent pins with a gold highlight for the current target. | v3.1 |
| outdoor.alternates | Mark alternate entrances with a plus sign and share the main entrance’s progress. | v3.1 |
| outdoor.tooltips | Show pin status, coordinates, entrances and travel instructions on hover. | v3.1 |
| outdoor.toolbar | Browse previous and next stops, switch map scale and return to the current or next objective. | v3.1 |
| outdoor.visibility | Show or hide tracking from the map toolbar or chat. | v3.1 |
| outdoor.pending | Show unfinished stops and queued repeats while keeping their original pin numbers. | v3.9 |
| outdoor.selection | Choose a current destination from a map pin. | v3.11 |
| outdoor.clicks | Open a zone from either continent pin click, then left-click to navigate or right-click to mark done. | v3.12 |
| outdoor.labels | Keep clickable zone labels clear of other labels and map controls while dots stay at their destinations. | v3.16.0 |
| outdoor.redraw | Reuse marker graphics and avoid redrawing unchanged outdoor maps. | v3.16.0 |
| tracker.bearing | Show the direction relative to player facing and straight-line yardage when coordinates allow. | v3.1 |
| tracker.open | Click the tracker to open the current destination’s zone map. | v3.1 |
| tracker.drag | Drag the unlocked navigation window to a preferred location. | v3.1 |
| tracker.nearest | Prefer local stops while tracked discoveries remain in the current zone, then the nearest stop on the same landmass. Fall back to numbered order without coordinates. | v3.3 |
| tracker.zone-route | Plan the shortest straight-line route through pending discoveries in the current zone. Break ties by distance to the next zone’s nearest pending discovery on the same landmass. | Unreleased |
| tracker.standby | Pause outdoor guidance and full achievement scans inside instances and resume them on exit. | v3.4 |
| tracker.crossing | Give a bearing across separate map regions on the same continent and omit unreliable distance. | v3.6 |
| tracker.lock | Lock or unlock the tracker in settings or chat while retaining click-to-open navigation. | v3.6 |
| tracker.reset | Restore the tracker to its default location and enable it without clearing progress or filters. | v3.6 |
| tracker.current | Make a destination current across filters and logins, including stops on another continent. | v3.10 |
| tracker.resume | Resume automatic routing on completion or when Reset Navigation clears the current choice. | v3.10 |
| tracker.browsing | Use the last known zone position or its center when browsing other maps. Recognize Outland between zones in the Twisting Nether. | v3.11 |

## Achievement credit and repeats

| Feature ID | Description | Introduced |
| --- | --- | --- |
| progress.achievements | Read the character’s achievement and criterion credit and refresh on discoveries and victories. | v3.1 |
| progress.exploration | Credit individual areas of a partial zone achievement and clear all stops for a completed zone. | v3.1 |
| progress.counts | Show credited objectives, completion totals and a Verify status for uncertain credit. | v3.1 |
| progress.wings | Track separate wings, shared Maraudon credit and both Blackrock Spire clears. | v3.1 |
| progress.overrides | Reopen a stop, mark it done or restore achievement credit, preserving choices across renumbering. | v3.1 |
| progress.zones | Apply an override to a zone’s exploration stops without changing its instance entrances. | v3.1 |
| progress.reset | Confirm a Global Reset to clear overrides, repeats and the current choice across all continents. | v3.11 |
| progress.partial | Show partial instance completion and the outstanding difficulty on hover. | v3.13 |
| progress.raids | Recognize faction-specific criteria and either raid size for eligible Heroic Wrath raid credit. | v3.13 |
| progress.difficulties | Require separate Normal and Heroic achievements for Burning Crusade and Wrath dungeons. | v3.15 |
| repeats.queue | Keep explicitly queued repeats active when another destination is selected. | v3.1 |
| repeats.dungeons | Complete a queued dungeon repeat from fresh group boss kills, including multi-boss requirements. | v3.3 |
| repeats.raids | Track raid repeat victories while outdoor guidance is paused. | v3.4 |
| repeats.exploration | Complete a selected exploration repeat by returning within seven yards of the credited waypoint. | v3.10 |
| repeats.farming | Make a completed instance current for one farm run and restore prior progress on cancellation. | v3.13 |
| repeats.statistics | Recognize an increase in the matching clear statistic since the repeat began. | v3.13 |
| repeats.heroic | Keep Heroic repeat credit separate from Normal kills and statistics. | v3.13 |

## Instance maps and previews

| Feature ID | Description | Introduced |
| --- | --- | --- |
| maps.internal | Enable live internal maps and boss guidance per character from any activity tab. | v3.16.0 |
| maps.terrain | Read north-up floor plans with shaded elevation, water, lava, scenic backgrounds and yard scales. | v3.16.0 |
| maps.wrath | Use built-in Wrath floors with clickable skulls and routes, retaining unmapped floors and a fallback plan. | v3.16.0 |
| maps.preview | Middle-click an instance pin to explore floors and loot without altering navigation or progress. | v3.16.0 |
| maps.plain | Shift-middle-click for the plain Wrath map and boss loot menu where available. | v3.16.0 |
| maps.entrance | Show the emerald entrance arch and allow an early return from another floor. | v3.16.0 |
| maps.bosses | Select a living boss to route to its skull, including an optional boss or a mid-run target. | v3.16.0 |
| maps.floor-menu | Browse named floors and wings with a fitted dropdown or see Main Floor on single-floor plans. | v3.16.0 |
| maps.follow | Show the player’s current floor while browsing and resume automatic following on request or arrival. | v3.16.0 |
| maps.back | Right-click empty plan space to step back a floor or return to the world map. | v3.16.0 |
| maps.memory | Load encounters, paths and terrain on demand and release unused instance data. | v3.16.0 |

## Indoor navigation

| Feature ID | Description | Introduced |
| --- | --- | --- |
| navigation.position | Track from a known entrance or live coordinates. Pause the marker and directions when the starting point is uncertain. | v3.16.0 |
| navigation.speed | Estimate movement from speed, facing and minimap displacement through speed changes, rotation and delayed readings. | v3.16.0 |
| navigation.recovery | Resume indoor directions automatically when rooms, landmarks and recent turns identify a unique location after a summon, reload or lost signal. | Unreleased |
| navigation.relocation | Recognize supported instance teleporters and player movement abilities, including a known Demonic Circle. | Unreleased |
| navigation.ping | Allow one silent fallback minimap ping per solo visit in Ragefire Chasm, Hellfire Ramparts and Karazhan. | v3.16.0 |
| navigation.checkpoint | Correct an estimated position on an add-on plan. Shift-click in Ragefire Chasm, Hellfire Ramparts and Karazhan. Click elsewhere. | v3.16.0 |
| navigation.progression | Follow required encounters automatically and resume progression after optional detours. | v3.16.0 |
| navigation.paths | Follow cyan corridor dots and use amber bearings across uncertain gaps. | v3.16.0 |
| navigation.tracker | Show the destination, floor, distance and indoor directions on the tracker and map. | v3.16.0 |
| navigation.floors | Recognize floor changes from movement, room names and available client floor information. | v3.16.0 |
| navigation.stairs | Follow staircase bends and landings in either direction, including passages beyond the plan edge. | v3.16.0 |
| navigation.ledges | Use recent steps to distinguish overlapping walkways and avoid switching to a distant path. | v3.16.0 |
| navigation.levels | Show Boss above, Boss below or Check level when a boss overlaps another level. | v3.16.0 |
| navigation.nearby | Give a short bearing when targeting a nearby boss with a clear approach. | v3.16.0 |
| navigation.transfers | Explain transfers by lift, gunship, portal or drake and account for one-way drops. | v3.16.0 |
| navigation.exits | Guide a finished run to a nearby usable exit or teleporter and fall back to the entrance. | v3.16.0 |

## Bosses, encounters and saved runs

| Feature ID | Description | Introduced |
| --- | --- | --- |
| bosses.required | Highlight achievement bosses with red skulls and identify optional encounters. | v3.16.0 |
| bosses.portraits | Show boss portraits on the map and tracker with fallback icons while models are unavailable. | v3.16.0 |
| bosses.stats | Estimate health and mana by difficulty and raid size, preferring live values when available. | v3.16.0 |
| bosses.preview | Label preview health by mode and update estimates when comparing loot filters outside the instance. | v3.16.0 |
| bosses.access | Show key, event and access hints on the tracker and boss tooltips. | v3.16.0 |
| bosses.summons | Identify optional quest summons, their requirements and starting locations. | v3.16.0 |
| encounters.defeats | Mark combat-confirmed defeats with an X and count wins by floor for each visit. | v3.16.0 |
| encounters.corpses | Recover missed defeats from a targeted or hovered boss corpse. | v3.16.0 |
| encounters.alternatives | Group alternative spawns and shared encounters, hiding unused locations once the quota is met. | v3.16.0 |
| encounters.events | Recognize scripted victories, alternate encounter names and bosses that escape or surrender. | v3.16.0 |
| encounters.required | Restore missing prerequisite victories from later confirmed encounters without awarding achievement credit. | v3.16.0 |
| encounters.lockouts | Import named victories from the instance lockout prompt or saved instance. | v3.16.0 |
| encounters.resume | Resume confirmed kills and a chosen living boss on the same character, save, difficulty and raid size. | v3.16.0 |
| encounters.reset | Preserve boss marks through reloads and lock Reset run after the first confirmed or restored defeat. | v3.16.0 |
| toc.champions | Recover Faction Champions from Tirion’s victory speech or a confirmed Twin Val’kyr victory. | v3.16.0 |
| toc.portal | Guide players to the Portal to Dalaran after Anub’arak in Trial of the Crusader. | v3.16.0 |
| ragefire.bridge | Route directly across the east bridge to Taragaman’s platform in Ragefire Chasm. | v3.16.0 |
| karazhan.opening | Start with Moroes and leave Attumen and the Servants’ Quarters beasts optional. | v3.16.0 |
| karazhan.gatehouse | Guide the stable exit through the Gatehouse and up to the Grand Ballroom landing. | v3.16.0 |

## Boss loot

| Feature ID | Description | Introduced |
| --- | --- | --- |
| loot.browser | Choose an instance and encounter from settings or the Wrath Boss loot menu without changing destination. | v3.16.0 |
| loot.pins | Right-click living or defeated bosses for loot and see a warning when no drops are eligible. | v3.16.0 |
| loot.difficulty | Default loot to the active instance difficulty and raid size or a Normal preview outside. | v3.16.0 |
| loot.filters | Compare Heroic and raid-size drops and retain choices across bosses and floors in the same instance. | v3.16.0 |
| loot.variants | Combine shared encounter drops, label faction items and group Ulduar hard-mode loot by raid size. | v3.16.0 |
| loot.order | Show gear before tokens, mounts and companions, quest items, recipes, currency and trade goods. | v3.16.0 |
| loot.currency | Distinguish gear tokens such as Marks of Sanctification from currencies such as emblems and badges. | v3.16.0 |
| loot.legendary | Include legendary drops such as the Warglaives of Azzinoth, Thori’dal and the Eye of Sulfuras. | v3.16.0 |
| loot.items | Show item level, slot, type and item tooltips as the client supplies item details. | v3.16.0 |
| loot.droprates | Estimate drop chances and ranges for eligible sources, difficulties and encounter conditions. | v3.16.0 |
| loot.window | Move the loot window, page or scroll through drops and keep it open while browsing maps. | v3.16.0 |
| loot.dressingroom | Ctrl-click equipment to try it on while retaining the loot page and difficulty. | v3.16.0 |
| loot.memory | Load one boss and difficulty at a time, read visible item details and release data on close. | v3.16.0 |
