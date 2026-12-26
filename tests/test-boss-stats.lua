local root = arg[1] or 'AzerothRoutes/'
for _, name in ipairs({'InteriorData', 'IndoorTerrain', 'IndoorPaths', 'FloorArt', 'TransitionData',
                       'WrathData', 'BossStats', 'BossInfo'}) do
    dofile(root..name..'.lua')
end
local stats = {}
for block, data in pairs(AzerothRouteBossStats) do
    for id in data:gmatch('@(%d+)|') do
        local npc = tonumber(id)
        assert(math.floor(npc/1000) == block and not stats[npc])
        stats[npc] = assert(AzerothRouteBossInfo.Lookup(npc))
    end
end
assert(not AzerothRouteBossInfo.Lookup(22520) and not AzerothRouteBossInfo.Lookup(999999))
local events = {[22520]=true, [28234]=true, [34781]=true, [36954]=true}
local seen, pins, variants, names, wrathMaps = {}, 0, 0, 0, 0
for _, map in pairs(AzerothRouteInteriors) do
    if map.wrath then wrathMaps = wrathMaps + 1 end
    for _, floor in ipairs(map.floors) do
        for _, boss in ipairs(floor.bosses) do
            for i, npc in ipairs(boss[5]) do
                if events[npc] then
                    assert(not stats[npc], 'event markers are not opponents')
                elseif not map.wrath or i == 1 or stats[npc] then
                    -- Extra scripted forms can advance a Wrath encounter
                    -- without having a separate combat tooltip.
                    local row = assert(stats[npc], boss[1])
                    assert(row.mesh and row.mesh == row.mesh:lower() and row.icon, boss[1])
                    seen[npc] = true
                    for _, variant in pairs({row[3], row.heroic10, row.heroic25}) do
                        assert(map.variants[variant] == npc, boss[1])
                    end
                    if not map.wrath and #boss[5] > 1 then assert(row[4] and row[4] ~= '', boss[1]) end
                end
            end
            pins = pins + 1
        end
    end
    for npc, base in pairs(map.variants) do
        local row = stats[base]
        if row or not map.wrath then
            assert((row[3] == npc or row.heroic10 == npc or row.heroic25 == npc) and stats[npc], npc)
            assert(row[4] == stats[npc][4], 'variant lost actor name')
            seen[npc], variants = true, variants + 1
        end
    end
end
for npc, row in pairs(stats) do
    assert(seen[npc] and row[1] > 0 and row[1] % 1 == 0, npc)
    assert(row[2] >= 0 and row[2] % 1 == 0, npc)
    names = names + 1
end
assert(names == 786 and variants == 247 and pins == 489 and wrathMaps == 24)
assert(stats[23953][1] == 192200 and stats[stats[23953][3]][1] == 417056)
assert(stats[24200][4] == 'Skarvald the Constructor' and stats[24201][4] == 'Dalronn the Controller')
assert(stats[36597].heroic10 == 39167 and stats[36597].heroic25 == 39168)
assert(stats[17830] and AzerothRouteInteriors[389].floors[1].bosses[5].optional)
assert(stats[11520][1] == 1869 and stats[11520][2] == 0) -- Taragaman
assert(stats[11518][1] == 1382 and stats[11518][2] == 1712) -- Jergosh
assert(stats[8443][1] == 13290) -- Level 50 Avatar of Hakkar
assert(stats[17537][4] == 'Vazruden' and stats[17536][4] == 'Nazan')
assert(stats[17308][1] == 59836 and stats[stats[17308][3]][1] == 82642)
assert(stats[10184][1] == 4880750 and stats[stats[10184][3]][1] == 22312000)
print(('Checked %d NPC references including %d difficulty variants across %d encounters.'):format(names, variants, pins))
