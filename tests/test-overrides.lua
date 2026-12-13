-- From the repository root: lua5.1 tests/test-overrides.lua
-- Only the Wrath character APIs are mocked. The rule tables and tracker are real.
local addon = 'AzerothRoutes/'
dofile(addon .. 'Data.lua')
dofile(addon .. 'CreditData.lua')
local kal, east = 'Kalimdor', 'Azeroth'
local characterA, characterB = {}, {}
local record = {}
local criteria = {}
local session

-- In these tests this veteran character has earned every achievement except
-- the specific rows each scenario changes. Set an achievement to 'missing'
-- to simulate an incomplete reply from a private server.
function GetAchievementInfo(id)
    if record[id] == 'missing' then return nil end
    return id, 'Localized achievement', 10, record[id] ~= 'open'
end

for _, rules in pairs(AzerothRouteCredit) do
    for _, rule in pairs(rules) do
        if rule[2] then
            local rows = criteria[rule[1]] or {}
            criteria[rule[1]] = rows
            rows[#rows+1] = rule[2]
        end
    end
end

function GetAchievementNumCriteria(id)
    return #(criteria[id] or {})
end

local unearned = {}
function GetAchievementCriteriaInfo(achievement, index)
    local id = criteria[achievement][index]
    return 'Localized subzone', 43, not unearned[id], 0, 1, nil, nil, 0, nil, id
end

local function check(actual, expected, label)
    if actual ~= expected then
        error(('%s: expected %s, got %s'):format(label, tostring(expected), tostring(actual)), 2)
    end
end

local function relog(character)
    dofile(addon .. 'Progress.lua')
    session = AzerothRouteProgress
    session.BindOverrides(character)
    session.Refresh()
end

local function set(key, n, mode)
    check(session.SetOverride(key, n, mode), true, 'change eligible stop')
    session.Refresh()
    local expected = mode
    if mode == 'auto' then expected = nil end
    check(session.Override(key, n), expected, 'saved override')
end

local function totals(key, expectedDone, expectedTotal, expectedUnknown)
    local done, total, unknown = session.Counts(key)
    check(done, expectedDone, 'done on ' .. key)
    check(total, expectedTotal, 'eligible on ' .. key)
    check(unknown, expectedUnknown, 'unknown on ' .. key)
end

local function savedCopy(value)
    if type(value) ~= 'table' then return value end
    local copy = {}
    for k, v in pairs(value) do copy[k] = savedCopy(v) end
    return copy
end

relog(characterA)
totals(kal, 285, 285, 0)
totals(east, 359, 359, 0)
check(session.Next(kal), nil, 'automatic complete')

-- A dungeon and a region can be queued together. Order comes from the route.
set(kal, 3, 'redo')
set(kal, 2, 'redo')
set(east, 63, 'redo')
totals(kal, 283, 285, 0)
totals(east, 358, 359, 0)
check(session.Next(kal), 2, 'earliest repeat')
check(session.Next(east), 63, 'other continent repeat')
session.Refresh()
check(session.Status(kal, 2), 'open', 'an achievement refresh preserves redo')
set(kal, 2, 'done')
check(session.Next(kal), 3, 'next after confirming the dungeon')
set(kal, 3, 'auto')
check(session.Status(kal, 3), 'done', 'exploration credit restored')
check(session.Next(kal), nil, 'route complete again')

-- Repeating one entrance also works when the game uses one clear for both.
set(kal, 178, 'redo')
check(session.Status(kal, 180), 'done', 'second Maraudon entrance keeps its credit')

-- Simulate saving and loading a new Lua state, then a different character.
characterA = savedCopy(characterA)
relog(characterA)
check(session.Next(kal), 178, 'repeat restored after reload')
check(session.Override(kal, 2), 'done', 'manual done persists after reload')
check(session.Next(east), 63, 'other continent persists after reload')
relog(characterB)
check(session.Override(kal, 178), nil, 'no other character override')
check(session.Next(kal), nil, 'no other character repeat')
check(session.Next(east), nil, 'no other character Eastern Kingdoms repeat')
set(kal, 180, 'redo')
relog(characterA)
check(session.Override(kal, 180), nil, 'second character changes stay independent')
set(kal, 178, 'auto')
set(kal, 2, 'auto')
set(east, 63, 'auto')

-- Clearing a manual completion restores the live exploration criterion.
local region = AzerothRouteCredit[kal][3]
record[region[1]] = 'open'
unearned[region[2]] = true
session.Refresh()
check(session.Status(kal, 3), 'open', 'one incomplete exploration criterion')
set(kal, 3, 'done')
totals(kal, 285, 285, 0)
set(kal, 3, 'auto')
check(session.Status(kal, 3), 'open', 'automatic mode restores incomplete region')
totals(kal, 284, 285, 0)
record[region[1]] = nil
unearned[region[2]] = nil

-- Genuine cached credit survives a missing response while redo is active.
session.Refresh()
set(kal, 2, 'redo')
record[629] = 'missing'
session.Refresh()
check(session.Status(kal, 2), 'open', 'redo survives missing API data')
set(kal, 2, 'auto')
check(session.Status(kal, 2), 'done', 'confirmed server clear survived redo')

-- A manual completion must never become evidence of a server-side clear.
record[629] = 'open'
session.Refresh()
set(kal, 2, 'done')
record[629] = 'missing'
session.Refresh()
set(kal, 2, 'auto')
check(session.Status(kal, 2), 'unknown', 'manual clear does not manufacture achievement history')
totals(kal, 284, 285, 1)
check(session.Next(kal), 2, 'unverified stop goes back into the route')

local invalid = {
    {east, 3, 'redo'}, {kal, 269, 'done'}, {kal, 270, 'redo'},
    {kal, 0, 'redo'}, {kal, 1, 'done'}, {kal, 3.5, 'redo'}, {kal, -1, 'auto'},
    {kal, AzerothRouteData[kal].numbered + 1, 'redo'}, {'BadContinent', 2, 'redo'},
    {kal, 2, 'invalid'}, {kal, '2', 'redo'}, {east, 1, 'redo'},
}
for _, args in ipairs(invalid) do
    check(session.SetOverride(unpack(args)), false, 'reject ineligible target or mode')
end
session.Refresh()
check(session.Override(kal, 2), nil, 'rejected command preserves settings')
check(session.Next(kal), 2, 'rejected command preserves target')
-- Historical clears use the finishing encounter's own achievement, with
-- either raid size or the old level-60 clear qualifying for Onyxia.
relog({overrides = {["Azeroth|Sunwell|portal|Magisters’ Terrace"] = 'redo'}})
check(session.HasInstanceRepeats(), false, 'deferred instance in older save cannot arm the listener')
for _, pair in ipairs({{kal,269},{kal,270},{east,3}}) do
    check(session.Status(pair[1], pair[2]), 'deferred', 'inactive expansion slot')
end
for _, entry in ipairs({{kal,287,689}, {kal,288,687}, {east,359,686}, {east,360,685}, {east,361,688}}) do
    local key, n, achievement = unpack(entry)
    record[achievement] = 'open'
    session.Refresh()
    check(session.Status(key, n), 'open', 'unfinished raid achievement '..achievement)
    record[achievement] = nil
    session.Refresh()
    check(session.Status(key, n), 'done', 'earned raid achievement '..achievement)
end
for _, id in ipairs({4396,4397,684}) do
    record[4396], record[4397], record[684] = 'open', 'open', 'open'
    session.Refresh()
    check(session.Status(kal, 286), 'open', 'no Onyxia clear')
    record[id] = nil
    session.Refresh()
    check(session.Status(kal, 286), 'done', 'Onyxia clear '..id)
end
print('Passed manual repeats, saved overrides, individual raid and wing credit, and inactive expansion slots.')
