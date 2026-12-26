-- Replay build 12340 combat log arguments through the real visit tracker.
local root = arg[1] or 'AzerothRoutes/'
dofile(root..'Data.lua')
dofile(root..'DungeonRuns.lua')
dofile(root..'InteriorData.lua')
dofile(root..'IndoorTerrain.lua')
dofile(root..'IndoorPaths.lua')
dofile(root..'FloorArt.lua')
dofile(root..'TransitionData.lua')
dofile(root..'WrathData.lua')
dofile(root..'WrathEvents.lua')
dofile(root..'IndoorFloors.lua')
dofile(root..'IndoorRouting.lua')
dofile(root..'IndoorExits.lua')

local function noop() end
local refreshes = 0
AzerothRouteIndoorPosition = {Start=noop, Stop=noop, Encounter=noop}
AzerothRoutePointer = {Instance=noop}
AzerothRouteInstanceMap = {Enter=noop, Close=noop, Refresh=function() refreshes = refreshes + 1 end}
dofile(root..'Instances.lua')
local guide = AzerothRouteInstances
guide.StartLockouts, guide.StopLockouts, guide.RequestLockout = noop, noop, noop
local saved = {internalMaps=true}
local name, kind, difficulty
function GetInstanceInfo() return name, kind, difficulty end
local function visit(id, level)
    guide:Location(saved)
    name = AzerothRouteInteriors[id].name
    kind = (id == 533 or id == 603 or id == 631 or id == 649) and 'raid' or 'party'
    difficulty = level or 1
    guide:Location(saved, kind)
    assert(guide.id == id and guide:CanReset(), name)
    return saved.instanceRun.done
end

local function guid(npc, prefix)
    return ('0x%s%06XABCDEF'):format(prefix or 'F130', npc)
end
local function cast(npc, spell)
    guide:CombatLog(12345, 'SPELL_CAST_SUCCESS', guid(npc), 'actor', 0, nil, nil, 0, spell)
end
local function victory(done, key, caster, spell)
    local before = refreshes
    cast(caster, spell)
    assert(done[key] and refreshes == before + 1, name..' '..key)
    cast(caster, spell)
    assert(refreshes == before + 1, 'duplicate victory advanced the route')
end

-- One champion casts the completion spell once all three have yielded.
local done = visit(650, 2)
guide:CombatLog(12345, 'PARTY_KILL', '0x0000000000123456', 'player', 0x512,
                guid(34702), 'champion', 0x10a48)
assert(not next(done), 'one champion cannot complete the event')
guide:CombatLog(12345, 'SPELL_CAST_START', guid(35572), 'champion', 0, nil, nil, 0, 68572)
guide:CombatLog(12345, 'SPELL_CAST_SUCCESS', guid(35572, 'F140'), 'pet', 0, nil, nil, 0, 68572)
cast(35451, 68572)
assert(not next(done), 'cast start or wrong actor')
victory(done, 34705, 36085, 68572)
cast(35119, 68574)
assert(not done[34928] and not done[35119], 'wrong challenger')
victory(done, 35119, 35518, 68575)
cast(34928, 68574)
assert(not done[34928], 'mutually exclusive challengers')
victory(done, 35451, 35451, 68663)
assert(guide:Entrance())
done = visit(650)
victory(done, 34705, 34702, 68572)
victory(done, 34928, 34928, 68574)
-- Some champions have a VehicleId, even on the same encounter marker.
done = visit(650)
guide:CombatLog(12345, 'SPELL_CAST_SUCCESS', guid(35572, 'F150'), 'champion', 0, nil, nil, 0, 68572)
assert(done[34705], 'vehicle caster')

-- Only two prisoners can be released. Never invent a third kill or send
-- the group to unopened cells. Browsing loot in a preview still shows all.
done = visit(608)
local prisoners = guide.map.floors[1].bosses
assert(guide.boss == prisoners[7] and not prisoners[1].optional)
guide:ImportDefeats({prisoners[2][1]})
assert(guide:Available(prisoners[1]) and guide:Done(prisoners[2]))
guide:ImportDefeats({prisoners[4][1]})
for i = 1, 6 do
    local dead = i == 2 or i == 4
    assert(guide:Available(prisoners[i]) == dead and guide:Done(prisoners[i]) == dead)
end
guide:ImportDefeats({prisoners[1][1]})
assert(not guide:Done(prisoners[1]) and guide.boss == prisoners[7])

-- Only the party-tagged Mal'Ganis can complete the escape. A fresh visit
-- cannot reuse a tag from an earlier run, even when the GUID is identical.
done = visit(595, 2)
local function damage(flags)
    guide:CombatLog(12345, 'SPELL_DAMAGE', '0x0000000000123456', 'player', flags,
                    guid(31217), "Mal'Ganis", 0x10a48, 1234)
end
damage(0x548)
cast(31217, 58630)
assert(not next(done))
damage(0x512)
victory(done, 26533, 31217, 58630)
done = visit(595, 2)
cast(31217, 58630)
assert(not next(done))

victory(visit(599, 2), 28234, 31366, 59046)
victory(visit(600), 26632, 26632, 61863)
victory(visit(668), 36954, 36955, 72830)
victory(visit(668, 2), 36954, 37554, 72830)
victory(visit(533), 30549, 30549, 59450)
victory(visit(649), 34781, 34996, 68184)

done = visit(603, 2)
cast(34996, 68184)
cast(33070, 62940) -- Algalon's timeout uses the same teleport as Mimiron's outro.
cast(33432, 62940)
assert(not next(done))
victory(done, 32857, 33693, 65195)
victory(done, 32845, 32846, 64899)
victory(done, 32865, 33147, 64985)
victory(done, 32906, 33360, 65074)
victory(done, 33350, 33350, 62940)
victory(done, 32871, 33070, 65184)
victory(visit(603), 33350, 33350, 64393)

done = visit(631, 4)
cast(37215, 70446)
cast(37540, 71284)
cast(37547, 72134)
assert(not next(done), 'gunship reset')
victory(done, 37215, 38700, 72959)
victory(done, 37813, 38583, 72928)
victory(done, 36789, 38174, 72706)
done = visit(631)
victory(done, 37215, 37215, 72340)
victory(done, 36789, 36789, 71189)
victory(visit(631), 37215, 37547, 72137)
print('Verified Wrath scripted victories, alternate casters and visit isolation.')
