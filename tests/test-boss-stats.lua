local root = arg[1] or 'AzerothRoutes/'
dofile(root..'InteriorData.lua')
dofile(root..'BossStats.lua')
dofile(root..'BossInfo.lua')
local stats = {}
for block, data in pairs(AzerothRouteBossStats) do
    for id in data:gmatch('@(%d+)|') do
        local npc = tonumber(id)
        assert(math.floor(npc/1000) == block and not stats[npc])
        stats[npc] = assert(AzerothRouteBossInfo.Lookup(npc))
    end
end
assert(not AzerothRouteBossInfo.Lookup(22520) and not AzerothRouteBossInfo.Lookup(999999))
local seen, pins, variants, names = {}, 0, 0, 0
for _, map in pairs(AzerothRouteInteriors) do
    for _, floor in ipairs(map.floors) do
        for _, boss in ipairs(floor.bosses) do
            for _, npc in ipairs(boss[5]) do
                if npc == 22520 then
                    assert(not stats[npc] and boss[1] == 'Chess Event', 'event status bar is not an opponent')
                else
                    local row = assert(stats[npc], boss[1])
                    assert(row.mesh and row.mesh == row.mesh:lower() and row.icon, boss[1])
                    seen[npc] = true
                    if row[3] then assert(map.variants[row[3]] == npc, boss[1]) end
                    if #boss[5] > 1 then assert(row[4] and row[4] ~= '', boss[1]) end
                end
            end
            pins = pins + 1
        end
    end
    for npc, base in pairs(map.variants) do
        assert(stats[base][3] == npc and stats[npc], npc)
        assert(stats[base][4] == stats[npc][4], 'variant lost actor name')
        seen[npc], variants = true, variants + 1
    end
end
for npc, row in pairs(stats) do
    assert(seen[npc] and row[1] > 0 and row[1] % 1 == 0, npc)
    assert(row[2] >= 0 and row[2] % 1 == 0, npc)
    names = names + 1
end
assert(names == 452 and variants == 58 and pins == 364)
assert(stats[17830] and AzerothRouteInteriors[389].floors[1].bosses[5].optional)
assert(stats[11520][1] == 1869 and stats[11520][2] == 0) -- Taragaman
assert(stats[11518][1] == 1382 and stats[11518][2] == 1712) -- Jergosh
assert(stats[8443][1] == 13290) -- Level 50 Avatar of Hakkar
assert(stats[17537][4] == 'Vazruden' and stats[17536][4] == 'Nazan')
assert(stats[17308][1] == 59836 and stats[stats[17308][3]][1] == 82642)
assert(stats[10184][1] == 4880750 and stats[stats[10184][3]][1] == 22312000)
print(('Checked %d NPC references including %d difficulty variants across %d encounters.'):format(names, variants, pins))
