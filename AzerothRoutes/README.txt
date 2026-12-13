Azeroth Routes v3.3 — World of Warcraft 3.3.5a (build 12340)

Install
Exit WoW. Extract the AzerothRoutes folder from the release ZIP into
Interface/AddOns/. Check for Interface/AddOns/AzerothRoutes/AzerothRoutes.toc.
Enable Azeroth Routes at character selection. Type /aroute next to open the
map for your next stop. Existing /kroute commands and macros also work.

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
Select Dungeons, Exploration or Both. The map, tracker and completion count
use that filter. Search for an individual stop or choose Whole zones to manage
a zone’s exploration. Select an item and click Reset / redo, Mark done or
Use achievement. Changes apply immediately and are saved for this character.

Find the nearest unfinished objective
The tracker compares your position to unfinished entrance and discovery
coordinates. It checks as you move and prefers objectives on the same landmass.
From Thunder Bluff, Wailing Caverns is closer than Ragefire Chasm when both are
unfinished. Inside a recognized dungeon, the tracker ranks outdoor targets
from its entrance. While browsing a different map it can use your last fix or
zone center. Without a usable location it falls back to numbered route order.
Distances are straight-line yards. Follow the roads and use the travel notes
on the pin when terrain, boats or portals intervene.

Click the tracker or type /aroute next to open the target’s zone map. Drag the
tracker to move it. The gold map number identifies the current target. Hover
a number for its status, coordinates and travel notes. Alternate entrances
marked + are optional. The bearing arrow resumes when the client supplies
comparable outdoor coordinates and a facing direction.

Dungeon and exploration credit
Clear history comes from your character’s Wrath dungeon achievements or their
individual boss criteria. Qualifying heroic clears also count. Scarlet
Monastery’s four wings, Dire Maul’s three wings, and both sides of Stratholme
are checked separately. The two Maraudon paths share the Princess Theradras
achievement. The common Blackrock Spire entrance requires both Lower and Upper
Blackrock Spire. On Quel’Danas, the single island exploration stop is satisfied
by the zone achievement, which accepts any one of the island’s six areas.
Private servers can differ in the historical credit their client reports.

Repeat a dungeon or exploration stop
Use /aroute redo "Ragefire Chasm" to reopen the dungeon. When the add-on sees
your group defeat Taragaman the Hungerer on that repeat, the tracker advances.
Earned achievements remain on your character. Use the full name for a wing,
such as "Scarlet Monastery Library". If a server omits fresh encounter credit,
Mark done is available in the options panel. Revisited exploration stops can
also be marked done there. Right-click a completed pin to reopen it or an open
pin to mark it done. Shift-right-click restores achievement tracking.

Commands
/aroute help                       List commands and their functions
/aroute options                    Open the in-game settings
/aroute filter dungeons            Choose dungeons, exploration or all
/aroute redo "Ragefire Chasm"      Repeat this dungeon
/aroute done "Ragefire Chasm"      Mark this objective finished
/aroute auto "Ragefire Chasm"      Restore achievement tracking
/aroute redo zone "The Barrens"    Reopen exploration across the zone
/aroute                            Show the current continent map
/aroute next                       Open the current target’s zone map
/aroute ek                         Browse the Eastern Kingdoms
/aroute kalimdor next              Open the current Kalimdor target
/aroute ek 279                     Inspect numbered pin 279
/aroute show / hide / toggle       Control tracker and pin visibility

The zone command also accepts done and auto. The previous numbered commands
and /kroute alias continue to work. Browsing another continent keeps the
tracker on the character’s physical continent.

The route uses build 12340 WorldMapArea, WorldMapTransforms, AreaTrigger,
Achievement and Achievement_Criteria records. It matches dungeon portals to
AzerothCore destinations and exploration stops to Wrath zone achievements.
The game supplies its native map artwork.
