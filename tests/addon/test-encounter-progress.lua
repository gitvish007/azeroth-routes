-- Run actual lockout and combat handlers without a WoW client or a UI.
local root = arg[1] or 'AzerothRoutes/'
for _, file in ipairs({'Data', 'DungeonRuns', 'InteriorData', 'IndoorTerrain', 'IndoorPaths',
                       'FloorArt', 'TransitionData', 'WrathData', 'WrathEvents', 'IndoorFloors', 'IndoorRouting', 'IndoorExits'}) do
    dofile(root..file..'.lua')
end
local handlers, updates, positions = {}, 0, 0
local function noop() end
function CreateFrame()
    return {
        SetScript = function(frame, k, fn) frame[k] = fn end,
        RegisterEvent = function(frame, event) handlers[event] = frame end,
        UnregisterEvent = function(_, event) handlers[event] = nil end,
    }
end
local function fire(event, ...)
    local frame = assert(handlers[event], event)
    frame:OnEvent(event, ...)
end
local name, kind, mode
function GetInstanceInfo() return name, kind, mode end
function time() return 12345 end
AzerothRouteIndoorPosition = {Start=noop, Stop=noop, Encounter=function() positions = positions + 1 end}
AzerothRoutePointer = {Instance=noop}
AzerothRouteInstanceMap = {Enter=noop, Close=noop, Refresh=function() updates = updates + 1 end}
AzerothRouteDungeonRuns.CombatLog = function() error('visit progress cannot generate repeat credit') end
local saved = {internalMaps=true}
local guide
local function loadGuide()
    dofile(root..'Instances.lua')
    dofile(root..'IndoorLockouts.lua')
    guide = AzerothRouteInstances
end
loadGuide()
local raids = {}
for _, route in pairs(AzerothRouteData) do
    for _, stop in ipairs(route.stops) do
        if stop[4] == 'raid' then raids[assert(guide:AtlasFor(stop[3]))] = true end
    end
end
local function visit(id, difficulty)
    guide:Location(saved)
    name = AzerothRouteInteriors[id].name
    kind, mode = raids[id] and 'raid' or 'party', difficulty or 2
    guide:Location(saved, kind)
    assert(guide.id == id and guide:CanReset(), name)
    return saved.instanceRun
end
local function guid(id) return ('0xF130%06X000001'):format(id) end
local function kill(id)
    guide:CombatLog(1, 'PARTY_KILL', 'player', 'player', 1, guid(id), 'Boss', 0)
end
local function target(key)
    assert(guide.boss and guide.boss[5][1] == key, 'expected '..key..' in '..name)
end
local function exact(done, ...)
    local wanted = {}
    for _, key in ipairs({...}) do
        assert(done[key], 'missing '..key..' in '..name)
        wanted[key] = true
    end
    for key in pairs(done) do assert(wanted[key], 'unexpected '..key..' in '..name) end
end

-- Either signal alone must work, and repeating them cannot move the player
-- or advance a second time. Never count random roster deaths across pulls.
local yell, tirion, speech = 'CHAT_MSG_MONSTER_YELL', 'Highlord Tirion Fordring', 'A shallow and tragic victory...'
local run = visit(649, 1)
guide:Target(1, 4)
assert(guide:CanReset(), 'choosing a later boss does not establish prerequisites')
guide:Reset()
kill(34780)
target(34781)
guide:CombatLog(1, 'SPELL_CAST_START', guid(34996), tirion, 0, nil, nil, 0, 68184)
kill(34458)
fire(yell, speech, 'Barrett Ramsey')
fire(yell, 'A different speech', tirion)
exact(run.done, 34797, 34780)
local before, moves = updates, positions
fire(yell, speech, tirion)
target(34497)
fire(yell, speech, tirion)
guide:CombatLog(1, 'SPELL_CAST_SUCCESS', guid(34996), tirion, 0, nil, nil, 0, 68184)
assert(updates == before + 1 and positions == moves)
exact(run.done, 34797, 34780, 34781)

-- No spell, announcement or named progression report. Exercise the base
-- and alternate creature entries in all four raid modes.
for difficulty = 1, 4 do
    run = visit(649, difficulty)
    guide:ImportDefeats({'Northrend Beasts', 'Lord Jaraxxus'})
    guide:Target(1, 3)
    local light = ({34497,35350,35351,35352})[difficulty]
    local dark = ({34496,35347,35348,35349})[difficulty]
    kill(light)
    kill(light)
    target(34781)
    exact(run.done, 34797, 34780)
    before, moves = updates, positions
    kill(dark)
    kill(dark)
    assert(updates == before + 1 and positions == moves + 1 and not run.selected)
    exact(run.done, 34797, 34780, 34781, 34497)
    exact(run.kills, 34497, 34496)
    target(34564)
end

-- Reload a pre-fix visit, then restore an old lockout containing just the
-- Twins. The very first refresh should repair the stale selected target.
run.done[34781], run.selected = nil, 34781
loadGuide()
guide:Location(saved, kind)
target(34564)
assert(run.done[34781] and not run.selected)
run = visit(649)
saved.instanceLockouts.old = {done={[34497]=true}, selected=34781, expires=time()+3600}
guide:BindLockout('old', 3600)
target(34564)
exact(saved.instanceLockouts.old.done, 34797, 34780, 34781, 34497)
assert(not next(run.kills) and not saved.instanceLockouts.old.selected)
guide:BindLockout('fresh', 3600)
target(34797)
assert(guide:CanReset())
guide:ImportDefeats({'Fjola Lightbane'})
assert(guide:CanReset())
guide:ImportDefeats({'Eydis Darkbane'})
target(34564)
run = visit(649)
guide:BindLockout('icy', 3600)
guide:TargetEntrance()
assert(not guide.exit and guide.targetFloor == 1)
kill(34564)
exact(run.done, 34797, 34780, 34781, 34497, 34564)
assert(guide:Entrance() and guide.exit.name == 'Portal to Dalaran' and guide.targetFloor == 2)
run.entrance = 1 -- a visit saved by the previous automatic return
loadGuide()
guide:Location(saved, kind)
assert(guide.targetFloor == 2 and guide.exit and not run.entrance)
guide:BindLockout('another', 3600)
assert(not guide.exit and guide:CanReset())
guide:BindLockout('icy', 3600)
assert(guide.targetFloor == 2 and guide.exit.name == 'Portal to Dalaran')

-- The two Trials share a map file. The dungeon's random challenger, the
-- Servants' Quarters and independent wings must stay unresolved.
run = visit(650)
assert(not handlers[yell] and not guide.exit)
kill(35451)
exact(run.done, 35451, 34705)
run = visit(532)
kill(15690)
exact(run.done, 15690, 22520)
run = visit(289)
kill(10503)
exact(run.done, 10503)
run = visit(631)
kill(37813)
exact(run.done, 36612, 36855, 37215, 37813)
kill(36678)
exact(run.done, 36612, 36855, 37215, 37813, 36626, 36627, 36678)
run = visit(599)
kill(27978)
exact(run.done, 27978, 28234)

-- Replay each named encounter in isolation. Expected counts include the
-- reported fight itself and all mandatory predecessors. Every other report
-- must leave exactly one mark, regardless of the route's order.
local counts = {
    [4275]=3, [3927]=2, [3654]=5, [5710]=7, [9019]=2, [1853]=7, [10440]=5, [10439]=4,
    [11502]=9, [12018]=8, [11583]=5, [14020]=4, [11983]=4, [12017]=3, [13020]=2,
    [15727]=3, [15275]=2, [15690]=2, [15691]=3, [18168]=2,
    [17968]=5, [17842]=4, [17888]=3, [17808]=2, [17377]=3, [17380]=2, [17798]=3,
    [20912]=3, [19220]=3, [18708]=3, [18732]=2, [22917]=8, [22949]=7, [22947]=6,
    [22841]=3, [22871]=3, [22948]=3, [23420]=3, [22898]=2, [19044]=2, [23863]=6,
    [24239]=5, [25315]=2, [25165]=3, [25038]=2, [24664]=4, [24560]=3, [24744]=2,
    [15990]=12, [15989]=11, [15952]=3, [15953]=2, [16011]=3, [15936]=2, [30549]=2,
    [15928]=2, [15931]=2, [26861]=2, [26723]=4, [27656]=4, [27655]=3, [27447]=2,
    [26533]=4, [26532]=3, [26530]=2, [27978]=2, [28923]=3, [28546]=2, [33288]=6,
    [33271]=5, [29306]=4, [36597]=13, [36678]=7, [37955]=6, [36853]=7, [36789]=6,
    [36626]=5, [36627]=5, [37970]=5, [37126]=5, [37813]=4, [37215]=3, [36855]=2,
    [34564]=5, [34497]=4, [34781]=3, [34780]=2, [35119]=2, [34928]=2, [35451]=2,
    [36658]=3, [36954]=3, [38113]=2, [39863]=4, [39746]=3,
}
local maps, encounters, gates, proofs = 0, 0, 0, 0
for id, map in pairs(AzerothRouteInteriors) do
    local gated, byKey = false, {}
    for _, floor in ipairs(map.floors) do
        for _, boss in ipairs(floor.bosses) do byKey[boss[5][1]] = boss end
    end
    for key, boss in pairs(byKey) do
        run = visit(id)
        guide:ImportDefeats({boss[1]})
        local total = 0
        for done in pairs(run.done) do
            local b = assert(byKey[done], map.name)
            if done ~= key then
                assert(not b.optional and not b.alternatives and not b.questOnly, b[1])
                gated = true
            end
            total = total + 1
        end
        assert(run.done[key] and total == (counts[key] or 1), map.name..' '..boss[1]..' '..total)
        if counts[key] then counts[key], proofs = nil, proofs + 1 end
        encounters = encounters + 1
    end
    maps = maps + 1
    if gated then gates = gates + 1 end
end
assert(not next(counts) and maps == 74 and encounters == 489 and gates == 36 and proofs == 95)
print(('Checked %d encounter reports in %d instances, including %d gated victories across %d instances.'):format(
    encounters, maps, proofs, gates))
