-- The 3.3.5a combat log can report a scripted victory instead of a death.
-- Only match successful casts from the encounter's own actors. This returns
-- a visit marker for Instances.lua and never changes achievement or repeat credit.
AzerothRouteWrathEvents = {}

-- Each row gives the instance and winning pin, followed by the allowed
-- casters if different from the pin. Entries follow AzerothCore's
-- instance_encounters and the corresponding Northrend encounter scripts.
local victories = {
    [59450] = {533, 30549}, -- Rivendare, after all Four Horsemen fall
    [58630] = {595, 26533}, -- Mal'Ganis escapes
    [59046] = {599, 28234, 28070, 31366}, -- Brann completes the Tribunal
    [61863] = {600, 26632}, -- Tharon'ja
    [65195] = {603, 32857, 32857, 32927, 32867}, -- last surviving council member
    [64899] = {603, 32845}, -- Hodir
    [64985] = {603, 32865}, -- Thorim
    [65074] = {603, 32906}, -- Freya
    [64393] = {603, 33350}, -- Mimiron's surrender after all three machines shut down
    [62940] = {603, 33350}, -- Mimiron's exit at the end of the same scene
    [65184] = {603, 32871}, -- Algalon (his exit teleport also plays on timeout)
    [72137] = {631, 37215, 37547}, -- enemy hull explodes (72134 means a wipe)
    [72959] = {631, 37215, 37215, 37540}, -- friendly gunship, either faction
    [72340] = {631, 37215, 37215, 37540}, -- teleport to Deathbringer's Rise on victory
    [72928] = {631, 37813}, -- Deathbringer Saurfang
    [72706] = {631, 36789}, -- Valithria healed to full
    [71189] = {631, 36789}, -- Dreamwalker's Rage on success
    [68184] = {649, 34781, 34996}, -- Tirion credits the defeated Faction Champions
    -- One of the three selected Grand Champions casts this once on surrender.
    [68572] = {650, 34705, 34705, 34702, 34701, 34657, 34703, 35572, 35569, 35571, 35570, 35617},
    [68575] = {650, 35119}, -- Eadric
    [68574] = {650, 34928}, -- Paletress
    [68663] = {650, 35451}, -- Black Knight, final form
    [72830] = {668, 36954, 36955, 37554}, -- Jaina or Sylvanas on the rescue ship
}

function AzerothRouteWrathEvents.Victory(map, spell, source, encounterID, engaged)
    local row = victories[spell]
    if not row or row[1] ~= map then return end
    -- Require a group tag on this exact spawn, as in DungeonRuns.
    if spell == 58630 and not engaged[source] then return end
    local caster = encounterID(source)
    local firstCaster = #row == 2 and 2 or 3
    for i = firstCaster, #row do
        if row[i] == caster then return row[2] end
    end
end
