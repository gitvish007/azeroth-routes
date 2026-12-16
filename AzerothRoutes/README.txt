Azeroth Routes v3.12 — World of Warcraft 3.3.5a (build 12340)

Install
Exit WoW. Extract the AzerothRoutes folder from the release ZIP into
Interface/AddOns/. Check for Interface/AddOns/AzerothRoutes/AzerothRoutes.toc.
Enable Azeroth Routes at character selection. Login and /reload print the
installed version and the settings and help commands in chat.

In game, type /aroute to open your continent map. Click the tracker or type
/aroute next to open your next stop’s zone map. Type /aroute help for the
full command list.

Choose what to track
Click the Azeroth Routes minimap icon or type /aroute options. Left-drag the
icon around the minimap rim to move it. Its position is saved per character.
Choose the Exploration, Dungeons or Raids tab. Each list shows up to 14
entries per page. The Track checkbox is on the first row, with the continent
or expansion filters directly below.

• In Dungeons and Raids, choose an expansion in the first column to see its
  instances in the second. The tabs share the expansion checkboxes. Search
  looks within the checked expansions.
• In Exploration, follow the Continent, Region and Area columns. For example,
  choose Outland, then Hellfire Peninsula, then Thrallmar. Select the region
  to manage all its areas at once. With only Kalimdor checked, the browser
  shows only Kalimdor and its regions and areas.

The browser uses your checked continents or expansions even when the tab's
Track checkbox is off. Map pins follow the activities and locations you track.
Your manually chosen current destination stays visible on both map views.
Completed entries remain in settings. Select an entry and click
Reset / redo, Mark done or Use achievement to change its progress.

Choose your current destination
On a continent map, left-click or right-click a pin to open its zone map.
On a zone map, left-click the pin to make it current or right-click to mark
it done. An alternate entrance acts on its dungeon. You can also select an
area, dungeon or raid in the route window and click Make current.
Click the tracker or type /aroute next to see its pin. This destination stays
selected across logins and takes priority over your tracking filters. If it is on
another continent, the tracker names that continent until you get there.

Earning the discovery or instance credit resumes nearest-stop navigation.
Click Reset Navigation to resume it early. To revisit an already discovered
area, click Reset / redo and then Make current. Reaching its waypoint within
7 yards completes that exploration repeat.

Global Reset clears manual completions, queued repeats, partial boss credit
for repeats and the current destination on this character. Confirm the reset
to rebuild all route progress from your achievements, across all continents.

Find the nearest unfinished objective
The tracker compares your position to unfinished entrance and discovery
coordinates. It checks as you move and prefers objectives on the same landmass.
From Thunder Bluff, Wailing Caverns is closer than Ragefire Chasm when both are
unfinished. Inside dungeons and raids, navigation pauses automatically.
While you browse another map outdoors, the arrow can use the last position
in your current zone or estimate a bearing from its center. Without a usable
location it falls back to numbered route order.
With an outdoor position and facing, the arrow gives a compass bearing to a
target anywhere on your continent. From Eversong Woods it can point toward
Stratholme or Zul’Mashar in Eastern Plaguelands. Straight-line yardage appears
with a live player position on the same terrain as the target. Use the pin’s
travel notes for crossings between separate regions.

Click the tracker or type /aroute next to open the target’s zone map. The gold
map number identifies the current target. Hover a number for its status,
coordinates and travel notes. Zone and continent maps show unfinished stops,
including queued repeats, with their original numbers. An alternate entrance
marked + appears while its dungeon is pending.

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
Open the route window, choose Exploration and select Outland under Continent.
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
seven zones. Check each visible pin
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
also be marked done there. Shift-right-click a zone-map pin to restore
achievement tracking. To put a finished
stop back on the map, use Reset / redo in its tab or /aroute redo "name".

Commands
/aroute help                       Show one bullet per command in chat
/aroute options                    Open the route window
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
/aroute ek 279                     Inspect pin 279 when tracked and unfinished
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
