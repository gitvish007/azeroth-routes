# Recovering missed encounter victories

## Trial of the Crusader

The screenshot shows three defeated bosses on the arena floor, including the Twin Val’kyr. The guide still points to Faction Champions. The [snapshot.27 baseline](https://github.com/gitvish007/azeroth-routes/tree/v3.16.0-snapshot.27) can miss that victory when the realm sends no combat log spell.

[AzerothCore](https://github.com/azerothcore/azerothcore-wotlk/blob/master/src/server/scripts/Northrend/CrusadersColiseum/TrialOfTheCrusader/instance_trial_of_the_crusader.cpp#L347-L358) has Tirion cast spell 68184 on victory. [TrinityCore 3.3.5](https://github.com/TrinityCore/TrinityCore/blob/3.3.5/src/server/scripts/Northrend/CrusadersColiseum/TrialOfTheCrusader/instance_trial_of_the_crusader.cpp#L194-L204) updates achievement criteria directly and [schedules Tirion’s yell](https://github.com/TrinityCore/TrinityCore/blob/3.3.5/src/server/scripts/Northrend/CrusadersColiseum/TrialOfTheCrusader/trial_of_the_crusader.cpp#L450-L452). The [opposing roster](https://github.com/azerothcore/azerothcore-wotlk/blob/master/src/server/scripts/Northrend/CrusadersColiseum/TrialOfTheCrusader/instance_trial_of_the_crusader.cpp#L1020-L1060) varies by faction and raid size. Counting individual deaths across wipes can award a false victory.

## Repeat the checks

Run from the repository root with Lua 5.1. The [encounter replay](../../tests/addon/test-encounter-progress.lua), [scripted victories](../../tests/addon/test-wrath-events.lua) and [map controls](../../tests/addon/test-route.lua) use simulated client events.

```sh
lua5.1 tests/addon/test-encounter-progress.lua
lua5.1 tests/addon/test-wrath-events.lua
lua5.1 tests/addon/test-route.lua
```

Start each case in the raid (map 649) after Northrend Beasts and Lord Jaraxxus. Leave Faction Champions selected.

| Evidence | Expected visit state |
| --- | --- |
| Tirion (34996) successfully casts 68184, or Highlord Tirion Fordring sends the [English victory yell](https://github.com/azerothcore/azerothcore-wotlk/blob/master/data/sql/base/db_world/creature_text.sql#L17353) beginning “A shallow and tragic victory” via `CHAT_MSG_MONSTER_YELL` | Mark Champions once and guide the player to the Twins. Repeating either signal changes nothing. |
| A matching lockout names Faction Champions as defeated | Restore the same marker. A boss count alone cannot identify the encounter. |
| Both signals are absent and the Twins are confirmed defeated | Recover Champions, mark all four arena encounters complete and route to Anub’arak below. |
| Anub’arak is confirmed defeated in the same raid | Recover the required arena fights and guide the player to the exit. |

The [announcer sequence](https://github.com/azerothcore/azerothcore-wotlk/blob/master/src/server/scripts/Northrend/CrusadersColiseum/TrialOfTheCrusader/instance_trial_of_the_crusader.cpp#L966-L974) establishes the order. Apply recovery to that visit only. Keep the five-player Trial of the Champion (map 650) independent even though both instances share a map file.

In game, open the arena map after the Champions’ outro and again after the Twins. Check the skulls and next target, then re-enter the same save. The screenshot alone cannot establish which signal the realm sent.

## Other instances

The replay starts a fresh visit for each of 489 named encounters on 74 maps. It checks the total marks after each report and rejects any extra optional boss, random alternative or quest summon. There are 95 victories that can establish a missing prerequisite across 36 instances, including this raid. The other 38 maps rely on direct evidence.

- [Classic and The Burning Crusade](classic-tbc-gates.md) covers nine Classic and twelve Burning Crusade instances.
- [Wrath](wrath-gates.md) covers fourteen additional instances.

When adding a rule, verify the door, event state or scripted requirement for this client version. Add the primary encounter IDs to `prerequisites` in [Instances.lua](../../AzerothRoutes/Instances.lua). Update the expected totals for the affected encounter and its successors. Include a counterexample for any optional or independent branch. Changing the route order must never change the inferred marks.

The visit stores recovered encounters in `done`. Only observed member deaths belong in `kills`. The replay verifies a partial Twins fight, repeated signals, a UI reload, an old lockout with a stale selection and a replacement lockout. No recovered mark moves the player, awards achievements or advances repeats.

## Snapshot.28 regression check

Pass an extracted add-on directory with a trailing slash to `tests/addon/test-route.lua` to compare builds. Against snapshot.27 the arena replay failed to advance to Anub’arak after the second Twin died. Against the snapshot.28 source and extracted ZIP it advanced to floor two and all four arena pins showed defeated. The replay also opened loot from the recovered marker.

The local ZIP grew by 2,072 bytes. Running `lua5.1 tools/addon/measure-memory.lua <extracted-directory>/AzerothRoutes` on both builds measured 3,060.7 → 3,074.1 KiB at load and 4,055.7 → 4,069.2 KiB after ten additional cycles. Both runs ended with 1,702 simulated UI objects. These figures measure the Lua harness, which runs outside the client.
