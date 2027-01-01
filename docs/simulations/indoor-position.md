# Why the marker and route diverged in v3.16.0

[Black Temple report #8](https://github.com/gitvish007/azeroth-routes/issues/8) · [Ragefire Chasm report #9](https://github.com/gitvish007/azeroth-routes/issues/9) · [Simulation handbook](README.md)

**Impact.** Indoor guidance could start hundreds of yards away or on another floor. The map, route dots and tracker share one estimate of the player's position. A correct boss name can therefore appear above a misleading route. The reports concern navigation. They give no evidence of lost boss or achievement credit.

**Status.** Reproduced on [stable v3.16.0](https://github.com/gitvish007/azeroth-routes/releases/tag/v3.16.0) with simulated client inputs. Both reports need in-game verification. The screenshots establish the visible errors. They do not record the stream of minimap readings, the exact teleport landing or the server's coordinates.

## What happened

In Black Temple the player used the entrance teleport toward Mother Shahraz. The minimap read **Halls of Anguish** while the add-on drew the player outside **Karabor Sewers**. After the raid defeated the preceding boss, the player walked up to Illidan. The minimap read **Temple Summit**, but the route still began near the sewer entrance. The tracker named the destination correctly. The counter counted encounters on the displayed plan.

In Ragefire Chasm two characters entered normally. The first marker was already outside the corridor before Taragaman died. The second run also had an incorrect marker and route. Ragefire has one plan, so a floor change cannot explain it. Converting the approximate marker in the pre-kill image to plan coordinates gives about 232 yards in a straight line to Taragaman, consistent with the tracker. The amber connector starts from that misplaced marker. Returning to the entrance after Taragaman is expected for the progression route.

## Causes and scope

1. **Lost movement in the shared sampler.** With no native coordinates, [IndoorPosition.lua](../../AzerothRoutes/IndoorPosition.lua) measures changes in a fixed minimap reference. After a successful reading, the old code waited 0.35 seconds before estimating motion from speed and facing. A missing reading erased the reference. The next reading only established a new baseline. Both intervals could disappear before the waiting period expired. A later valid delta could mark the estimate reliable again. Delayed readings could also exceed the single-step limit and be discarded. Repetition accumulates error. No class check is involved. Changing Aspects could change speed, but neither that change nor a particular loss rate is established as the trigger on the live client.
2. **A teleport breaks continuity.** [Instances.lua](../../AzerothRoutes/Instances.lua) accepts native coordinates only on a matching map with a known projection. The screenshots show Outland behind the custom plan. A same-instance teleport can keep the visit alive without supplying a new position. Relative motion cannot recover the missing distance. The old [floor resolver](../../AzerothRoutes/IndoorFloors.lua) interpreted room labels only in Karazhan. Its usual adjacency and staircase checks need a plausible starting point. Walking the final stairs from an estimate still in the sewers cannot establish the summit approach. A nearby encounter can correct a small error, but a remote raid kill cannot locate the player.
3. **Misleading output.** [IndoorRouting.lua](../../AzerothRoutes/IndoorRouting.lua) joins the supplied point to a nearby corridor. An off-plan estimate could still generate a connector and straight-line range. A point inside the wrong plan can even look plausible. Checking terrain alone would miss the second Black Temple image.

## How we isolated the failure

We held the planner inputs fixed, then held the walk fixed and varied only the sensor input. The controls used the Lua 5.1 client simulation. Walking trials used 100 ms ticks, forward movement and a known heading. Each comparison used the same path in both builds.

| Check | Stable result | Candidate result |
| --- | --- | --- |
| 489 entrance-to-boss routes, 489 returns and 3,816 boss pairs assigned to the same entrance | All 4,794 signatures matched snapshots .25 and .28, including all 30 Ragefire and 90 Black Temple cases | Same paths, distances and level cues |
| 3.22-yard walk at each of the 74 first entrances, no native position | Continuous readings passed everywhere. One missing reading left 1.61 yards recorded and the estimate marked reliable on all 74 | All 74 passed with continuous, missing, replaced and delayed readings |
| First walking leg of each of 489 entrance-to-boss routes with one reading missing every two seconds, then separately with two held readings and catch-up | Every leg ended off by more than 0.001 yard in both stress runs | All 489 endpoints within 0.001 yard after the final reading in each run |
| Entrance → Taragaman → entrance, one missing reading every two seconds | Maximum error 31.82 yards. Marker off terrain for 264 of 2,565 ticks | Below 0.001 yard throughout, zero off-terrain ticks |
| No native coordinates, room labels from sewers → Halls → Chamber → summit | Plans 1 → 1 → 1 → 1 | Plans 1 → 5 → 7 → 8. Unavailable X/Y stays unknown |

The missing-sample behavior was present in the first three pilot maps in [snapshot.2](https://github.com/gitvish007/azeroth-routes/commit/1102771), all 50 maps in snapshot.22, and all 74 from snapshot.25 in the versions tested. The Black Temple room replay already failed in snapshot.4. The results do not implicate the late exit changes or the earlier [Taragaman bridge repair](ragefire-bridge.md). The fixed-origin comparison covers ordinary routes, not every possible approach, server shortcut or alternate exit. The loss and hold patterns are injected faults, not measured frequencies.

## Changes and remaining limits

- Keep a short history of pending steps while a reference is stationary. Use a plausible delayed delta once, or use each step's speed and facing if the reference is lost or replaced. Native coordinates still take priority.
- Match unique room names within the current custom map. Preserve measured stair travel, including shared approaches before a fork. If the room and old coordinates disagree after a jump, follow the room and discard the old coordinates. The name of a room cannot supply a precise landing point.
- Pause the marker, dots, bearing and distance when only the floor is known or the estimate stays off terrain or blocked for half a second. Keep sampling for recovery. Facing alone cannot reconstruct strafing, knockbacks or backward travel during a signal gap.

The earlier tests covered continuous movement, stationary pings and calibrated crossings from known starting points. They missed brief outages after a good reading, room-only jumps and the interaction between a wrong origin and the tracker. [Position tests](../../tests/addon/test-indoor-position.lua) now cover the sample patterns, Ragefire round trip, recovery after reload and early room changes on Black Temple passages. [Map tests](../../tests/addon/test-route.lua) exercise actual click handling, floor browsing, route visibility and recovery. Run `python3 tools/releases/build.py` to check both the source and the extracted ZIP.

## Automatic recovery

The following checks cover the shared position service. All inputs come from the local client. The addon does not request or exchange group positions.

1. **Speed changes.** When both zoom settings match, a speed change one tick before the minimap moved could switch the scale for a single reading. The sampler holds the established scale during transitions and requires three consistent readings to change it. The 74 entrance tests vary speed between 7, 9.1, 14 and 21 yards per second and delay displacement by a tick. These are simulated speeds.
2. **Unknown starts.** An observed outdoor entry can start at the portal. Loading inside, enabling internal maps mid-run, a direct instance transfer or a confirmed summon starts a search. Keep boss credit but discard the old coordinates. An interaction within range of certain stationary, pre-pull bosses can narrow the search. Selecting a boss, browsing a floor or seeing a group kill cannot establish a position.
3. **Matching turns.** [IndoorRecovery.lua](../../AzerothRoutes/IndoorRecovery.lua) compares up to 36 points spaced three yards apart with same-floor walking paths. It searches all plans unless a room or landmark identifies one. A fix needs a bend, walkable terrain, a tight cluster on a single floor and three consistent matches nine yards apart. Unresolved cases keep the map and loot available. A valid native position on a known floor can resume guidance immediately.
4. **Sudden movement.** A large unexplained offset immediately pauses guidance. If the next sample returns to the old reference within the walking allowance, the sampler can recover a bad reading. Otherwise it drops the old origin. The [teleporter destinations](https://github.com/azerothcore/azerothcore-wotlk/blob/7c830e60a03ba65eb13b4cf6542f3de476f7d049/data/sql/base/db_world/spell_target_position.sql) use server Y for west and X for north. Tests cover 2 Black Temple, 9 Ulduar and 7 Icecrown Citadel spells. In Black Temple, spells 41566 and 41570 land beyond the floor masks. Simulated northbound walks reach mapped ground after 22 and 12 yards. A different server landing or missing success event can leave recovery dependent on ordinary movement.
5. **Player movement.** [IndoorMotion.lua](../../AzerothRoutes/IndoorMotion.lua) listens for successful movement spells and checks the local recipient for teleports and pulls. Blink and Disengage also require a plausible direction. Charge, Intercept, Intervene, Feral Charge and Shadowstep can end short. Spell ranges bound the search without supplying a distance. A trusted Demonic Circle expires on replacement, removal, death, visit end or timeout. Summon acceptance cannot establish arrival coordinates or prove the server finished the transfer.

### Replay results

Run `lua5.1 tests/addon/test-indoor-recovery.lua --report` at the repository root. For each of 74 instances the [simulation](../../tests/addon/test-indoor-recovery.lua) takes the longest continuous same-floor leg from the entrance-to-boss routes. It replays up to 300 yards from each end with no initial floor or position. The second pass adds a 1.35-yard sway and a 3% speed overestimate. Each trial ends at the first match or the end of the available walk.

| Input | Recovered | Withheld | Mean travel until recovery | Largest error |
| --- | ---: | ---: | ---: | ---: |
| Measured displacement | 124 / 148 | 24 | 137.6 yd | 0.98 yd |
| Estimated movement with noise | 99 / 148 | 49 | 163.6 yd | 3.80 yd |

All 223 reported positions were on the correct floor. The other 73 trials remained unresolved. The Eye of Eternity, Vault of Archavon, Trial of the Crusader and Trial of the Champion produced no match on any of these four walks. Native coordinates were deliberately unavailable. The walks follow the shipped path network, so these results do not predict a success rate for live players taking arbitrary shortcuts.

To simulate enabling the guide after a summon, the suite also starts at the quarter, middle and three-quarter vertices along each leg in both directions. The 888 additional trials produced 359 of 444 measured fixes and 287 of 444 estimated fixes. Across all 1,184 trials the guide resumed 869 times and withheld directions 315 times. Every resumed route started on the correct floor. The largest reported position error was 4.03 yards.

Ragefire Chasm recovered after 100 and 118 yards with measured movement. The noisy outward walk stayed unresolved. The return recovered after 122 yards. Black Temple's longest leg is in the sewers. The separate teleporter and staircase tests cover movement beyond that plan.

## In-game acceptance checks

1. **Black Temple.** Use the entrance teleport toward Mother Shahraz. Check that the plan follows Halls of Anguish and no sewer route remains. Walk onto mapped ground without clicking a correction. After the Council, walk up to Illidan and check for Temple Summit. Record whether and where the marker resumes.
2. **Ragefire Chasm.** Enter normally, change Aspects, cross the bridges, defeat Taragaman and check the return. Repeat on the second character. Record any spontaneous drift before using an optional correction.
3. **Start mid-run.** Accept a summon with the guide running. Repeat with internal maps disabled, then enable them after arrival. Reload inside with a boss defeated. Check that there is no false entrance marker, the defeat stays recorded, and a distinctive walk or native map fix can restore directions without a click.
4. **Movement and controls.** Compare a clear Blink with one stopped by terrain, try Disengage and return to a known Demonic Circle. Compare against walking, mounting and Nitro Boosts. On a native Wrath map check floor browsing, loot and recovery on the current floor. When a case fails, record the build, room, route direction, movement ability, group state, zoom, rotation and the first moment the marker diverged. Keep both issues open pending in-game confirmation.
