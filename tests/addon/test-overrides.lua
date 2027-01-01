-- From the repository root: lua5.1 tests/addon/test-overrides.lua
-- Only the Wrath character APIs are mocked. The rule tables and tracker are real.
local addon = 'AzerothRoutes/'
dofile(addon .. 'Data.lua')
dofile(addon .. 'CreditData.lua')
local kal, east, outland = 'Kalimdor', 'Azeroth', 'Expansion01'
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
totals(kal, 288, 288, 0)
totals(east, 363, 363, 0)
check(session.Next(kal), nil, 'automatic complete')

-- A dungeon and a region can be queued together. Order comes from the route.
set(kal, 3, 'redo')
check(session.HasEarnedCredit(kal, 3), true, 'exploration redo retains historical credit')
set(kal, 2, 'redo')
set(east, 63, 'redo')
totals(kal, 286, 288, 0)
totals(east, 362, 363, 0)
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
check(session.HasEarnedCredit(kal, 3), false, 'marking an unearned discovery done grants no character credit')
totals(kal, 288, 288, 0)
set(kal, 3, 'auto')
check(session.Status(kal, 3), 'open', 'automatic mode restores incomplete region')
totals(kal, 287, 288, 0)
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
check(session.HasEarnedCredit(kal, 2), nil, 'missing achievement data leaves character credit unknown')
totals(kal, 287, 288, 1)
check(session.Next(kal), 2, 'unverified stop goes back into the route')

local invalid = {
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
-- Historical clears use the finishing encounter's own achievement.
relog({overrides = {["Azeroth|Sunwell|portal|Magisters’ Terrace"] = 'redo'}})
check(session.HasInstanceRepeats('party'), true, 'restored Magisters’ Terrace repeat from older save')
check(session.Override(east,3), 'redo', 'stable restored entrance key')
set(east, 3, 'auto')
local outlandTotal = AzerothRouteData[outland].numbered
totals(outland, outlandTotal, outlandTotal, 0)
for _, entry in ipairs({{kal,287,689}, {kal,288,687}, {east,359,686}, {east,360,685}, {east,361,688}}) do
    local key, n, achievement = unpack(entry)
    record[achievement] = 'open'
    session.Refresh()
    check(session.Status(key, n), 'open', 'unfinished raid achievement '..achievement)
    record[achievement] = nil
    session.Refresh()
    check(session.Status(key, n), 'done', 'earned raid achievement '..achievement)
end
for _, id in ipairs({4396,4397}) do
    record[4396], record[4397], record[684] = 'open', 'open', nil
    session.Refresh()
    check(session.Status(kal, 286), 'open', 'level 60 alone does not complete the active Onyxia encounter')
    record[id] = nil
    session.Refresh()
    check(session.Status(kal, 286), 'done', 'Onyxia clear '..id)
end
-- One entrance tracks the two character achievements independently.
for _, rule in ipairs({
    {outland,1,647,667}, {outland,2,648,668}, {outland,3,657,678},
    {outland,5,649,669}, {outland,6,650,670}, {outland,7,656,677},
    {outland,9,651,671}, {outland,10,666,672}, {outland,11,653,674},
    {outland,12,654,675}, {outland,14,658,679}, {outland,15,659,680},
    {outland,16,660,681}, {kal,269,652,673}, {kal,270,655,676}, {east,3,661,682}, {kal,271,479,500},
    {'Northrend',137,485,496}, -- Halls of Stone
}) do
    local key, n, normal, heroic = unpack(rule)
    record[normal], record[heroic] = 'open', 'open'
    session.Refresh()
    check(session.Status(key,n), 'open', 'unearned Normal and Heroic achievements '..normal)
    record[heroic] = nil
    session.Refresh()
    check(session.Status(key,n), 'partial', 'Heroic clear with Normal pending '..heroic)
    check(session.HasEarnedCredit(key,n), false, 'Heroic alone leaves a pending objective')
    record[normal], record[heroic] = nil, 'open'
    session.Refresh()
    check(session.Status(key,n), 'partial', 'Normal clear with Heroic pending '..normal)
    check(session.HasEarnedCredit(key,n), false, 'paired objective requires Heroic')
    check(session.CanMakeCurrent(key,n), true, 'can target an unfinished Heroic')
    record[heroic] = nil
    session.Refresh()
    check(session.Status(key,n), 'done', 'both achievements earned '..normal)
end

-- Temporary missing replies must preserve previously confirmed credit by difficulty.
record[485], record[496] = 'open', nil
relog({})
record[496] = 'missing'
session.Refresh()
check(session.Status('Northrend', 137), 'partial', 'remember confirmed Heroic with Normal outstanding')
record[485], record[496] = 'missing', nil
session.Refresh()
check(session.Status('Northrend', 137), 'unknown', 'Heroic alone cannot establish the missing Normal status')
record[485] = nil
session.Refresh()
check(session.Status('Northrend', 137), 'done', 'live Normal and Heroic confirm Halls of Stone')

-- A 3.12 Ramparts repeat may already contain kills or a baseline from a Normal run.
-- The queue survives the upgrade, and only new Heroic evidence can finish it.
record[647], record[667] = nil, 'open'
local ramparts = session.ObjectiveKey(outland, 1)
relog({overrides = {[ramparts] = 'redo'}, dungeonRepeats = {[ramparts] = {[17308] = true, startedOpen = false}}})
local attempt = session.DungeonAttempt(outland, 1)
check(attempt[17308], nil, 'discard a pre-upgrade Normal boss kill')
check(attempt.startedOpen, true, 'rebuild the Heroic baseline after upgrade')
check(session.Override(outland, 1), 'redo', 'keep the queued repeat')
set(outland, 1, 'auto')
check(session.Status(outland, 1), 'partial', 'Hellfire Ramparts screenshot')
check(session.Next(outland), 1, 'a Normal-only dungeon is the next pending stop')
totals(outland, outlandTotal - 1, outlandTotal, 0)
record[647] = 'missing'
session.Refresh()
check(session.Status(outland, 1), 'partial', 'keep verified Normal credit during a missing Normal response')
record[647], record[667] = nil, 'missing'
session.Refresh()
check(session.Status(outland, 1), 'unknown', 'unavailable Heroic data does not prove a Normal-only clear')
record[667] = 'open'
session.Refresh()
set(outland, 1, 'done')
check(session.CanMakeCurrent(outland, 1), true, 'can farm a manually completed dungeon')
set(outland, 1, 'auto')
check(session.Status(outland, 1), 'partial', 'restore the character’s Normal-only status')
set(outland, 1, 'redo')
record[667] = nil
session.Refresh()
check(session.Override(outland, 1), nil, 'new Heroic credit completes a repeat from Partial')
check(session.Status(outland, 1), 'done', 'Heroic completes the dungeon')
check(session.CanMakeCurrent(outland, 1), true, 'can farm a Heroic-complete dungeon')
check(session.CanMakeCurrent(east, 359), true, 'can farm a completed raid')
check(session.CanMakeCurrent(kal, 3), false, 'completed exploration still needs an explicit redo')
set(kal, 3, 'redo')
check(session.CanMakeCurrent(kal, 3), true, 'reopened exploration can be current')
set(kal, 3, 'auto')
for _, args in ipairs({{kal, 1}, {kal, 0}, {outland, -2}, {'BadContinent', 1}}) do
    check(session.CanMakeCurrent(unpack(args)), false, 'cannot target an ineligible stop')
end

-- Trial of the Champion has separate achievement IDs for Horde and Alliance.
-- Some cores expose only the achievements available to the logged-in faction.
for _, fixture in ipairs({{'Horde',3778,4297,4296,4298}, {'Alliance',4296,4298,3778,4297}}) do
    local faction, normal, heroic, otherNormal, otherHeroic = unpack(fixture)
    UnitFactionGroup = function() return faction end
    record[normal], record[heroic], record[otherNormal], record[otherHeroic] = nil, 'open', 'missing', 'missing'
    relog({})
    check(session.Status('Northrend', 140), 'partial', faction..' Normal Trial of the Champion')
    record[heroic] = nil
    session.Refresh()
    check(session.Status('Northrend', 140), 'done', faction..' Heroic Trial of the Champion')
end
UnitFactionGroup = nil
-- Each raid supports either raid size at the selected difficulty.
for _, rule in ipairs({
    {141,3917,3916,3918,3812}, {145,4532,4608,4636,4637}, {151,4817,4815,4818,4816},
}) do
    local number, n10, n25, h10, h25 = unpack(rule)
    record[n10], record[n25], record[h10], record[h25] = 'open', nil, 'open', 'open'
    session.Refresh()
    check(session.Status('Northrend', number), 'partial', 'only 25-player Normal cleared')
    record[h10] = nil
    session.Refresh()
    check(session.Status('Northrend', number), 'done', '10-player Heroic completes the shared raid entry')
    record[n10], record[n25], record[h10], record[h25] = 'open', 'open', 'open', nil
    session.Refresh()
    check(session.Status('Northrend', number), 'done', '25-player Heroic also completes the shared raid entry')
end
for _, rule in ipairs({
    {outland,4,693}, {outland,8,694}, {outland,13,697}, {outland,17,696}, {outland,18,692},
    {kal,289,695}, {east,362,690}, {east,363,691}, {east,364,698},
}) do
    local key, n, id = unpack(rule)
    record[id] = 'open'
    session.Refresh()
    check(session.Status(key,n), 'open', 'unearned TBC raid '..id)
    record[id] = nil
    session.Refresh()
    check(session.Status(key,n), 'done', 'TBC raid clear '..id)
end
relog(characterA)
set(kal, 2, 'redo')
session.ClearOverrides()
relog(savedCopy(characterA))
check(session.Override(kal, 2), nil, 'reset persists through reload')
relog(savedCopy(characterB))
check(session.Override(kal, 180), 'redo', 'reset affects only the bound character')
print('Passed manual repeats, saved overrides, per-character reset and instance achievements.')
