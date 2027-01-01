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
- Pause the marker, dots, bearing and distance when only the floor is known or the estimate stays off terrain or blocked for half a second. Keep sampling for recovery. A plausible but misplaced point on the same plan may still need a manual correction. Facing alone cannot reconstruct strafing, knockbacks or backward travel during a signal gap.

The earlier tests covered continuous movement, stationary pings and calibrated crossings from known starting points. They missed brief outages after a good reading, room-only jumps and the interaction between a wrong origin and the tracker. [Position tests](../../tests/addon/test-indoor-position.lua) now cover the sample patterns, Ragefire round trip, recovery after reload and early room changes on Black Temple passages. [Map tests](../../tests/addon/test-route.lua) exercise actual click handling, floor browsing, route visibility and recovery. Run `python3 tools/releases/build.py` to check both the source and the extracted ZIP.

## In-game acceptance checks

1. **Black Temple.** Use the entrance teleport, enter Halls of Anguish and select Mother Shahraz. Confirm the displayed plan follows the player even though the destination is in Den of Mortal Delights. If prompted, click empty walkable terrain at your position. After the Council, walk up to Illidan. Check for Temple Summit, a sensible marker and no sewer route.
2. **Ragefire Chasm.** Enter normally, compare the corridor and first dots, change speed, cross the bridges, defeat Taragaman and check the return. Repeat on the second character. Record any spontaneous drift before using **Shift-click** on walkable terrain to correct it. Needing a correction on every ordinary entry warrants further investigation.
3. **Controls.** Try another custom map with stairs, then a native Wrath map. Check floor browsing, recovery after opening the current map, boss selection and retained kills. If a case fails, record the build, room, route direction, group state, zoom, rotation and the first moment the marker diverged. Keep the corresponding issue open until the player confirms the result.
