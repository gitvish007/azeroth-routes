-- Lua 5.1, with 3.3.5a combat log arguments and no WoW frames.
local root = arg[1] or 'AzerothRoutes/'
dofile(root..'Data.lua')
dofile(root..'DungeonRuns.lua')
dofile(root..'InteriorData.lua')
dofile(root..'IndoorTerrain.lua')
dofile(root..'IndoorPaths.lua')
dofile(root..'IndoorFloors.lua')
dofile(root..'TransitionData.lua')
dofile(root..'IndoorTravel.lua')
dofile(root..'IndoorRecovery.lua')
dofile(root..'IndoorPosition.lua')
dofile(root..'IndoorRouting.lua')
dofile(root..'IndoorExits.lua')
local handlers = {}
function CreateFrame()
    return {
        RegisterEvent = function(self, event) handlers[event] = self end,
        UnregisterEvent = function(_, event) handlers[event] = nil end,
        SetScript = function(self, key, fn) self[key] = fn end,
    }
end
local function fire(event, ...)
    local frame = assert(handlers[event], event)
    frame:OnEvent(event, ...)
end
local atlas = AzerothRouteInteriors
local saved = {enabled = true, internalMaps = true}
local name, difficulty, mapID, zone, kind
local mapFile, level, px, py, facing = '', 0, 0, 0, 0
function GetInstanceInfo() return name, kind, difficulty, '', kind == 'raid' and 10 or 5, nil, nil, mapID end
function GetRealZoneText() return zone end
function GetZoneText() return zone end
function GetMapInfo() return mapFile end
function GetCurrentMapDungeonLevel() return level end
function GetPlayerMapPosition(unit) assert(unit == 'player'); return px, py end
function GetPlayerFacing() return facing end

local pointer, view = {}, {entries = 0, updates = 0}
AzerothRoutePointer, AzerothRouteInstanceMap = pointer, view
function pointer:Instance(guide, enabled) self.guide, self.enabled = guide, enabled end
function view:Enter() self.entries = self.entries + 1 end
function view:Refresh() self.updates = self.updates + 1 end
function view:ManualFloor(fi) self.manual = fi end
function view:Open() self.open = true end
function view:Close() self.open = false end

local guide
local function reload()
    dofile(root..'Instances.lua')
    dofile(root..'IndoorLockouts.lua')
    guide = AzerothRouteInstances
    guide:Location(saved, kind, nil, 'unknown')
end
local function enter(instance, mode, stop, instanceType)
    name, difficulty, kind = instance, mode or 1, instanceType or 'party'
    guide:Location(saved, kind, stop, 'entry')
    assert(guide:Active() and pointer.guide == guide and pointer.enabled, name)
end
local function combat(event, npc, flags)
    guide:CombatLog(12345, event, '0x0000000000123456', 'party member', flags,
        ('0xF130%06XABCDEF'):format(npc), 'localized name', 0x10a48)
end
local function kill(npc) combat('PARTY_KILL', npc, 0x512) end
local function target(npc)
    assert(guide.boss and guide.boss[5][1] == npc, 'expected target '..npc)
    assert(guide.map.floors[guide.targetFloor].bosses[guide.targetIndex] == guide.boss)
end
local function inside(x, y)
    assert(x >= 0 and x <= 1 and y >= 0 and y <= 1, 'position outside floor')
end
reload()
assert(not guide:Active() and not guide:CanReset())

-- Each instance must resolve by its stock name without a numeric ID. Verify
-- every image, position, NPC and variant in the shipped atlas.
local maps, floors, encounters = 0, 0, 0
for id, map in pairs(atlas) do
    enter(map.name)
    assert(guide.map == map and guide.boss and #map.floors > 0, map.name)
    assert(#map.file > 0 and next(map.bounds) and map.floors[1].entry)
    maps = maps + 1
    local npcs = {}
    for fi, floor in ipairs(map.floors) do
        floors = floors + 1
        local image = assert(io.open(root..'Interiors/'..id..'-'..fi..'.tga', 'rb'))
        local header = image:read(18)
        assert(#header == 18 and header:byte(3) == 2 and header:byte(17) == 32 and header:byte(18) == 8, 'expected uncompressed RGBA')
        assert(header:sub(13,16) == string.char(0,4,0,2), 'expected a 1024 by 512 plan')
        assert(image:seek('end') == 18 + 1024 * 512 * 4, 'truncated plan')
        image:close()
        assert(#floor.name > 0 and floor.size > 0 and floor.west and floor.north)
        if floor.entry then inside(unpack(floor.entry)) end
        for bi, boss in ipairs(floor.bosses) do
            encounters = encounters + 1
            assert(#boss[1] > 0 and #boss[2] > 0 and #boss[5] > 0)
            inside(boss[3], boss[4])
            for _, npc in ipairs(boss[5]) do
                assert(npc > 0 and not npcs[npc], 'ambiguous encounter '..npc)
                npcs[npc] = true
            end
            assert(not boss.path and not boss.from, "obsolete sequential boss path")
        end
    end
    for variant, npc in pairs(map.variants) do
        assert(npcs[npc] and not npcs[variant], 'unknown or duplicate variant '..variant)
    end
    -- Completing the automatic sequence should always produce a valid
    -- return portal, without needing any optional summons or rare spawns.
    assert(guide:CanReset())
    while guide.boss do
        local nextBoss = guide.boss
        assert(not nextBoss.questOnly and not guide:Done(nextBoss))
        assert(not nextBoss.optional, 'automatic detour to '..nextBoss[1])
        for _, npc in ipairs(nextBoss[5]) do kill(npc) end
        assert(guide:Done(nextBoss) and not guide:CanReset(), nextBoss[1])
        if guide:Entrance() then
            assert(AzerothRouteDungeonRuns.IsCreditBoss(id, nextBoss), nextBoss[1])
        end
    end
    local exitFloor = ({[36]=2, [429]=2, [532]=3, [554]=2, [585]=2})[id] or 1
    assert(guide:Entrance() and guide.targetFloor == exitFloor and guide:ExitFloor() == 1, map.name)
    guide:Location(saved, nil)
end
assert(maps == 50 and floors == 113 and encounters == 364, 'incomplete catalog')

-- A fresh raid starts with Moroes. Attumen is still selectable, including
-- after a reload, and Midnight alone cannot finish the encounter.
enter('Karazhan', 1, nil, 'raid')
target(15687)
guide:Target(1, 1)
target(16152)
assert(guide.boss.optional and guide.targetFloor == 1)
kill(16151)
target(16152)
assert(guide:CanReset() and not next(saved.instanceRun.kills))
reload()
target(16152)
assert(not guide:Done(atlas[532].floors[1].bosses[1]))
guide:Reset()
target(15687)
kill(16152)
target(15687)
assert(not guide:CanReset())
kill(15687)
target(18168)
guide:Location(saved, nil)

-- Skipping Attumen leaves his skull selectable. The guide never sends
-- a group that has killed Moroes back downstairs automatically.
enter('Karazhan')
guide:Target(2, 1)
reload()
target(15687)
kill(15687)
reload()
target(18168)
guide:Target(1, 1)
target(16152)
kill(15690)
assert(guide:Entrance() and not guide:Done(atlas[532].floors[1].bosses[1]))
guide:Location(saved, nil)
enter('Karazhan')
kill(15687)
target(18168)
guide:Location(saved, nil)

-- The cellar has three possible locations for one encounter. A different
-- confirmed winner cancels a stale selection without awarding extra kills.
for winner = 2, 4 do
    enter('Karazhan', 1, nil, 'raid')
    local beasts = guide.map.floors[1].bosses
    local other = winner == 2 and 3 or 2
    guide:Target(1, other)
    target(beasts[other][5][1])
    if winner == 3 then guide:ImportDefeats({beasts[winner][1]})
    else kill(beasts[winner][5][1]) end
    target(15687)
    assert(not saved.instanceRun.selected)
    reload()
    for i = 2, 4 do
        assert(guide:Done(beasts[i]) == (i == winner))
        assert(guide:Available(beasts[i]) == (i == winner))
    end
    guide:Target(1, other)
    target(15687)
    kill(beasts[other][5][1])
    assert(not guide:Done(beasts[other]) and not guide:Done(beasts[1]))
    guide:Location(saved, nil)
end
for _, case in ipairs({
    {'Blackrock Depths', 'Ok\'thor the Breaker', 9027},
    {"Zul'Gurub", "Hazza'rah", 15082},
    {'Karazhan', 'The Big Bad Wolf', 18168},
}) do
    enter(case[1])
    guide:ImportDefeats({case[2]})
    assert(saved.instanceRun.done[case[3]], case[2])
    guide:Location(saved, nil)
end

-- The service door and a late arrival upstairs also start with Moroes.
function GetSubZoneText() return 'The Broken Stair' end
enter('Karazhan')
target(15687)
GetSubZoneText = nil
guide:Location(saved, nil)
do
    local map = atlas[532]
    local f, b = map.floors[2], map.bounds[0]
    local boss = f.bosses[1]
    mapFile, level = map.file, 0
    px, py = (b[1]-f.west+boss[3]*f.size)/b[3], (b[2]-f.north+boss[4]*f.size)/b[4]
    enter('Karazhan')
    target(15687)
    mapFile, level, px, py = '', 0, 0, 0
    guide:Location(saved, nil)
end

-- Ragefire Chasm grants dungeon credit for Taragaman, but the indoor map
-- counts each distinct boss. A solo kill and its duplicate death event must
-- advance the count once, even if we skip the first boss and reload.
enter('Ragefire Chasm')
target(11520)
guide:Target(1, 1)
target(11517)
local ragefire = guide.map.floors[1]
local function expectedYards(f, x, y, boss)
    return math.floor(math.sqrt((x-boss[3])^2 + (y-boss[4])^2) * f.size + .5)
end
local function detail() return select(2, guide:Direction()) end
local firstYards = expectedYards(ragefire, ragefire.entry[1], ragefire.entry[2], guide.boss)
assert(guide:FloorLabel(1) == 'Main Floor' and not guide:FloorLabel(2))
assert(detail() == 'Main Floor    '..firstYards..'yd', 'distance from the portal')
assert(guide:Distance(1, 1) == firstYards and guide:Distance(1, 0) == 0)
assert(not guide:Distance(1, 9) and not guide:Distance(2, 0))
assert(not guide:Entrance() and guide:ExitFloor() == 1)
guide:Target(1, 2)
local secondYards = expectedYards(ragefire, ragefire.entry[1], ragefire.entry[2], guide.boss)
assert(detail() == 'Main Floor    '..secondYards..'yd' and firstYards ~= secondYards, 'retargeted')
assert(guide:Distance(1, 1) == firstYards and guide:Distance(1, 0) == 0)
target(11520)
guide:Target(1, 1)
for count, guid in ipairs({'0xF130002D0000BE42', '0xF130002CFF00BE6E',
                          '0xF130002CFD00BE04', '0xF130002CFE00BE64'}) do
    guide:CombatLog(12345, 'SWING_DAMAGE', '0x0000000000123456', 'Player', 0x511, guid)
    guide:CombatLog(12345, 'UNIT_DIED', '0x0000000000000000', nil, 0x80000000, guid)
    guide:CombatLog(12345, 'PARTY_KILL', '0x0000000000123456', 'Player', 0x511, guid)
    reload()
    local done = 0
    for _, boss in ipairs(ragefire.bosses) do
        if guide:Done(boss) then done = done + 1 end
    end
    assert(done == count, 'Ragefire run should retain '..count..' kills')
    assert(guide:Entrance() and not guide:CanReset(), 'return after Taragaman, regardless of kill order')
    guide:Reset()
    assert(guide:Done(ragefire.bosses[2]) and guide:Entrance(), 'a reset cannot erase confirmed defeats')
    if count == 1 then
        guide:Target(1, 4)
        reload()
        target(11519)
    elseif count == 3 then
        -- The final non-quest kill should return us to the entrance
        -- even when tracking the optional quest summon at the time.
        guide:Target(1, 5)
        target(17830)
    end
end
assert(not guide.boss and not guide:Direction(), 'required Ragefire bosses defeated')
assert(not guide:Done(ragefire.bosses[5]) and ragefire.bosses[5].optional)
guide:TargetEntrance(1)
assert(guide:Entrance() and guide.targetIndex == 0 and not guide.boss and detail() == 'Locating your position...')
assert(guide:Locating() and not guide:Distance(1, 0), 'reload must not claim the player is at the portal')
guide:Target(1, 1)
assert(guide:Entrance() and guide:Done(ragefire.bosses[1]), 'returning preserves defeated encounters')
guide:Target(1, 5)
target(17830)
assert(not guide:Entrance())
guide:TargetEntrance()
kill(17830)
reload()
assert(guide:Entrance() and guide:Done(ragefire.bosses[5]), 'return persists across kills and reload')
guide:Location(saved, nil)
assert(not guide:Entrance() and not guide:ExitFloor() and not guide:Distance(1, 0))
enter('Ragefire Chasm')
target(11520)
assert(guide:CanReset())
kill(17830)
assert(not guide:CanReset() and not guide:Entrance(), 'a quest kill locks reset but does not finish a run')
target(11520)

-- Backfill the return destination for a visit saved by an older build.
saved.instanceRun.done[11520] = true
reload()
assert(guide:Entrance() and not guide:CanReset())

-- The final kill can be the first one observed after joining a party.
-- Connected exits compete by walking distance. A separate wing keeps
-- its own portal, and manual return still remembers the entry used.
for _, case in ipairs({
    {'Blackrock Spire', 'Lower Blackrock Spire', 9568, 1},
    {'Blackrock Spire', 'Upper Blackrock Spire', 10363, 1},
    {'Maraudon', 'Maraudon Purple', 12201, 1},
    {'Stratholme', 'Stratholme Service', 10440, 2},
    {'Scarlet Monastery', 'Scarlet Monastery Library', 6487, 2},
    {'Dire Maul', 'Dire Maul West', 11486, 3},
    {'Dire Maul', 'Dire Maul North', 11501, 5},
}) do
    guide:Location(saved, nil)
    enter(case[1], 1, case[2])
    kill(case[3])
    assert(guide:Entrance() and guide.targetFloor == case[4] and not guide:CanReset(), case[2])
end
-- Jandice's basement can look like the upstairs approach on the map.
-- A live target overrides that match only while the range check agrees.
do
    enter('Scholomance')
    guide:Target(1, 3)
    local position, routing = AzerothRouteIndoorPosition, AzerothRouteIndoorRouting
    local get, trail = position.Get, position.Trail
    local f, b = guide.map.floors[1], guide.boss
    local w, n = f.west-b[3]*f.size, f.north-b[4]*f.size
    position.Get = function() return w, n-7, 1 end
    position.Trail = function() return {floor=1, {w-27,n-5}, {w-17,n-6}, {w-9,n-7}} end
    routing.Clear()
    local function upstairs()
        assert(detail():find('Boss below') and guide:Distance(1,3) > 300)
    end
    upstairs()
    local npc, dead, range = 10503, nil, 1
    function UnitGUID(unit)
        assert(unit == 'target')
        return npc and ('0xF130%06XABCDEF'):format(npc)
    end
    function UnitIsDead(unit) assert(unit == 'target'); return dead end
    upstairs() -- no interaction API
    function CheckInteractDistance(unit, index)
        assert(unit == 'target' and index == 4)
        return range
    end
    assert(guide:Direction() == 0 and detail() == 'The Reliquary    7yd' and guide:Distance(1,3) == 7)
    range = nil
    upstairs()
    range, dead = true, 1
    upstairs()
    dead, npc = false, 11439 -- illusion
    upstairs()
    npc = nil
    upstairs()
    npc = 10503
    assert(guide:Distance(1,3) == 7 and guide:CanReset())
    target(10503)
    UnitGUID, UnitIsDead, CheckInteractDistance = nil, nil, nil
    position.Get, position.Trail = get, trail
    routing.Clear()
    guide:Location(saved, nil)
end
-- Snapshot.24 showed "The Reliquary    1yd" from the hatchling room above
-- Rattlegore. Follow range alone still reaches across both levels.
do
    enter('Scholomance')
    guide:Target(1, 4)
    local position, routing = AzerothRouteIndoorPosition, AzerothRouteIndoorRouting
    local get, trail = position.Get, position.Trail
    local f, b = guide.map.floors[1], guide.boss
    local w, n = f.west-b[3]*f.size, f.north-b[4]*f.size
    position.Get = function() return w-1, n, 1 end
    position.Trail = function() return {floor=1} end
    local close
    function UnitGUID(unit) assert(unit == 'target'); return ('0xF130%06XABCDEF'):format(11622) end
    function UnitIsDead() return nil end
    function CheckInteractDistance(unit, index)
        assert(unit == 'target')
        return index == 4 or (index == 3 and close)
    end
    routing.Clear()
    assert(detail() == 'Check level. Walkways overlap here.' and not guide:Distance(1,4))
    position.Trail = function() return {floor=1, {w-17,n+30}, {w-17,n+19}, {w-11,n+12}, {w-6,n+6}} end
    routing.Clear()
    local arrow, text = guide:Direction()
    assert(arrow and text:match('^Boss below    %d+yd$') and guide:Distance(1,4) > 150)
    close = true
    assert(not guide:Direction() and detail() == 'The Reliquary    1yd')
    assert(guide:CanReset())
    target(11622)
    UnitGUID, UnitIsDead, CheckInteractDistance = nil, nil, nil
    position.Get, position.Trail = get, trail
    routing.Clear()
    guide:Location(saved, nil)
end
-- The Reliquary contains two independent optional encounters. Walking
-- over the basement, killing an illusion or seeing the same death twice
-- must never add a second X. Also replay a room clear before Jandice.
for _, clearedLibrary in ipairs({false, true}) do
    enter('Scholomance')
    local bosses = guide.map.floors[1].bosses
    local function marks(steward, jandice)
        assert(guide:Done(bosses[1]) == steward and guide:Done(bosses[3]) == jandice)
        assert(not guide:Done(bosses[2]) and not guide:Done(bosses[4]))
    end
    guide:Target(1, 3)
    target(10503)
    guide:Checkpoint(bosses[3][3], bosses[3][4])
    kill(11439) -- Illusion of Jandice Barov
    combat('UNIT_DIED', 14861, 0)
    marks(false, false)
    if clearedLibrary then kill(14861) end
    marks(clearedLibrary, false)
    target(10503)
    combat('SPELL_DAMAGE', 10503, 0x511)
    combat('UNIT_DIED', 10503, 0)
    kill(10503)
    guide:ImportDefeats({'Jandice Barov'})
    reload()
    marks(clearedLibrary, true)
    target(11622)
    guide:Location(saved, nil)
end
enter('Scholomance')
kill(10508)
assert(not guide:Entrance(), 'Ras is required for credit but does not end this route')
kill(1853)
assert(guide:Entrance())
enter('Dire Maul', 1, 'Dire Maul West')
kill(11496)
assert(not guide:Entrance(), 'the prince follows Immol\'thar in the west wing')
kill(11486)
assert(guide:Entrance() and guide.targetFloor == 3)

-- An ordinary floor preview leaves navigation alone. Switching wings changes
-- the route, and even optional encounters can be selected explicitly.
enter('The Stockades')
assert(guide.map == atlas[34])
enter('Shadowfang Keep')
guide:TargetEntrance(2)
assert(not guide:Entrance() and not guide:Distance(2, 0), 'no portal on floor two')
guide:Browse(2)
assert(guide.floor == 2 and guide.targetFloor == 1)
assert(guide:FloorLabel(2) == 'Ramparts' and guide:FloorLabel(1) == 'Prison and courtyard')
assert(detail():match('^Prison and courtyard    %d+yd$'), 'tracker uses the full floor name')
guide:Open()
assert(view.open and guide.floor == 1)
kill(3914)
target(4274)
guide:Target(1, 3)
target(3886)
guide:Target(1, 2)
target(36296)
guide:Browse(2)
local springvale = atlas[33].floors[2].bosses[1]
guide:Checkpoint(springvale[3], springvale[4])
guide:TargetEntrance()
local back = guide:Distance(guide:ExitFloor(), 0)
assert(guide:Entrance() and guide:PlayerPosition() == 2 and guide.targetFloor == 1)
assert(back == 536 and detail() == 'Prison and courtyard    '..back..'yd', 'return distance uses measured landings')
enter('Stratholme')
local fi, x, y = guide:PlayerPosition()
guide:TargetEntrance(2)
assert(guide:Entrance() and guide:ExitFloor() == 2)
guide:Browse(2)
guide:Target(2, 1)
local nextFi, nextX, nextY = guide:PlayerPosition()
assert(guide.targetFloor == 2 and guide:ExitFloor() == 1 and fi == nextFi and x == nextX and y == nextY,
    'the service entrance shares an interior with the main gate')
enter('Scarlet Monastery', 1, 'Scarlet Monastery Library')
target(6487)
guide:Target(2, 1)
target(3974)
guide:TargetEntrance(3)
assert(not guide:Entrance() and guide:ExitFloor() == 2 and not guide:Distance(3, 0))
guide:TargetEntrance()
guide:Browse(3)
assert(guide:Entrance() and guide.targetFloor == 2 and guide:Origin().floor == 2,
    'a floor preview cannot change the return portal')
guide:Target(2, 1)
assert(not guide:Entrance())
guide:Browse(3)
target(3975)
assert(guide:Origin().floor == 3)
guide:Browse(4)
target(3976)
kill(3977)
target(3976)
reload()
target(3976)
kill(3976)
assert(guide:Done(atlas[189].floors[4].bosses[2]) and guide:Entrance(), 'both kills across reload')
kill(3976)
assert(guide:Done(atlas[189].floors[4].bosses[2]) and not guide.boss, 'duplicate kill keeps the encounter closed')
guide:Reset()
assert(guide.targetFloor == 4 and saved.instanceRun.kills[3976] and not guide:CanReset())
guide:Browse(2)
assert(guide:Entrance() and guide.targetFloor == 4)
guide:Target(2, 1)
target(3974)
assert(guide:Locating(), 'selecting another wing cannot locate a player after a reload')

-- Group-tagged damage followed by death advances a boss once. An unrelated
-- death, outsider damage, or a tag from before Reset cannot advance it.
enter('Hellfire Ramparts', 2)
target(17306)
local updates = view.updates
combat('SPELL_DAMAGE', 18436, 0x548)
combat('UNIT_DIED', 18436)
combat('PARTY_KILL', 18436, 0x548)
kill(11520)
assert(view.updates == updates)
combat('SPELL_DAMAGE', 18436, 0x514)
guide:Reset()
combat('UNIT_DIED', 18436)
target(17306)
combat('SWING_DAMAGE', 18436, 0x512)
combat('UNIT_DIED', 18436)
target(17308)
assert(guide.floor == 2 and guide:Origin().floor == 1)
assert(guide:FloorLabel(2) == 'Upper ramparts', '14-character name fits the dropdown')
assert(detail() == 'Upper ramparts    '..guide:Distance(2, 1)..'yd', 'mapped ascent between floors')
local crossing = detail()
guide:Browse(1)
assert(detail()==crossing, 'browsing does not change the tracked yardage')
updates = view.updates
kill(18436)
assert(view.updates == updates)
kill(18433)
target(17537)
kill(18434)
target(17537)
kill(18432)
assert(guide:Entrance() and guide.targetFloor == 1 and not guide.boss)

enter('Sethekk Halls')
local anzu = guide.map.floors[2].bosses[1]
assert(not guide:Available(anzu))
guide:Target(2, 1)
kill(23035)
assert(not guide:Done(anzu))
kill(18472)
target(18473)
enter('Sethekk Halls', 2)
target(18472)
assert(guide:Available(anzu))
guide:Target(2, 1)
reload()
target(23035)
saved.internalMaps = false
guide:Location(saved, kind)
assert(not guide:Active() and not pointer.enabled and saved.instanceRun)
saved.internalMaps = true
enter('Sethekk Halls', 2)
target(23035)

-- A lift has no measurable walking distance, even when the map on
-- another floor appears to overlap your current position.
enter('The Mechanar')
guide:Target(2, 1)
assert(guide.targetFloor == 2 and detail() == 'Upper level' and not guide:Distance(2, 1), 'lift has no reliable yardage')

-- Entrance, checkpoint and native positions all use the same concise label.
enter('The Stockade')
guide:Target(1, 1)
local floor, boss = guide.map.floors[1], guide.boss
local arrow, label = guide:Direction()
assert(arrow and label:match('^Main Floor    %d+yd$'))
guide:Checkpoint(boss[3] - 0.1, boss[4])
guide:Checkpoint(-1, 0.5)
arrow, label = guide:Direction()
assert(arrow == 4 and label == 'Main Floor    '..math.floor(floor.size*.1+.5)..'yd')
local checkpoint = guide:Origin()
local distanceBack = guide:Distance(1, 0)
assert(distanceBack > 0 and not guide:Entrance())
guide:TargetEntrance(1)
arrow, label = guide:Direction()
assert(arrow and label == 'Main Floor    '..distanceBack..'yd' and guide:Origin() == checkpoint)
guide:Target(1, 1)
mapFile, level = guide.map.file, 1
local sampler = handlers.MINIMAP_PING
sampler:OnUpdate(.1)
assert(guide:Direction() == 4, 'unavailable (0,0) must fall back')
local bounds = guide.map.bounds[level]
px = (bounds[1] - floor.west + floor.size * boss[3]) / bounds[3]
py = (bounds[2] - floor.north + floor.size * boss[4] + 30) / bounds[4]
inside(px, py)
sampler:OnUpdate(.1)
arrow, label = guide:Direction()
assert(arrow == 0 and label == 'Main Floor    30yd' and guide:Distance(1, 1) == 30)
function UnitIsDeadOrGhost(unit) assert(unit=='player'); return true end
assert(not guide:Direction() and detail() == 'Main Floor' and not guide:Distance(1, 0), 'no direction or distance while dead')
UnitIsDeadOrGhost=nil
facing = math.pi / 2
assert(guide:Direction() == 4)
facing = 0
py = py - 30 / bounds[4]
sampler:OnUpdate(.1)
assert(not guide:Direction(), 'stop steering at the target')
mapFile = 'Durotar'
sampler:OnUpdate(.1)
assert(not guide:Direction() and guide:Distance(1, 1) == 0, 'browsing outdoors must not restore an old checkpoint')

-- Reject invalid or unprojectable samples, then resume automatically
-- from the first valid native reading after a summon.
guide:Location(saved, nil)
guide:Location(saved, kind, nil, 'summon')
assert(guide:Locating() and not guide:Distance(1,1))
mapFile = guide.map.file
local good = px
for _, sample in ipairs({{0, 0, 1}, {0/0, py, 1}, {'0.5', py, 1}, {1.1, py, 1},
                         {good, py, 99}, {good, py, 'bad floor'}}) do
    px, py, level = unpack(sample)
    sampler:OnUpdate(.1)
    assert(guide:Locating() and not guide:Distance(1,1), 'invalid sample restored a marker')
end
px, level = good, 1
sampler:OnUpdate(.1)
assert(not guide:Locating() and guide:Distance(1,1) == 0)
mapFile = 'Durotar'

-- A cold start inside the raid has no known entrance, even with a
-- selected boss. Only a living, nearby fixed spawn can bound the search.
do
    name, kind, difficulty = 'Black Temple', 'raid', 1
    guide:Location(saved, kind, nil, 'unknown')
    guide:Target(8, 1)
    assert(guide:Locating() and not guide:Distance(8, 1))
    local npc, near, moving, combat, dead, hints = 22917, false, 0, false, false, 0
    function UnitGUID() return ('0xF130%06XABCDEF'):format(npc) end
    function UnitIsDead() return dead end
    function GetUnitSpeed() return moving end
    function UnitAffectingCombat() return combat end
    function CheckInteractDistance(_, index) assert(index == 3); return near end
    local position = AzerothRouteIndoorPosition
    local landmark = position.Landmark
    function position.Landmark(fi, w, n, radius)
        local f, boss = guide.map.floors[8], guide.boss
        assert(fi == 8 and w == f.west-boss[3]*f.size and n == f.north-boss[4]*f.size and radius == 25)
        hints = hints + 1
        landmark(fi, w, n, radius)
    end
    fire('PLAYER_TARGET_CHANGED') -- selected at range
    near, moving = true, 7
    fire('PLAYER_FOCUS_CHANGED')
    moving, combat = 0, true
    fire('UPDATE_MOUSEOVER_UNIT')
    combat, npc = false, 22898 -- Supremus can roam
    fire('PLAYER_TARGET_CHANGED')
    assert(hints == 0 and guide:Locating())
    npc = 22917
    fire('PLAYER_TARGET_CHANGED')
    assert(hints == 1 and guide:Locating() and not guide:Distance(8, 1), 'proximity cannot pinpoint the player')
    dead = true
    fire('UNIT_HEALTH', 'target')
    assert(hints == 1 and guide:Locating() and saved.instanceRun.done[npc])
    position.Landmark = landmark
    UnitGUID, UnitIsDead, GetUnitSpeed, UnitAffectingCombat, CheckInteractDistance = nil, nil, nil, nil, nil
    guide:Location(saved, nil)
end

-- Alternate names and backported numeric IDs. Never take over a Wrath map.
enter('Tempest Keep', 1, nil, 'raid')
assert(guide.map == atlas[550])
mapID = 409
enter('Localized raid', 1, nil, 'raid')
assert(guide.map == atlas[409])
guide:Open()
guide:Location(saved, nil)
assert(not guide:Active() and not saved.instanceRun and not view.open and not pointer.guide)
mapID, zone = nil, 'The Deadmines'
enter('Unknown')
assert(guide.map == atlas[36])
local entries = view.entries
guide:Location(saved, kind)
assert(view.entries == entries)
name, zone, mapID = 'Halls of Stone', 'Halls of Stone', 599
guide:Location(saved, kind)
assert(not guide:Active() and not saved.instanceRun and not pointer.enabled)
kill(644)
assert(not guide:Origin() and not guide:Direction())

-- An active lock warning can arrive before or after we enter. Counts,
-- textures, expired offers and bosses from another map aren't kill evidence.
name, zone, mapID = nil, nil, nil
local seconds, previous, rows, requests = 0, false, {}, 0
function RequestRaidInfo() requests = requests + 1 end
function GetInstanceLockTimeRemaining() return seconds, previous, #rows, 3 end
function GetInstanceLockTimeRemainingEncounter(i) return unpack(rows[i]) end
enter('Karazhan', 1, nil, 'raid')
guide:Target(1, 1)
target(16152)
local origin, updates = guide:Origin(), view.updates
rows = {{'Moroes', 1, false}, {'Midnight', 1, true}, {'Attumen the Huntsman', 1, 0},
        {'The Curator', 1, false}, {'Oggleflint', 1, true}}
seconds = 60
fire('INSTANCE_LOCK_START')
assert(view.updates == updates and guide:CanReset() and requests == 1)
rows[3][3], previous = 1, true
fire('INSTANCE_LOCK_START')
target(16152)
previous = false
fire('INSTANCE_LOCK_START')
target(15687)
assert(not guide:CanReset() and guide:Origin() == origin and view.updates == updates+1)
fire('INSTANCE_LOCK_START')
kill(16152)
assert(view.updates == updates+1 and requests == 1, 'duplicates leave progress alone')
guide:Location(saved, nil)
assert(not handlers.INSTANCE_LOCK_START and not handlers.PLAYER_TARGET_CHANGED and not handlers.UPDATE_INSTANCE_INFO)
rows = {{'Opera Event', 2, true}, {'Moroes', 1, 1}, {'Maiden of the Virtue', 4, true}}
enter('Karazhan', 1, nil, 'raid')
target(15691)
assert(saved.instanceRun.done[16457] and not saved.instanceRun.done[16152])
seconds = 0
guide:Location(saved, nil)

-- Simulate a saved-instance list with optional named-encounter support.
-- The lockout ID isn't the map ID. Read only a unique, active matching save.
local saves, queried = {}, {}
function GetNumSavedInstances() return #saves end
function GetSavedInstanceInfo(i) return unpack(saves[i]) end
function GetSavedInstanceEncounterInfo(i, j)
    queried[i] = true
    return unpack(rows[j])
end
enter('Karazhan', 1, nil, 'raid')
guide:Target(1, 1)
target(16152)
rows = {{'Attumen the Huntsman', 82, true}, {'Moroes', 1, false}}
saves = {
    {'Karazhan', 11, 10, 2, true, false, 0, true, 10, '', 2, 1},
    {'Karazhan', 12, 10, 1, true, false, 0, false, 10, '', 2, 1},
    {'Karazhan', 13, 10, 1, true, false, 0, true, 25, '', 2, 1},
    {'Karazhan', 14, 0, 1, true, false, 0, true, 10, '', 2, 1},
    {'Karazhan', 15, 10, 1, false, false, 0, true, 10, '', 2, 1},
    {'Black Temple', 532, 10, 1, true, false, 0, true, 10, '', 2, 1},
    {'Karazhan', 16, 10, 1, true, false, 0, true, 10, ''},
}
fire('UPDATE_INSTANCE_INFO')
assert(not next(queried) and guide:CanReset())
saves[7][11] = 2
saves[8] = {'Karazhan', 17, 10, 1, 1, false, 0, 1, 10, '', 2, 1}
fire('UPDATE_INSTANCE_INFO')
assert(not next(queried) and guide:CanReset())
saves[8] = nil
fire('UPDATE_INSTANCE_INFO')
assert(next(queried) == 7 and not next(queried, 7))
target(15687)
guide:Target(3, 1)
rows[1][3] = false
fire('UPDATE_INSTANCE_INFO')
assert(saved.instanceRun.done[16152], 'an incomplete update cannot undo a defeat')
target(16457)
rows = {{'Prince Malchezaar', 0, true}, {'Moroes', 0, true}}
fire('UPDATE_INSTANCE_INFO')
assert(guide:Entrance() and saved.instanceRun.done[15687])
guide:Target(3, 1)
fire('UPDATE_INSTANCE_INFO')
target(16457)

rows = {{'Watchkeeper Gargolmar', 1, true}, {'Vazruden the Herald', 1, true}}
saves = {{'Hellfire Ramparts', 8, 5000, 2, true, false, 0, false, 5, '', 2, 2}}
enter('Hellfire Ramparts', 1)
fire('UPDATE_INSTANCE_INFO')
target(17306)
enter('Hellfire Ramparts', 2)
assert(guide:CanReset(), 'wait for the server before trusting cached kills')
fire('UPDATE_INSTANCE_INFO')
target(17308)
assert(saved.instanceRun.kills[17537] and not saved.instanceRun.done[17537])
kill(18432)
assert(saved.instanceRun.done[17537] and guide:Entrance(), 'server and combat evidence can finish a pair')

-- Stock 3.3.5a supplies ten save fields, without any boss API. Start
-- unbound. The first kill creates the ID, sometimes after a delay.
do
    guide:Location(saved, nil)
    GetSavedInstanceEncounterInfo = nil
    local now = 100000
    function time() return now end
    local raid = {'Karazhan', 472, 3600, 1, true, false, 3000000000, true, 10, '10 Player'}
    local heroic = {'Hellfire Ramparts', 472, 1800, 2, true, false, 0, false, 5, 'Heroic'}
    saves = {}
    enter('Karazhan', 1, nil, 'raid')
    fire('UPDATE_INSTANCE_INFO')
    local before = requests
    kill(16152)
    assert(requests == before + 1 and not next(saved.instanceLockouts))
    fire('UPDATE_INSTANCE_INFO')
    INSTANCE_SAVED = 'You are now saved to this instance.'
    fire('CHAT_MSG_SYSTEM', '1/4 bosses defeated')
    assert(requests == before + 1)
    fire('CHAT_MSG_SYSTEM', INSTANCE_SAVED)
    assert(requests == before + 2)
    fire('RAID_INSTANCE_WELCOME', 'Black Temple')
    assert(requests == before + 2)
    fire('RAID_INSTANCE_WELCOME', 'Karazhan')
    assert(requests == before + 3)
    saves = {raid}
    fire('UPDATE_INSTANCE_INFO')
    kill(16181)
    -- A snapshot.20 save may also contain a pending route to Hyakiss.
    saved.instanceLockouts[saved.instanceRun.lockID].selected = 16179
    guide:Location(saved, nil)
    assert(not saved.instanceRun and next(saved.instanceLockouts))

    -- Re-enter after another visit and a relog, with no corpse, lock
    -- warning or detailed server list. Keep the two activities separate.
    saves = {heroic, raid}
    enter('Hellfire Ramparts', 2)
    fire('UPDATE_INSTANCE_INFO')
    kill(18436)
    guide:Location(saved, nil)
    kind = nil
    reload()
    enter('Karazhan', 1, nil, 'raid')
    target(15687)
    assert(guide:CanReset())
    local start = guide:Origin()
    fire('UPDATE_INSTANCE_INFO')
    target(15687)
    assert(guide:Origin() == start and saved.instanceRun.done[16152] and not guide:CanReset())
    assert(saved.instanceRun.done[16181] and not guide:Available(guide.map.floors[1].bosses[2]))
    assert(not saved.instanceRun.selected and not saved.instanceLockouts[saved.instanceRun.lockID].selected)
    assert(not next(saved.instanceRun.kills), 'no partial fight or checkpoint imported')
    enter('Hellfire Ramparts', 1)
    fire('UPDATE_INSTANCE_INFO')
    target(17306)
    enter('Hellfire Ramparts', 2)
    fire('UPDATE_INSTANCE_INFO')
    target(17308)
    assert(not saved.instanceRun.done[16152])
    kill(18433)
    guide:Location(saved, nil)
    enter('Hellfire Ramparts', 2)
    fire('UPDATE_INSTANCE_INFO')
    target(17537)

    -- A change in either GUID half must start clean, even on a reload.
    enter('Karazhan', 1, nil, 'raid')
    raid[7] = raid[7] + 1
    fire('UPDATE_INSTANCE_INFO')
    target(15687)
    for i = 2, 4 do assert(guide:Available(guide.map.floors[1].bosses[i])) end
    assert(guide:CanReset())
    guide:Target(1, 1)
    guide:Location(saved, nil)
    enter('Karazhan', 1, nil, 'raid')
    fire('UPDATE_INSTANCE_INFO')
    target(16152)
    assert(guide:CanReset() and not next(saved.instanceRun.done), 'a remembered choice is not a kill')
    guide:Target(2, 1)
    kill(15687)
    target(18168)
    raid[2] = raid[2] + 1
    reload()
    fire('UPDATE_INSTANCE_INFO')
    target(15687)
    assert(guide:CanReset())
    kill(16152)
    guide:Location(saved, nil)
    now = now + 3601
    enter('Karazhan', 1, nil, 'raid')
    assert(not next(saved.instanceLockouts), 'expired saves should be pruned')
    fire('UPDATE_INSTANCE_INFO')
    target(15687)
    assert(guide:CanReset())
    guide:Location(saved, nil)

    -- A pending invitation is not a bound save. It can supply names
    -- for the visit. Persist them only after the server confirms the ID.
    rows, seconds = {{'Attumen the Huntsman', 0, true}}, 60
    enter('Karazhan', 1, nil, 'raid')
    fire('UPDATE_INSTANCE_INFO')
    target(15687)
    assert(saved.instanceRun.done[16152])
    local savedBefore = requests
    seconds = 0
    fire('INSTANCE_LOCK_STOP')
    assert(requests == savedBefore + 1)
    raid[2] = raid[2] + 1
    fire('UPDATE_INSTANCE_INFO')
    guide:Location(saved, nil)
    enter('Karazhan', 1, nil, 'raid')
    fire('UPDATE_INSTANCE_INFO')
    target(15687)
    assert(saved.instanceRun.done[16152])
    -- A transient empty response keeps this visit intact. After the
    -- actual reset even an open map should return to the fresh route.
    saves = {}
    fire('UPDATE_INSTANCE_INFO')
    assert(saved.instanceRun.done[16152])
    now = now + 3601
    fire('UPDATE_INSTANCE_INFO')
    target(15687)
    assert(guide:CanReset() and not saved.instanceRun.lockID and not next(saved.instanceRun.done))
    guide:Location(saved, nil)
    enter('Karazhan', 1, nil, 'raid')
    fire('UPDATE_INSTANCE_INFO')
    target(15687)
    assert(guide:CanReset())
    guide:Location(saved, nil)
end

-- Late join or missed combat log. A dead creature GUID has to match the
-- active encounter. A living unit, player, horse or stale focus cannot count.
RequestRaidInfo = nil
function GetSavedInstanceInfo() error('unsupported') end
local corpse, dead
function UnitIsDead(unit) return unit == 'target' and dead end
function UnitGUID() return type(corpse) == 'number' and ('0xF130%06XABCDEF'):format(corpse) or corpse end
enter('Scholomance')
corpse, dead = 11439, true
fire('PLAYER_TARGET_CHANGED')
assert(guide:CanReset(), 'a Jandice illusion cannot count as a boss')
corpse = 10503
fire('PLAYER_TARGET_CHANGED')
assert(saved.instanceRun.done[10503] and not saved.instanceRun.done[14861])
guide:Location(saved, nil)
corpse, dead = 16152, false
enter('Karazhan', 1, nil, 'raid')
guide:Target(1, 1)
fire('PLAYER_TARGET_CHANGED')
dead = true
for _, id in ipairs({'0x0000000000123456', 16151, 11520}) do
    corpse = id
    fire('PLAYER_TARGET_CHANGED')
end
target(16152)
corpse = 16152
fire('UNIT_HEALTH', 'raid1')
target(16152)
fire('UNIT_HEALTH', 'target')
target(15687)
assert(not guide:CanReset() and saved.instanceRun.done[16152])
guide:Location(saved, nil)
corpse = 15550
enter('Karazhan', 1, nil, 'raid')
target(15687)
saved.internalMaps = false
guide:Location(saved, kind)
assert(not handlers.UPDATE_INSTANCE_INFO and not handlers.UNIT_HEALTH and not handlers.UPDATE_MOUSEOVER_UNIT)
print(('Instance guide passed for %d instances, %d floors and %d encounters.'):format(maps, floors, encounters))
