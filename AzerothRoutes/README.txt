Azeroth Routes v3.8 — World of Warcraft 3.3.5a (build 12340)

Install
Exit WoW. Extract the AzerothRoutes folder from the release ZIP into
Interface/AddOns/. Check for Interface/AddOns/AzerothRoutes/AzerothRoutes.toc.
Enable Azeroth Routes at character selection. Type /aroute next to open the
map for your next stop. Replace /kroute with /aroute in existing macros.

Upgrading from KalimdorRoute (v3.1 or earlier)
With WoW closed, move the old KalimdorRoute add-on folder out of Interface/AddOns/
and install AzerothRoutes. To keep manual overrides and tracker settings,
open WTF/Account/<account>/<realm>/<character>/SavedVariables/ for each
character before the first v3.2 login. Copy KalimdorRoute.lua to AzerothRoutes.lua
in that same directory. Keep the original as a backup. If AzerothRoutes.lua
already exists, keep that file to retain the character’s current settings.
WoW supplies earned achievement credit even when you start with fresh settings.

Choose what to track
Open Interface > AddOns > Azeroth Routes, or type /aroute options.
Check any combination of Dungeons, Raids and Exploration. Clear all three to
hide objectives. Each activity shows the filters that apply to it.

• Dungeons and Raids show Expansion. Choose Classic, Burning Crusade, Wrath
  or a combination to select instance entrances.
• Exploration shows Continent. Choose any combination of Eastern Kingdoms,
  Kalimdor, Outland and Northrend. All four start enabled. On upgrade,
  characters that tracked all previous continents also track Northrend.
• Mixed activities show both rows. For Classic dungeons and Eastern Kingdoms
  exploration, check Dungeons and Exploration. Select only Classic under
  Expansion and only Eastern Kingdoms under Continent. Eversong Woods,
  Ghostlands and Eastern Plaguelands all qualify for exploration.

The map, tracker and completion count use this character’s selections. Search
for an individual stop or choose Whole zones to manage a zone’s exploration.
Select an item and click Reset / redo, Mark done or Use achievement.

Find the nearest unfinished objective
The tracker compares your position to unfinished entrance and discovery
coordinates. It checks as you move and prefers objectives on the same landmass.
From Thunder Bluff, Wailing Caverns is closer than Ragefire Chasm when both are
unfinished. Inside dungeons and raids, navigation pauses automatically.
While browsing another map outdoors, the tracker can use your last fix or
zone center. Without a usable location it falls back to numbered route order.
With an outdoor position and facing, the arrow gives a compass bearing to a
target anywhere on your continent. From Eversong Woods it can point toward
Stratholme or Zul’Mashar in Eastern Plaguelands. Straight-line yardage appears
when the player and target share terrain. Use the pin’s travel notes for
crossings between separate regions.

Click the tracker or type /aroute next to open the target’s zone map. The gold
map number identifies the current target. Hover a number for its status,
coordinates and travel notes. Alternate entrances marked + are optional.

Move or recover the navigation window
The tracker starts locked. Clear Lock position in settings or type
/aroute unlock, drag the window into place, then use /aroute lock. Clicking a locked
tracker still opens the target map. Reset position in settings or /aroute reset
enables tracking and restores its default location near the top center of the
screen. It preserves the character’s lock setting, filters and progress.

Classic raid entrances
Kalimdor: Onyxia's Lair, Ruins of Ahn'Qiraj (AQ20), Temple of Ahn'Qiraj (AQ40).
Eastern Kingdoms: Molten Core, Blackwing Lair and Zul'Gurub.
Onyxia uses the level 80 encounter in 3.3.5a; a previously earned level 60
achievement also counts. Onyxia is listed under Classic. The Culling of
Stratholme is listed under Wrath.

Explore Outland
In Interface Options, select Exploration and select Outland under Continent.
For only Outland exploration, enter /aroute filter exploration followed by
/aroute continent outland. The arrow points to the nearest missing discovery
while you are outdoors in Outland. It advances on the client’s exploration
credit, including individual areas of partially completed zone achievements.
Shattrath City counts toward Explore Terokkar Forest.

Explore Northrend
Choose Exploration and Northrend under Continent. To track only Northrend
exploration from chat, enter /aroute filter exploration followed by
/aroute continent northrend. Use /aroute northrend for the numbered overview.
The arrow follows the nearest missing discovery across the nine Northrend
zone achievements. All 131 stops use exploration credit, including outdoor
landmarks named for instances.

Burning Crusade dungeon and raid entrances
Outland has 13 dungeons and five raids. The tour begins at Hellfire Citadel.
Pins 1–18 are the entrances. Pins 19–155 mark the exploration areas in all
seven zones. The full overview connects the numbered stops. Check each pin
for local directions, especially in Coilfang Reservoir and Tempest Keep.
Old Hillsbrad Foothills (Kalimdor #269), The Black Morass (Kalimdor #270),
and Magisters' Terrace (Eastern Kingdoms #3) use their original pin numbers.
The four additional raids in Azeroth are The Battle for Mount Hyjal, Karazhan,
Zul'Aman, and Sunwell Plateau.

Inside dungeons and raids
The add-on hides the map pins and tracker, releases the active route overlay,
and stops position polling and full achievement scans. A combat listener
records boss credit when a repeat is queued for this instance type. Leaving
the instance refreshes your credit and restores your tracking preferences.

Dungeon, raid and exploration credit
Clear history comes from your character’s Wrath dungeon achievements or their
individual boss criteria. Qualifying heroic clears also count. Scarlet
Monastery’s four wings, Dire Maul’s three wings, and both sides of Stratholme
are checked separately. The two Maraudon paths share the Princess Theradras
achievement. The common Blackrock Spire entrance requires both Lower and Upper
Blackrock Spire. On Quel’Danas, the single island exploration stop is satisfied
by the zone achievement, which accepts any one of the island’s six areas.
Private servers can differ in the historical credit their client reports.

Repeat a dungeon, raid or exploration stop
Use /aroute redo "Ragefire Chasm" to reopen the dungeon. When the add-on sees
your group defeat Taragaman the Hungerer on that repeat, it marks the stop done.
The next destination appears on exit. Use /aroute redo "Molten Core" to
queue a raid repeat; Ragnaros is its completion boss.
Earned achievements remain on your character. Use the full name for a wing,
such as "Scarlet Monastery Library". If a server omits fresh encounter credit,
Mark done is available in the options panel. Revisited exploration stops can
also be marked done there. Right-click a completed pin to reopen it or an open
pin to mark it done. Shift-right-click restores achievement tracking.

Commands
/aroute help                       Show one bullet per command in chat
/aroute options                    Open the in-game settings
/aroute expansion tbc              Track Burning Crusade instances
/aroute continent outland          Track exploration in Outland
/aroute outland                    Browse Outland on the world map
/aroute northrend                  Browse the Northrend exploration map
/aroute filter raids               Raids only; use settings for mixed categories
/aroute filter all                  All categories; none clears the selection
/aroute redo "Ragefire Chasm"      Repeat this dungeon
/aroute done "Ragefire Chasm"      Mark this objective finished
/aroute auto "Ragefire Chasm"      Restore achievement tracking
/aroute redo zone "The Barrens"    Reopen exploration across the zone
/aroute                            Show the current continent map
/aroute next                       Open the current target’s zone map
/aroute ek                         Browse the Eastern Kingdoms
/aroute kalimdor next              Open the current Kalimdor target
/aroute ek 279                     Inspect numbered pin 279
/aroute show                       Show tracking
/aroute hide                       Hide tracking
/aroute toggle                     Switch tracking on or off
/aroute lock                       Lock the tracker in place
/aroute unlock                     Allow dragging the tracker
/aroute reset                      Show the tracker in its default position

The expansion presets are classic, tbc, wrath, all and none. The continent
presets are ek, kalimdor, outland, northrend, all and none. The zone command also accepts done and
auto. Numbered pins still work with /aroute. Browsing another continent keeps
the tracker on the character’s physical continent.

The route uses build 12340 WorldMapArea, WorldMapTransforms, AreaTrigger,
Achievement and Achievement_Criteria records. It matches dungeon portals to
AzerothCore destinations and exploration stops to Wrath zone achievements.
The game supplies its native map artwork.
