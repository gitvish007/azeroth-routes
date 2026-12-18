-- Lua 5.1 test for repeat dungeon credit using 3.3.5a combat log arguments.
local folder = 'AzerothRoutes/'
dofile(folder..'Data.lua')
dofile(folder..'CreditData.lua')
local earned, kind, difficulty = true, 'party', 1
local playerDifficulty, isDynamic
local statistics, missing = {}, {}
function GetStatistic(id) return statistics[id] end
function GetInstanceInfo() return 'Instance', kind, difficulty, '', nil, playerDifficulty, isDynamic end
function GetAchievementInfo(id) return id, 'Dungeon', 10, earned and not missing[id] end
function IsInInstance() return kind ~= 'none', kind end
local character = {}
local function login()
    dofile(folder..'Progress.lua')
    dofile(folder..'DungeonRuns.lua')
    AzerothRouteProgress.BindOverrides(character)
    AzerothRouteProgress.Refresh()
end
local kal, ek = 'Kalimdor', 'Azeroth'
local function mode(key, n, value)
    assert(AzerothRouteProgress.SetOverride(key, n, value))
    AzerothRouteProgress.Refresh()
end
local function guid(id) return ('0xF130%06XABCDEF'):format(id) end
local function combat(event, target, sourceFlags, source, spell)
    return AzerothRouteDungeonRuns.CombatLog(12345, event, source or '0x0000000000123456',
        'party member', sourceFlags, guid(target), 'localized boss', 0x10a48, spell)
end
local function kill(id) return combat('PARTY_KILL', id, 0x514) end
local function active(key, n) return AzerothRouteProgress.Override(key, n) == 'redo' end
login()
mode(kal, 2, 'redo')
assert(active(kal, 2), 'an earned achievement alone must not complete a repeat')
assert(not combat('UNIT_DIED', 11520, nil), 'unattributed death without a group tag')
kind = 'none'
assert(not kill(11520), 'not inside a dungeon')
kind = 'pvp'
assert(not kill(11520), 'not a dungeon encounter')
kind = 'party'
assert(not combat('PARTY_KILL', 11520, 0x548), 'outsider kill')
assert(not kill(11519), 'different NPC')
combat('SPELL_DAMAGE', 11520, 0x512)
AzerothRouteDungeonRuns.ZoneChanged()
assert(not combat('UNIT_DIED', 11520), 'stale group damage after instance change')
combat('SWING_DAMAGE', 11520, 0x511)
assert(combat('UNIT_DIED', 11520), 'player or party damage followed by boss death')
assert(not kill(11520), 'duplicate event')
AzerothRouteProgress.Refresh()
assert(AzerothRouteProgress.Status(kal, 2) == 'done')
assert(not AzerothRouteProgress.Next(kal), 'no completed repeat remains in navigation')

mode(ek, 92, 'redo'); mode(ek, 93, 'redo')
assert(not kill(3977)); assert(active(ek, 92) and active(ek, 93))
login()
assert(kill(3976), 'both Cathedral bosses, persists across reload')
assert(active(ek, 92) and not active(ek, 93), 'wing isolation')
assert(kill(3975))
mode(ek, 75, 'redo')
assert(not kill(10508))
mode(ek, 75, 'redo')
assert(not kill(1853), 'new reset discarded previous run evidence')
assert(kill(10508))
mode(ek, 245, 'redo'); assert(not kill(9568))
AzerothRouteDungeonRuns.ZoneChanged()
assert(kill(10363), 'the shared Spire stop requires both wings')
mode(kal, 178, 'redo'); mode(kal, 180, 'redo'); assert(kill(12201))
assert(not active(kal, 178) and not active(kal, 180), 'one kill through a shared entrance')

mode(kal, 271, 'redo')
assert(not kill(26529), 'normal Culling cannot advance a heroic repeat')
difficulty = 2
for _, boss in ipairs({26529, 26530, 26532}) do assert(not kill(boss)) end
assert(not kill(26533), "Mal'Ganis escapes")
assert(not combat('SPELL_CAST_SUCCESS', 26533, 0, guid(26533), 58630), 'unengaged cast')
combat('SPELL_DAMAGE', 26533, 0x512)
assert(not combat('SPELL_CAST_SUCCESS', 26533, 0, guid(26533), 52720), 'unrelated cast')
assert(combat('SPELL_CAST_SUCCESS', 26533, 0, guid(26533), 58630), 'personal group encounter credit')

earned = false
AzerothRouteProgress.Refresh()
mode(kal, 2, 'redo')
earned = true
AzerothRouteProgress.Refresh()
assert(not active(kal, 2) and AzerothRouteProgress.Status(kal, 2) == 'done', 'new achievement finishes armed dungeon')
mode(kal, 2, 'redo'); login()
assert(active(kal, 2), 'already completed achievement stays open across reload')
mode(kal, 2, 'auto')
assert(not AzerothRouteProgress.HasInstanceRepeats(), 'no repeat listener needed')
for _, stop in ipairs({{ek,359,11502}, {ek,360,11583}, {ek,361,14834},
                       {kal,286,10184}, {kal,286,36538}, {kal,287,15339}, {kal,288,15727}}) do
    local key, n, npc = unpack(stop)
    mode(key, n, 'redo')
    assert(AzerothRouteProgress.HasInstanceRepeats('raid') and not AzerothRouteProgress.HasInstanceRepeats('party'))
    kind = 'party'
    assert(not kill(npc), 'raid boss requires a raid instance')
    kind = 'raid'
    assert(not combat('UNIT_DIED', npc), 'another group has no credit')
    assert(kill(npc), 'group raid kill completes '..npc)
    assert(not AzerothRouteProgress.HasInstanceRepeats('raid'))
    assert(not kill(npc), 'duplicate raid clear')
end
mode(kal, 2, 'redo')
assert(not AzerothRouteProgress.HasInstanceRepeats('raid'))
assert(AzerothRouteProgress.HasInstanceRepeats('party'))
assert(not kill(11520), 'dungeon requires a party instance even when a redo exists')
-- An override set in standby must capture the state at selection time.
earned = false
assert(AzerothRouteProgress.SetOverride(ek, 359, 'redo'))
earned = true
AzerothRouteProgress.Refresh()
assert(AzerothRouteProgress.Override(ek,359) == nil, 'newly earned raid clear recognized at standby exit')
-- Every TBC objective can complete on a fresh group kill. Some raid bosses
-- die at the end of a scripted sequence, after taking player damage.
local outland = 'Expansion01'
for _, entry in ipairs({
    {outland,4,17257}, {outland,8,21212}, {outland,13,22917}, {outland,17,19622},
    {outland,18,19044}, {kal,289,17968}, {ek,362,15690}, {ek,363,23863}, {ek,364,25315},
}) do
    local key, n, boss = unpack(entry)
    mode(key, n, 'redo')
    kind = 'raid'
    combat('SPELL_DAMAGE', boss, 0x512)
    assert(combat('UNIT_DIED', boss), 'group-tagged raid boss death '..boss)
end

kind = 'party'
difficulty = 1
for _, entry in ipairs({
    {outland,2,17377,18607}, {outland,3,16808,20597}, {outland,5,17942,19894},
    {outland,6,17882,20184}, {outland,7,17798,20633}, {outland,9,18344,20266},
    {outland,10,18373,20306}, {outland,11,18473,20706}, {outland,12,18708,20657},
    {outland,14,19220,21537}, {outland,15,17977,21582}, {outland,16,20912,21601},
    {kal,269,18096,20531}, {kal,270,17881,20737}, {ek,3,24664,24857},
}) do
    local key, n, normalBoss, heroicBoss = unpack(entry)
    difficulty = 1
    mode(key, n, 'redo')
    assert(not kill(normalBoss) and active(key, n), 'normal TBC clear cannot complete heroic repeat')
    difficulty = 2
    for _, boss in ipairs({normalBoss, heroicBoss}) do
        mode(key, n, 'redo')
        assert(kill(boss), 'TBC dungeon kill '..boss)
    end
end
mode(outland, 1, 'redo')
difficulty = 1
assert(not kill(17308) and not kill(17537), 'normal Ramparts cannot accumulate heroic evidence')
difficulty = 2
assert(not kill(18433) and active(outland,1), 'heroic Ramparts also needs both final bosses')
assert(not kill(18432) and active(outland,1), 'Vazruden still alive')
assert(kill(18434), 'all heroic Ramparts kill criteria')

local north = 'Northrend'
-- One farm run ends on its final encounter after the full achievement has
-- already been earned. Either eligible raid size has its own counter.
for _, entry in ipairs({
    {132,1377,1390}, {133,1504}, {134,1514}, {135,1508}, {136,1510},
    {137,1511}, {138,1512}, {139,2869,2883}, {140,4027}, {141,4045,4047},
    {142,4716}, {143,4721}, {144,4727}, {145,4686,4688}, {146,1509},
    {147,4657,4658}, {148,1506}, {149,1507}, {150,1392,1393}, {151,4822,4823},
    {152,1505}, {153,1513}, {154,1391,1394},
}) do
    local n = entry[1]
    for index = 2, #entry do
        local id = entry[index]
        statistics[id] = '11'
        mode(north, n, 'redo')
        assert(active(north, n), 'historical kill cannot finish farm run')
        statistics[id] = '12'
        AzerothRouteProgress.Refresh()
        assert(not active(north, n) and AzerothRouteProgress.Status(north, n) == 'done',
            'fresh qualifying statistic '..id..' finishes pin '..n)
    end
end

statistics[4727] = '--'
mode(north, 144, 'redo')
statistics[4727] = '12'
login()
assert(active(north, 144), 'first valid counter after a missing baseline is historical')
statistics[4726] = '99'
statistics[4727] = '0'
AzerothRouteProgress.Refresh()
statistics[4727] = '12'
AzerothRouteProgress.Refresh()
assert(active(north, 144), 'normal escape or a temporary counter drop cannot complete a heroic repeat')
statistics[4727] = '13'
AzerothRouteProgress.Refresh()
assert(not active(north, 144), 'heroic escape after relog completes farm run')

-- Test comma/period-formatted counts without depending on the client locale.
statistics[4727] = '1.234'
function GetAchievementNumCriteria(id) return id == 4727 and 1 or 0 end
local quantity = 1234
function GetAchievementCriteriaInfo() return 'Lich King', 28, false, quantity end
mode(north, 144, 'redo')
statistics[4727] = '1.235'
quantity = 1235
AzerothRouteProgress.Refresh()
assert(not active(north, 144), 'formatted personal encounter statistic uses numeric criteria')

kind = 'party'
for _, escort in ipairs({36955, 37554}) do
    mode(north, 144, 'redo')
    difficulty = 1
    assert(not combat('SPELL_CAST_SUCCESS', escort, 0, guid(escort), 72830))
    difficulty = 2
    assert(not combat('SPELL_CAST_SUCCESS', escort, 0, guid(37225), 72830), 'wrong escort')
    assert(combat('SPELL_CAST_SUCCESS', escort, 0, guid(escort), 72830), 'faction escort signals heroic escape')
end
kind, difficulty = 'raid', 2
mode(north, 151, 'redo')
assert(not kill(39863) and active(north, 151), '25-player normal is not Heroic')
difficulty = 4
assert(kill(39945), '25-player heroic Halion alternate GUID')
isDynamic = true
for _, entry in ipairs({{145, 36597, 1, 3}, {151, 39863, 2, 4}}) do
    local n, boss, normalID, heroicID = unpack(entry)
    mode(north, n, 'redo')
    difficulty, playerDifficulty = heroicID, 0
    assert(not kill(boss) and active(north, n), 'dynamic Normal encounter retains farm target')
    difficulty, playerDifficulty = normalID, 1
    assert(kill(boss), 'dynamic Heroic encounter clears farm target in either raid size')
end
isDynamic, playerDifficulty = nil, nil
kind, difficulty = 'party', 1
mode(north, 146, 'redo')
assert(not kill(31134), 'normal Violet Hold repeat is skipped')
difficulty = 2
assert(kill(31506), 'heroic Cyanigosa alternate GUID')
missing[492] = true
mode(north, 149, 'redo')
assert(not kill(29311), 'first Heroic Old Kingdom clear still requires all bosses')
statistics[1507] = '40'
AzerothRouteProgress.Refresh()
assert(active(north, 149), 'a final-boss statistic alone cannot imply a first full achievement')
missing[492] = false
AzerothRouteProgress.Refresh()
assert(not active(north, 149), 'the native Heroic achievement finishes the first clear')

-- A v3.14 Heroic-only clear counted as a finished dungeon when the farm
-- started. Reload inside before a full progress scan and repeat the last boss.
local halls = AzerothRouteProgress.ObjectiveKey(north, 137)
character.overrides[halls] = 'redo'
character.dungeonRepeats[halls] = {heroic = true, startedOpen = false}
missing[485] = true -- Normal Halls of Stone
dofile(folder..'Progress.lua')
dofile(folder..'DungeonRuns.lua')
AzerothRouteProgress.BindOverrides(character)
kill(27978)
AzerothRouteProgress.Refresh()
assert(not AzerothRouteProgress.HasEarnedCredit(north, 137))
assert(AzerothRouteProgress.Status(north, 137) ~= 'done', 'a Heroic farm cannot cover up a missing Normal')
missing[485] = false
AzerothRouteProgress.Refresh()
assert(AzerothRouteProgress.Status(north, 137) == 'done' and not active(north, 137))
print('Passed Classic, Burning Crusade and Wrath repeats, Heroic gating, fresh farm statistics and scripted encounters.')
