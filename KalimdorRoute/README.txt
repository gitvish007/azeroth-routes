Azeroth Routes v3.1 — World of Warcraft 3.3.5a (build 12340)

Install or upgrade
Exit WoW. Extract the KalimdorRoute folder into Interface/AddOns and allow it
to replace the previous files. The TOC must be at Interface/AddOns/KalimdorRoute/
KalimdorRoute.toc. Start WoW and enable Azeroth Routes on character selection.

Follow your character’s progress
On login, the tracker reads this character’s exploration and dungeon credit and
chooses the first unfinished objective in route order on the current continent.
Kalimdor begins in Orgrimmar and Eastern Kingdoms begins in Silvermoon. Both
city gates are landmarks and are skipped when choosing an objective. Completed
pins dim. The gold number is your next objective. Hover a number for its status,
zone coordinates, and any entrance or travel directions. Alternate entrances
marked + are optional. The count shows credited objectives out of 284 on
Kalimdor or 357 in Eastern Kingdoms.

The tracker updates when you discover an area or earn dungeon credit. It also
checks periodically. If the client cannot report a required achievement or
criterion, the tracker says Verify and keeps that stop in route order. When
all of a continent’s objectives have credit, it shows Route complete.

Click the tracker or type /kroute next to open the target’s zone map. Drag the
tracker to move it. The arrow shows the direct bearing relative to the way
your character is facing. Distance is in yards. Follow roads, bridges, boats
and marked entrances around obstacles. The arrow disappears inside instances,
during flights, and where a reliable bearing between map regions is unavailable.
The target name and zone coordinates remain visible in supported locations.

Dungeon and exploration credit
Clear history comes from your character’s Wrath dungeon achievements or their
individual boss criteria. Qualifying heroic clears also count. Scarlet
Monastery’s four wings, Dire Maul’s three wings, and both sides of Stratholme
are checked separately. The two Maraudon paths share the Princess Theradras
achievement. The common Blackrock Spire entrance requires both Lower and Upper
Blackrock Spire. On Quel’Danas, the single island exploration stop is satisfied
by the zone achievement, which accepts any one of the island’s six areas.
Private servers can differ in the historical credit their client reports.

Repeat an objective or revisit a zone
Right-click a completed numbered dungeon or exploration pin to put it back on
your route. When it is your next stop the tracker labels it Redo. Right-click
it again to mark the repeat finished, or Shift-right-click to go back to the
achievement status. Overrides persist for this character and affect the route
count and next target. Your earned WoW achievements stay on the character.

/kroute kalimdor redo 2           Reopen Ragefire Chasm
/kroute kalimdor done 2           Mark that repeat finished
/kroute kalimdor auto 2           Restore automatic achievement tracking
/kroute kalimdor redo zone Durotar   Reopen Durotar exploration stops
/kroute kalimdor auto zone Durotar   Restore achievement tracking in Durotar

A zone command applies to its numbered exploration stops, including stops on
later visits. Dungeon entrances use their individual stop numbers. Use done
or auto when you finish a repeat that already has achievement credit.

Commands and map controls
/kroute                 Show your continent and highlight the next objective
/kroute next            Zoom to the next objective on your current continent
/kroute ek              Show Eastern Kingdoms and its next objective
/kroute kalimdor next    Zoom to the next Kalimdor objective
/kroute ek 279          Inspect The Stockade on the Stormwind City map
/kroute hide            Hide the route pins and tracker
/kroute show            Restore the route and tracker

You can inspect numbered stops or browse the other continent. The tracker
continues to follow your character’s physical continent. Press Next unfinished
on the map to resume following the objective for the continent being viewed.
Outside the two route continents, /kroute ek and /kroute kalimdor open the
respective maps for planning. Solid paths show mapped routes, dotted paths
show approximate approaches, and blue dashes mark boats, flights or portals.

The route uses build 12340 WorldMapArea, WorldMapTransforms, AreaTrigger,
Achievement and Achievement_Criteria records. It matches dungeon portals to
AzerothCore destinations and exploration stops to Wrath zone achievements.
The game supplies its native map artwork.
