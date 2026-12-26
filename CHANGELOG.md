# Changelog

## v3.16.0

### Internal maps for Classic and Burning Crusade

Explore 50 dungeons and raids across 113 floors and wings. Turn on **Internal maps** in `/aroute options` before entering an instance, then press **M** inside.

- Follow the dotted route to the next boss, or left-click a skull to choose your own target, including optional bosses.
- Use the floor dropdown to browse other levels. Select **Follow player** to return to your floor, or click the green arch to find your way back to the entrance.
- Look for red skulls to find bosses required for achievement credit. An **X** marks each defeat recorded in your combat log during this visit.
- Hover over a boss for distance, health and a portrait when available. Right-click a boss or an **X** to browse loot and compare Normal and Heroic drops where available.

When WoW doesn't report your position, the tracker estimates it from your movement. Teleports and joining a run in progress can shift your marker. Amber dots flag gaps where the route is uncertain.

Karazhan’s Servants’ Quarters count as one animal encounter. Defeating Hyakiss, Shadikith or Rokad hides the other two for that run. Shared event markers in Karazhan, Blackrock Depths and Zul’Gurub also recognize individual encounter names reported by the server.

The map and tracker show a boss or creature icon while a portrait loads. The icon stays visible if the model is missing, including when you preview another instance.

Boss portraits refresh as you move between skulls and when the tracker switches targets. The blue destination name at the top of the instance map is larger.

Long floor names have more room in the compact world map dropdown, including **Stables and Servants’ Quarters** in Karazhan.

In Wrath instances and Burning Crusade dungeons, boss health, mana and loot now default to your current difficulty and raid size. You can see estimates before targeting a boss. Live stats take priority as soon as the game reports them.

Right-click empty space on an add-on plan or its preview to go back one floor. On the first floor or **Main Floor**, right-click again to return to the world map. Your destination and progress stay the same.

The top-right dropdown fits the longest floor name in each instance. It and the tracker now show full names such as **Serpent’s Overlook** in Wailing Caverns.

Choosing a living boss or returning to your current floor resumes automatic tracking, so the player arrow follows you upstairs. When you browse another floor, the footer shows your location.

Indoor directions are larger and bright cyan below the map and on the tracker. When you target a nearby living boss such as Jandice Barov, the guide can show a short amber bearing if the map shows a clear approach across overlapping walkways.

Dungeon and raid maps now mark defeated bosses when your client reports named kills for the current lockout. If a defeat is missing, target the boss’s corpse or move your cursor over it to update the map and route.

Indoor routes use less memory, especially when switching targets. Boss stats and portrait references stay packed until you hover over a boss or the tracker.

### Follow bosses on the built-in Wrath map

With **Internal maps** enabled, press **M** and use the game’s floor menu. Left-click a skull to route to it or right-click for loot. Floors without a route, including Frostmourne in Icecrown Citadel, stay open without skulls or dots. The add-on plan opens if the client can’t display the instance map.

- In Ragefire Chasm, the dots follow the east bridge directly to Taragaman’s platform.

### Preview instances from the world map

Middle-click a dungeon or raid pin on the continent or zone map without changing your route. Browse floors, inspect bosses and right-click for loot in Azeroth Routes previews, even when **Internal maps** is off. Wrath previews use the built-in map with skulls when available. Shift-middle-click for the plain map and the **Boss loot** menu.

The Banquet Hall map now includes the Gatehouse staircase and upper landing. The dots and tracker guide you along the stairs even when the floor changes partway up or down.

Karazhan starts with **Moroes**. You can still select **Attumen the Huntsman** or the animal boss for an optional detour.

The path from **Attumen the Huntsman** to **Moroes** now leads back through the Gatehouse and up the main stairs. Players already on the upper ramp can still use that exit.

Boss loot now shows legendary drops such as both Warglaives of Azzinoth, Thori’dal and the Eye of Sulfuras.

Boss loot lists gear and other items first, followed by tokens, mounts and companions, quest items, recipes, currency and trade goods. Marks of Sanctification stay together under **Token**. Emblems and badges now show **Currency**.

### Try on gear from the loot list

Ctrl-click equipment to try on several items in a row. The loot window keeps your page and difficulty when the dressing room replaces the map.

Hover over a loot item for its estimated drop rate on the selected difficulty. Estimates use default AzerothCore rates and show when a chest, quest or encounter variant matters. Your realm’s rates may differ.

### Lower memory use

Instance previews read bosses for the floors you open. Live navigation loads paths and terrain as needed and releases them when you leave or disable internal maps. The loot window loads one boss and difficulty at a time and clears the list when closed. Installation still takes one folder.

When overlapping walkways make a nearby boss look hundreds of walking yards away, a short amber line can show the direction to the boss. Cyan dots still follow the corridor when your recent steps identify the ledge.

After the final boss, the guide looks for the nearest usable exit it knows. In Trial of the Crusader, follow **Portal to Dalaran** on **The Icy Depths** and wait for Tirion to open it. Hover over the emerald arch or tracker for instructions. Where no shortcut is mapped, the guide leads back to the entrance. Click a living boss to keep exploring.

Outdoor maps reuse dots and connector lines across waypoints and skip drawing parts hidden behind labels. Repeated map updates leave unchanged markers in place.

When you preview an instance from outside, the boss tooltip shows the mode beside health. For example, `(10n)` means 10-player Normal in Icecrown Citadel, `(10)` means 10-player in Ulduar and `(h)` means Heroic in a dungeon. Change the loot filters and hover again to compare estimates. Inside the instance, boss health still follows your actual difficulty.

Automatic routes skip optional encounters across dungeons and raids. Ragefire Chasm starts with **Taragaman the Hungerer**. Hover over a skull to see whether the boss is optional, or left-click to visit it for loot.

### Recover missed boss victories

In Trial of the Crusader, the guide recognizes Tirion’s Faction Champions victory speech. If the announcement is missed, defeating the Twin Val’kyr restores the Champions marker and directs you to Anub’arak.

Across 36 instances, a later victory can restore earlier encounters required to unlock it, including on a matching save. These corrections affect the map and route only. Optional bosses and achievement credit stay unchanged.

Return to the same saved raid or dungeon to resume guidance with your confirmed kills and chosen boss, even after the bodies disappear. Each character, difficulty and raid size keeps separate progress until the lockout resets.

**Reset run** becomes unavailable after your first confirmed or restored boss defeat. Your marks survive a UI reload.

The map and tracker can now show **Boss above** or **Boss below** and guide you along the corridor when your marker covers a boss on another level. **Check level** flags an uncertain approach.

Hover over a skull or the tracker for short tips on opening doors, summoning bosses and starting events, including Jandice’s side stairs in Scholomance and the optional beasts in Karazhan.

The guide tracks progress along stairs between floors. Karazhan now shows which way to take the stairs and recognizes the Grand Ballroom near the edge of the Banquet Hall map, avoiding a detour back through the Gatehouse.

The tracker and blue dots now follow bends on mapped stairs between floors. When a passage extends beyond the map, your marker stays at the edge during the crossing. Taking a different staircase to the same floor is less likely to send you back.

### Browse Wrath boss loot

Select a dungeon or raid in `/aroute options` and click **Boss loot**. On the map, right-click a skull or use **Boss loot** on a plain Wrath map.

Use **25-player** and **Heroic** where available to compare drops. Outdoor previews start on **Normal** for dungeons and **10-player Normal** for raids. Hover over an item for its estimated drop rate.

### Follow routes inside Wrath dungeons and raids

With **Internal maps** enabled, press **M** inside any Wrath dungeon or raid to follow the boss route. Hover over skulls for encounter tips and right-click for loot. Watch the map footer for lifts, portals and drake flights.

- Loot filters stay selected when you switch bosses, change floors or reopen loot. Zooming out, switching instances or changing the actual raid size or difficulty resets them.
- Standing over Rattlegore in Scholomance now shows **Boss below** when your approach identifies the upper walkway. If the guide cannot distinguish the two levels, it shows **Check level** and hides the distance.

Zone map labels stay clear of the bottom controls and nearby labels. You can now click **#288 Temple of Ahn’Qiraj** above the toolbar in Silithus. The dot still marks the entrance.

## v3.15

- Fixed Halls of Stone and other Burning Crusade and Wrath dungeons that could appear **Complete** after a Heroic clear alone. Both Normal and Heroic achievements now count separately. If you've earned only one, the dungeon stays on your route as **Partial**. Hover over it to see which difficulty you still need.
- Moved the **Dungeon Finder** tip below **Search** in **Dungeons → Wrath**. It explains how to queue for the difficulty you need and teleport inside. Individual tooltips now focus on the selected dungeon.
