# Wrath exit audit

The [Wrath atlas](wrath-interiors.md) adds 16 dungeons and eight raids. This audit identifies destinations to check after the last boss. An exit takes the player out of the instance. A return orb or transporter may only be the first leg. A nearby portal graphic alone does not establish either.

## Trial of the Crusader

The player’s screenshot shows the tracker pointing to the Argent Coliseum while the player stands by the Portal to Dalaran in the Icy Depths. In raid 649, [Anub’arak’s defeat opens the web door and schedules the ending](https://github.com/azerothcore/azerothcore-wotlk/blob/7c830e60a03ba65eb13b4cf6542f3de476f7d049/src/server/scripts/Northrend/CrusadersColiseum/TrialOfTheCrusader/instance_trial_of_the_crusader.cpp#L407-L426). After about 20 seconds, [Tirion summons the mage and portal 195682](https://github.com/azerothcore/azerothcore-wotlk/blob/7c830e60a03ba65eb13b4cf6542f3de476f7d049/src/server/scripts/Northrend/CrusadersColiseum/TrialOfTheCrusader/instance_trial_of_the_crusader.cpp#L901-L909) at **668.15, 134.57, 142.12** on the lower floor. [Spell 68328](https://github.com/azerothcore/azerothcore-wotlk/blob/7c830e60a03ba65eb13b4cf6542f3de476f7d049/data/sql/base/db_world/spell_target_position.sql#L695) takes the player to Dalaran.

To reproduce, finish the Twins and leave Anub’arak alive. The portal must stay unavailable. Defeat Anub’arak and check the lower floor, destination name, route dots and tracker. The portal should sit near the web door, south of the boss. Check both raid sizes and difficulties, then try the separate five-player Trial of the Champion (650), which shares the map art. Check an explicit entrance selection separately from the automatic route. On a live realm, verify portal timing and persistence on re-entry. A restored kill record cannot prove that a temporary portal still exists.

## How to repeat the lookup

1. Read the source map and north, west and elevation from [AreaTrigger.dbc](https://github.com/Elwynsiaa/data/blob/cefe45546e001f7745022479912dd140861a3647/dbc/AreaTrigger.dbc). Join the trigger ID to [areatrigger_teleport](https://github.com/azerothcore/azerothcore-wotlk/blob/7c830e60a03ba65eb13b4cf6542f3de476f7d049/data/sql/base/db_world/areatrigger_teleport.sql#L210-L318). The SQL coordinates are the landing point on the other side. Use the DBC coordinates for the indoor pin.
2. For clickable objects, join the entry in [gameobject](https://github.com/azerothcore/azerothcore-wotlk/blob/7c830e60a03ba65eb13b4cf6542f3de476f7d049/data/sql/base/db_world/gameobject.sql) to [gameobject_template](https://github.com/azerothcore/azerothcore-wotlk/blob/7c830e60a03ba65eb13b4cf6542f3de476f7d049/data/sql/base/db_world/gameobject_template.sql). Check the destination map in [spell_target_position](https://github.com/azerothcore/azerothcore-wotlk/blob/7c830e60a03ba65eb13b4cf6542f3de476f7d049/data/sql/base/db_world/spell_target_position.sql) and inspect the encounter script for spawn timing. Transport deck coordinates use a separate map.
3. Match the elevation and position to the correct plan in [dungeons](../../tools/addon/wrath_dungeons.py) or [raids](../../tools/addon/wrath_raids.py). The table uses world coordinates in yards, in north, west, elevation order. Check the walkable approach, the one-way transitions and the native projection before drawing a marker. The positions below are evidence for testing. A realm can change the destination or spawn timing.

## Other portals

| Instance | Evidence and route |
| --- | --- |
| The Eye of Eternity (616) | Malygos’s defeat [restores the Exit Portal](https://github.com/azerothcore/azerothcore-wotlk/blob/7c830e60a03ba65eb13b4cf6542f3de476f7d049/src/server/scripts/Northrend/Nexus/EyeOfEternity/instance_eye_of_eternity.cpp#L171-L176). [Object 193908](https://github.com/azerothcore/azerothcore-wotlk/blob/7c830e60a03ba65eb13b4cf6542f3de476f7d049/data/sql/base/db_world/gameobject.sql#L87380) at 724.684, 1332.92, 267.234 uses [60474](https://github.com/azerothcore/azerothcore-wotlk/blob/7c830e60a03ba65eb13b4cf6542f3de476f7d049/data/sql/base/db_world/spell_target_position.sql#L657) to return to the outdoor map. |
| The Oculus (578) | Fly down to the first ring. [Orb of the Nexus 188715](https://github.com/azerothcore/azerothcore-wotlk/blob/7c830e60a03ba65eb13b4cf6542f3de476f7d049/data/sql/base/db_world/gameobject.sql#L1392) at 1048.27, 991.311, 361.07 leads outside. [Spells 48760 and 49305](https://github.com/azerothcore/azerothcore-wotlk/blob/7c830e60a03ba65eb13b4cf6542f3de476f7d049/data/sql/base/db_world/spell_target_position.sql#L551-L555) distinguish the orb from the other Nexus Portal, which stays inside. |
| Halls of Reflection (668) | The [rescue ship arrives and lowers its stairs](https://github.com/azerothcore/azerothcore-wotlk/blob/7c830e60a03ba65eb13b4cf6542f3de476f7d049/src/server/scripts/Northrend/FrozenHalls/HallsOfReflection/instance_halls_of_reflection.cpp#L1057-L1127). [The Skybreaker and Orgrim’s Hammer](https://github.com/azerothcore/azerothcore-wotlk/blob/7c830e60a03ba65eb13b4cf6542f3de476f7d049/data/sql/base/db_world/gameobject_template.sql#L21328-L21329) carry [Dalaran portals on deck maps 712 and 713](https://github.com/azerothcore/azerothcore-wotlk/blob/7c830e60a03ba65eb13b4cf6542f3de476f7d049/data/sql/base/db_world/gameobject.sql#L87400-L87403). Both [faction positions](https://github.com/azerothcore/azerothcore-wotlk/blob/7c830e60a03ba65eb13b4cf6542f3de476f7d049/src/server/scripts/Northrend/FrozenHalls/HallsOfReflection/halls_of_reflection.h#L381-L386) project outside the current plan. A boarding instruction avoids plotting a route across the edge of the map. |

## Alternate doors

| Instance | Trigger | Indoor position | Check |
| --- | --- | --- | --- |
| The Culling of Stratholme (595) | 5181 | 2235.44, 1472.05, 132.4 | [Arthas opens the gate](https://github.com/azerothcore/azerothcore-wotlk/blob/7c830e60a03ba65eb13b4cf6542f3de476f7d049/src/server/scripts/Kalimdor/CavernsOfTime/CullingOfStratholme/culling_of_stratholme.cpp#L1181-L1188) at the end of the sequence after Mal’Ganis. |
| Azjol-Nerub (601) | 5113 | 404.28, 53.54, 252.4 | Check the [back exit](https://github.com/azerothcore/azerothcore-wotlk/blob/7c830e60a03ba65eb13b4cf6542f3de476f7d049/data/sql/base/db_world/gameobject.sql#L49124) from the Brood Pit after Anub’arak, beyond the one-way drop. |
| Gundrak (604) | 5233 and 5276 | 1913.79, 644.73, 144 and 1981.12, 841.82, 144 | Gal’darah unlocks [two passages](https://github.com/azerothcore/azerothcore-wotlk/blob/7c830e60a03ba65eb13b4cf6542f3de476f7d049/src/server/scripts/Northrend/Gundrak/instance_gundrak.cpp#L24-L31). [Portal 193213](https://github.com/azerothcore/azerothcore-wotlk/blob/7c830e60a03ba65eb13b4cf6542f3de476f7d049/data/sql/base/db_world/gameobject.sql#L47792) confirms the lower exit by 5233. Do not confuse either with the high entrance platforms. |
| Ahn’kahet (619) | 5235 | 523.23, -300.27, 71.4 | [Back portal](https://github.com/azerothcore/azerothcore-wotlk/blob/7c830e60a03ba65eb13b4cf6542f3de476f7d049/data/sql/base/db_world/gameobject.sql#L2948) beyond Herald Volazj. |
| The Forge of Souls (632) | 5688 | 5684.48, 2537.01, 714.7 | [Portal by Devourer of Souls](https://github.com/azerothcore/azerothcore-wotlk/blob/7c830e60a03ba65eb13b4cf6542f3de476f7d049/data/sql/base/db_world/gameobject.sql#L66208). |
| Pit of Saron (658) | 5683 | 1189.73, 347.86, 629.6 | Verify the route beyond Tyrannus. Both [Frozen Halls exit triggers](https://github.com/azerothcore/azerothcore-wotlk/blob/7c830e60a03ba65eb13b4cf6542f3de476f7d049/data/sql/base/db_world/areatrigger_teleport.sql#L315-L316) lead to map 571 in this database. |

## Internal transfers

- **Naxxramas (533)** has [four exits around the hub](https://github.com/azerothcore/azerothcore-wotlk/blob/7c830e60a03ba65eb13b4cf6542f3de476f7d049/data/sql/base/db_world/areatrigger_teleport.sql#L272-L275). After Kel’Thuzad, the [Orb of Naxxramas](https://github.com/azerothcore/azerothcore-wotlk/blob/7c830e60a03ba65eb13b4cf6542f3de476f7d049/data/sql/base/db_world/gameobject.sql#L2792) at 3495.97, -5357.84, 144.964 [returns players to that hub](https://github.com/azerothcore/azerothcore-wotlk/blob/7c830e60a03ba65eb13b4cf6542f3de476f7d049/data/sql/base/db_world/spell_target_position.sql#L724). The room’s windows are scenery.
- **Ulduar (603)** has a [teleporter by Yogg-Saron’s prison](https://github.com/azerothcore/azerothcore-wotlk/blob/7c830e60a03ba65eb13b4cf6542f3de476f7d049/data/sql/base/db_world/gameobject.sql#L23407) at 1854.82, -11.5608, 334.175. [Expedition Base Camp](https://github.com/azerothcore/azerothcore-wotlk/blob/7c830e60a03ba65eb13b4cf6542f3de476f7d049/data/sql/base/db_world/spell_target_position.sql#L676-L684) returns players to the first floor, near [a Portal to Dalaran](https://github.com/azerothcore/azerothcore-wotlk/blob/7c830e60a03ba65eb13b4cf6542f3de476f7d049/data/sql/base/db_world/gameobject.sql#L34905) at -815.071, -201.373, 429.842. The instance gate is farther south.
- **Icecrown Citadel (631)** has [a Portal to Dalaran](https://github.com/azerothcore/azerothcore-wotlk/blob/7c830e60a03ba65eb13b4cf6542f3de476f7d049/data/sql/base/db_world/gameobject.sql#L66293) at -72.7031, 2282.45, 32.8673 near Light’s Hammer. Other [Scourge Transporters](https://github.com/azerothcore/azerothcore-wotlk/blob/7c830e60a03ba65eb13b4cf6542f3de476f7d049/src/server/scripts/Northrend/IcecrownCitadel/icecrown_citadel_teleport.cpp#L42-L53) can reach that area. The [Frozen Throne trigger](https://github.com/azerothcore/azerothcore-wotlk/blob/7c830e60a03ba65eb13b4cf6542f3de476f7d049/src/server/scripts/Northrend/IcecrownCitadel/icecrown_citadel_teleport.cpp#L108-L130) takes players up. There is no matching return object on the platform in the pinned data. Avoid drawing a reverse path through the air. A Hearthstone or mage portal can get players out after the Lich King.

## Entrance remains the known exit

The remaining 11 maps have an outdoor exit by the original entrance. The script and object checks identified no closer exit spawned by the final victory.

| Instance | Map | Trigger |
| --- | --- | --- |
| Utgarde Keep | 574 | 4741 |
| Utgarde Pinnacle | 575 | 4743 |
| The Nexus | 576 | 4981 |
| Halls of Stone | 599 | 5012 |
| Drak’Tharon Keep | 600 | 5000 |
| Halls of Lightning | 602 | 5091 |
| The Violet Hold | 608 | 5211 |
| The Obsidian Sanctum | 615 | 5241 |
| Vault of Archavon | 624 | 5262 |
| Trial of the Champion | 650 | 5510 |
| The Ruby Sanctum | 724 | 5872 |

The Utgarde exit descriptions in the SQL appear reversed. Match by the DBC source map. Onyxia’s Lair shares its existing map 249 with the Wrath filter. Trigger 1064 serves that entrance.
