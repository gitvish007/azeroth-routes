-- Child achievements of Outland Explorer (44), and their EXPLORE_AREA criterion IDs
-- in the 3.3.5a client. These IDs are independent of route order and client language.
local criteria = {
    [862] = {1606,1607,1608,1609,1626,1627,1628,1629,1630,1631,1632,1633,1634,1635,1636,1638,1639,1641},
    [863] = {1610,1611,1612,1613,1647,1648,1649,1650,1651,1652,1653,1654,1655,1656,1657,1658,1659,1667},
    [864] = {1614,1615,1616,1617,1668,1669,1670,1671,1672,1673,1674,1675,1679},
    [865] = {1618,1619,1620,1621,1688,1689,1690,1691,1692,1693,1694,1695,1696,1697,1698,1699,1700,1701,1702,1703,1704,1705,1706,1707,1708,2238},
    [866] = {1622,1623,1624,1625,1713,1714,1715,1716,1717,1718,1719,1720,1721,1722,1723,1724,1725,1726,1727},
    [867] = {1603,1604,1605,1729,1731,1732,1733,1734,1735,1736,1737,1738,1739,1740,1741,1742,1743,1745,1746,1747,4940},
    [843] = {1310,1311,1312,1313,1762,1763,1764,1765,1766,1767,1768,1770,1771,1772,1773,1775,1776,1777,1778,1779,1780,1781},
}
local zones = {
    Hellfire = 862, Zangarmarsh = 863, ShadowmoonValley = 864, BladesEdgeMountains = 865,
    Nagrand = 866, TerokkarForest = 867, Netherstorm = 843,
}
local addon = 'AzerothRoutes/'
for _, file in ipairs({'Data', 'CreditData', 'Progress', 'PointerData', 'ZoneRoute', 'Pointer'}) do dofile(addon..file..'.lua') end
local key = 'Expansion01'
local route, rules = AzerothRouteData[key], AzerothRouteCredit[key]
local pointer, progress = AzerothRoutePointer, AzerothRouteProgress
local bounds = AzerothRoutePointerMaps[key].zones
local pins = {}
for n = 19, route.numbered do
    local stop, rule = route.stops[n], rules[n]
    local id = rule[2]
    assert(stop[1] == n and stop[4] == 'explore' and rule[1] == zones[stop[2]], stop[3])
    assert(id and not pins[id], 'missing or duplicate exploration criterion at '..stop[3])
    pins[id] = n
    local box = bounds[stop[2]]
    for axis = 0, 1 do
        local percent = stop[5+axis]
        assert(percent > 0 and percent < 100, stop[3])
        local projected = box[1+axis] + percent/100 * box[3+axis]
        assert(math.abs(projected - stop[7+axis]) < .002, 'zone/continent coordinate mismatch for '..stop[3])
    end
end
assert(route.numbered == 155)
for ach, list in pairs(criteria) do
    for _, id in ipairs(list) do assert(pins[id] and rules[pins[id]][1] == ach, 'missing criterion '..id) end
end

local crossedOff, completeZone, unavailableZone = {}, {}, {}
function GetAchievementInfo(id)
    if criteria[id] and not unavailableZone[id] then return id, '', 0, completeZone[id] end
end
function GetAchievementNumCriteria(id) return #criteria[id] end
function GetAchievementCriteriaInfo(id, index)
    local criterion = criteria[id][index]
    return 'Localized name', 43, crossedOff[criterion], nil,nil,nil,nil,nil,nil, criterion
end
local file, x, y
function IsInInstance() return false end
function GetMapInfo() return file end
function GetPlayerMapPosition() return x, y end
function GetRealZoneText() return file and route.zones[file][1] end
local continents = pointer:NormalizeContinents('outland')
local noExpansions = pointer:NormalizeExpansions('none')
local function nearest()
    return pointer:Nearest(key, 'exploration', noExpansions, continents)
end
local function standAt(id)
    local stop = route.stops[pins[id]]
    file, x, y = stop[2], stop[5]/100, stop[6]/100
    pointer:SamplePosition(key, false)
end
progress.BindOverrides({})
progress.Refresh()
-- Every published marker is actually nearest at its own coordinates, including
-- outdoor discoveries sharing a name or location with an instance.
for criterion, n in pairs(pins) do
    standAt(criterion)
    local candidate, source = nearest()
    assert(source == 'live' and candidate == n, 'wrong nearest discovery at '..route.stops[n][3])
end
-- Map coordinates supplied by the separate Shattrath city map still select
-- Shattrath's Terokkar Forest criterion.
local city = route.stops[pins[1733]]
local box = bounds.ShattrathCity
file, x, y = 'ShattrathCity', (city[7]-box[1])/box[3], (city[8]-box[2])/box[4]
pointer:SamplePosition(key, false)
assert(nearest() == pins[1733] and city[3] == 'Shattrath City')
crossedOff[1733] = true
progress.Refresh()
assert(progress.Status(key,pins[1733]) == 'done' and nearest() ~= pins[1733], 'retarget after discovery')

-- Make Area 52 in Netherstorm the sole unfinished stop while the player is in Shattrath.
for ach, list in pairs(criteria) do
    if ach ~= 843 then completeZone[ach] = true
    else for _, id in ipairs(list) do crossedOff[id] = id ~= 1310 end end
end
progress.Refresh()
assert(nearest() == pins[1310], 'cross-zone targeting')
assert(not pointer:Nearest(key, 'exploration', noExpansions, pointer:NormalizeContinents('ek')))
assert(not pointer:Nearest(key, 'dungeons', noExpansions, continents))
unavailableZone[843] = true
progress.Refresh()
assert(progress.Status(key,pins[1310]) == 'unknown' and nearest() == pins[1310])
assert(progress.Status(key,pins[1765]) == 'done', 'preserve previously verified credit')
file, x, y = nil, 0, 0
pointer:SamplePosition(key, false)
local candidate, source = nearest()
assert(candidate == pins[1310] and source == 'order', 'no false live coordinates')
unavailableZone[843], completeZone[843] = false, true
progress.Refresh()
assert(not nearest(), 'no remaining Outland discoveries')
print('Passed 137 Outland discovery criteria, map coordinates, filtered nearest targeting, and partial/complete/unavailable achievement credit.')
