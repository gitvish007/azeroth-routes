# Leaving a cleared instance

In Trial of the Crusader, defeat Anub’arak and stay on **The Icy Depths**. The emerald arch marks **Portal to Dalaran** by the web door. Follow the dots south from the boss room and wait for Tirion’s scene. Browsing the arena should leave the tracker on the portal. If the client can’t report your position, use the arch and the hint on the map.

## How the guide chooses

The [exit table](../../AzerothRoutes/IndoorExits.lua) has rules for 23 of the 74 mapped instances. The guide uses the confirmed final encounter for the current wing, including restored kills. A reliable player position takes priority. Otherwise the guide compares routes from the final encounter marker. An entrance estimate on a fresh load is a poor guide to the player’s location after a kill.

When several exits have measured walking routes, the shortest route wins. The guide excludes gates on the wrong side of a one-way drop. If the walk includes an unmeasured transfer or gap, it can still suggest a known local way out without quoting a distance. Clicking a living boss resumes the run. An early **Entrance** selection still works before the final kill. Neither a boss preview nor an exit marker grants progress.

These are expected exit locations for the reference data. The client cannot confirm that a portal is still present or that a scripted gate has opened. A realm can change a script or remove a temporary portal before a player returns to a save. The guide keeps the original entry route in instances without a verified alternative.

## Wrath

See the [Wrath exit audit](wrath-exits.md) for each map, its coordinates, script conditions and in-game checks. The [return positions](https://github.com/azerothcore/azerothcore-wotlk/blob/7c830e60a03ba65eb13b4cf6542f3de476f7d049/data/sql/base/db_world/spell_target_position.sql) for spells 72613, 64014 and 70781 exercise the second leg after a transfer.

| Start | Destination in the simulation |
| --- | --- |
| Anub’arak in Trial of the Crusader | Portal to Dalaran on the same floor, about 120 yards from the boss marker |
| Anub’arak in Azjol-Nerub | Tunnel from the Brood Pit to the back exit |
| Gal’darah in Gundrak | Closer of the two lower exits |
| Kel’Thuzad in Naxxramas | Orb of Naxxramas, then the north portal in the central hall |
| Yogg-Saron in Ulduar | Ulduar Teleporter, then the Dalaran portal at Expedition Base Camp |
| The Lich King in Icecrown Citadel | Hearthstone or mage portal on the Frozen Throne. At Light’s Hammer the instance entrance and the Dalaran portal compete by distance. |
| Halls of Reflection | Use the portal aboard the rescue ship. The deck moves on a separate map. |

## Classic and The Burning Crusade

The audit matched source maps and positions in build 12340’s `AreaTrigger.dbc` against [teleport destinations](https://github.com/azerothcore/azerothcore-wotlk/blob/7c830e60a03ba65eb13b4cf6542f3de476f7d049/data/sql/base/db_world/areatrigger_teleport.sql). It also checked [object positions](https://github.com/azerothcore/azerothcore-wotlk/blob/7c830e60a03ba65eb13b4cf6542f3de476f7d049/data/sql/base/db_world/gameobject.sql) and [navigation polygons](https://github.com/Elwynsiaa/data/tree/cefe45546e001f7745022479912dd140861a3647/mmaps) for return passages. Some doors extend past the cropped floor art. The marker stays at the edge of the map while the tracker continues to the door.

| Instance | Check after the last boss |
| --- | --- |
| The Deadmines | Follow the tunnel behind the ship to Westfall, trigger 121. |
| Blackfathom Deeps | Alliance players can use the [Altar of the Deeps](https://github.com/azerothcore/azerothcore-wotlk/blob/7c830e60a03ba65eb13b4cf6542f3de476f7d049/data/sql/base/db_world/gameobject.sql#L21870) and ask [Morridune](https://github.com/azerothcore/azerothcore-wotlk/blob/7c830e60a03ba65eb13b4cf6542f3de476f7d049/data/sql/base/db_world/smart_scripts.sql#L10486-L10491) for transport to Darnassus. Horde players retain the entrance route. |
| Uldaman | Use the rear passage to the Badlands, trigger 882. Check the amber gap in the approach. |
| Stratholme and Maraudon | Compare the two mapped entrances in each connected interior. Check the service gate after Rivendare and the two paths from Princess Theradras. |
| Dire Maul | Use the broken wall after Alzzin in East, trigger 3197. In West compare the two doors, triggers 3190 and 3191. Keep the wings separate. |
| Karazhan | Only offer the service door at the Broken Stair, trigger 4520, after the [Opera event unlocks it](https://github.com/azerothcore/azerothcore-wotlk/blob/7c830e60a03ba65eb13b4cf6542f3de476f7d049/src/server/scripts/EasternKingdoms/Karazhan/instance_karazhan.cpp#L391-L396). Verify the unmeasured section between floors. |
| The Botanica and The Mechanar | Use the rear portals by Warp Splinter and Pathaleon, triggers 4612 and 4614. |
| Magisters’ Terrace | Use the [Orb of Translocation](https://github.com/azerothcore/azerothcore-wotlk/blob/7c830e60a03ba65eb13b4cf6542f3de476f7d049/data/sql/base/db_world/gameobject.sql#L60865) after [Kael’thas dies](https://github.com/azerothcore/azerothcore-wotlk/blob/7c830e60a03ba65eb13b4cf6542f3de476f7d049/src/server/scripts/EasternKingdoms/MagistersTerrace/boss_felblood_kaelthas.cpp#L128-L132). |

The audit excluded fall volumes in Shadowfang Keep, a jump in Blackrock Spire and trigger 4304 beneath Omor’s platform in Hellfire Ramparts. It also excluded phase-specific objects in Sunwell Plateau and the unconnected Gnomeregan train depot. A short distance on a flat map can hide a drop, a wall or a locked door.

## Replays

Run these with Lua 5.1 from the repository root.

```sh
lua5.1 tests/addon/test-indoor-exits.lua
lua5.1 tests/addon/test-encounter-progress.lua
lua5.1 tests/addon/test-wrath-paths.lua
lua5.1 tests/addon/test-instances.lua
lua5.1 tests/addon/test-route.lua
```

After regenerating paths, check each graph anchor in the exit table. Replay the approach, the last turn and arrival. Try a reload, a fresh lockout and an outdoor preview. In the client, check both raid sizes and difficulties in Trial of the Crusader, the portal spawn timing, and the separate five-player Trial of the Champion.
