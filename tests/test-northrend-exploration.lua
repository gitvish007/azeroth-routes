-- Explore Northrend (45) in client build 12340. Keep this catalog independent of route order.
local criteria = {
    [1263] = {4136,4137,4138,4139,4140,4141,4142,4143,4144,4146,4147,4148,4149,4150,4151,4152,4153,4154,4155,4157,4158},
    [1264] = {4122,4123,4124,4125,4126,4127,4128,4129,4130,4131,4132,4134,4135},
    [1265] = {4159,4160,4161,4162,4163,4164,4165,4166,4167,4168,4170,4171,4172,4173,4174,4175,4176,4177},
    [1266] = {4178,4179,4180,4181,4182,4183,4184,4185,4186,4187,4188,4189,4190,4191},
    [1267] = {4192,4193,4194,4195,4196,4197,4198,4199,4200,4201,4202,4203,4204,4205},
    [1268] = {4206,4207,4208,4209,4210,4211,4212,4213,4214,4215,4217,4218},
    [1269] = {5843,5844,5845,5846,5847,5848,5849,5850,5851,5852,5853,5854,5855,5856,5857,5858},
    [1270] = {5859,5860,5861,5862,5863,5864,5865,5866,5867,5868,5869,5871,5872,5873,5874},
    [1457] = {5290,5291,5292,5293,5294,5295,5296,5297},
}
local zoneAchievements = {
    HowlingFjord = 1263, BoreanTundra = 1264, Dragonblight = 1265, GrizzlyHills = 1266,
    ZulDrak = 1267, SholazarBasin = 1268, TheStormPeaks = 1269, IcecrownGlacier = 1270, CrystalsongForest = 1457,
}
for _, file in ipairs({'Data', 'CreditData', 'Progress', 'PointerData', 'Pointer'}) do
    dofile('AzerothRoutes/'..file..'.lua')
end
local key = 'Northrend'
local pointer, progress = AzerothRoutePointer, AzerothRouteProgress
local route, rules, map = AzerothRouteData[key], AzerothRouteCredit[key], AzerothRoutePointerMaps[key]
local byCriterion = {}
assert(#route.stops == 131 and route.numbered == 131)
for n, stop in ipairs(route.stops) do
    local rule = rules[n]
    assert(stop[1] == n and stop[4] == 'explore' and rule[1] == zoneAchievements[stop[2]], stop[3])
    assert(rule[2] and not byCriterion[rule[2]], 'duplicate or missing criterion at '..stop[3])
    byCriterion[rule[2]] = n
    for axis = 0, 1 do
        local bounds = map.zones[stop[2]]
        local percent = stop[5+axis]
        assert(percent > 0 and percent < 100, stop[3])
        local projected = bounds[1+axis] + percent/100 * bounds[3+axis]
        assert(math.abs(projected - stop[7+axis]) < .002, 'coordinate transform at '..stop[3])
    end
end
for achievement, ids in pairs(criteria) do
    for _, id in ipairs(ids) do assert(rules[byCriterion[id]][1] == achievement, id) end
end

local earned, zoneComplete, unavailable = {}, {}, {}
function GetAchievementInfo(id)
    if criteria[id] and not unavailable[id] then return id, '', 0, zoneComplete[id] end
end
function GetAchievementNumCriteria(id) return #criteria[id] end
function GetAchievementCriteriaInfo(id, index)
    local criterion = criteria[id][index]
    return 'Localized', 43, earned[criterion], nil,nil,nil,nil,nil,nil, criterion
end
local file, x, y, floor, inInstance, samples
function GetRealZoneText() return route.zones[file][1] end
function GetMapInfo() return file end
function GetCurrentMapDungeonLevel() return floor end
function GetPlayerMapPosition()
    samples = samples + 1
    return x, y
end
function IsInInstance() return inInstance end
local continents = pointer:NormalizeContinents('northrend')
local expansions = pointer:NormalizeExpansions('none')
local function nearest()
    return pointer:Nearest(key, 'exploration', expansions, continents)
end
progress.BindOverrides({})
progress.Refresh()
samples = 0
for id, n in pairs(byCriterion) do
    local stop = route.stops[n]
    file, x, y = stop[2], stop[5]/100, stop[6]/100
    pointer:SamplePosition(key, false)
    local target, source = nearest()
    assert(source == 'live' and target == n, 'nearest at '..stop[3])
    assert(progress.Status(key,n) == 'open', id)
end
assert(not pointer:Nearest(key, 'exploration', expansions, pointer:NormalizeContinents('outland')))
assert(not pointer:Nearest(key, {dungeons = true, raids = true}, pointer:NormalizeExpansions('all'), continents))

-- Compare the character's position on each Dalaran floor to independent DungeonMap.dbc
-- world coordinates. The city and sewers have different dimensions and origins.
local floors = {
    {1052.510010, 222.494995, 6066.669922, 5513.330078},
    {915.869995, 352.645996, 5975.339844, 5599.850098},
}
local function nearestWorld(eastWest, northSouth)
    local closest, minDistance
    for n, stop in ipairs(route.stops) do
        local dx = 9217.152344 - stop[7] * 17751.398438 / 100 - eastWest
        local dy = 10593.375 - stop[8] * 11834.265015 / 100 - northSouth
        local distance = dx*dx + dy*dy
        if not closest or distance < minDistance then closest, minDistance = n, distance end
    end
    return closest
end
file = 'Dalaran'
for level, bounds in ipairs(floors) do
    floor = level
    for xi = 1, 9 do
        for yi = 1, 9 do
            x, y = xi/10, yi/10
            pointer:SamplePosition(key, false)
            local expected = nearestWorld(bounds[1] + x*(bounds[2]-bounds[1]), bounds[3] + y*(bounds[4]-bounds[3]))
            local target, source = nearest()
            assert(source == 'live' and target == expected, 'Dalaran floor '..level)
        end
    end
end
floor = 0
pointer:SamplePosition(key, false)
assert(select(2, nearest()) ~= 'live', 'unknown city floor cannot supply live coordinates')

-- A full zone hides every one of its stops. Leave just one discovery at each end of
-- the continent, then credit the closer one using the numeric criterion returned by WoW.
for achievement in pairs(criteria) do zoneComplete[achievement] = true end
zoneComplete[1263], zoneComplete[1270] = false, false
for _, id in ipairs(criteria[1263]) do earned[id] = id ~= 4136 end -- Kamagua
for _, id in ipairs(criteria[1270]) do earned[id] = id ~= 5874 end -- The Shadow Vault
progress.Refresh()
local stop = route.stops[byCriterion[4136]]
file, x, y = stop[2], stop[5]/100, stop[6]/100
pointer:SamplePosition(key, false)
assert(nearest() == byCriterion[4136])
earned[4136] = true
progress.Refresh()
assert(nearest() == byCriterion[5874] and progress.Status(key,byCriterion[4136]) == 'done')
unavailable[1270] = true
progress.Refresh()
assert(progress.Status(key,byCriterion[5874]) == 'unknown')
assert(progress.Status(key,byCriterion[5859]) == 'done', 'previously earned credit survives a missing response')

inInstance = true
local before = samples
pointer:SamplePosition(key, true)
assert(samples == before and select(2, nearest()) == 'order', 'no player-position sampling in instances')
inInstance = false
pointer:SamplePosition(key, false)
assert(select(2, nearest()) == 'live')
unavailable[1270], zoneComplete[1270] = false, true
progress.Refresh()
assert(not nearest())
print('Passed 131 Northrend criteria, outdoor and Dalaran floor navigation, instance standby, partial credit and cross-zone retargeting.')
