-- No client item cache or AtlasLoot installation is required to inspect the catalog.
local root = arg[1] or 'AzerothRoutes/'
local lod = root:gsub('AzerothRoutes/?$', 'AzerothRoutes_Loot/')
dofile(root..'InteriorData.lua')
for line in io.lines(root..'AzerothRoutes.toc') do
    assert(not line:find('LootData.lua', 1, true), 'the main addon must not load item data on login')
end
local toc = assert(io.open(lod..'AzerothRoutes_Loot.toc'))
local manifest = toc:read('*a')
toc:close()
assert(manifest:match('## LoadOnDemand:%s*1') and manifest:match('LootData%.lua%s+Loot%.lua'))
assert(not AzerothRouteLootData)
dofile(lod..'LootData.lua')
local bosses, items = AzerothRouteLootData.bosses, AzerothRouteLootData.items
local seen, used, count, pins, modes, inventory = {}, {}, 0, 0, 0, 0
local function checkTable(list)
    local unique = {}
    assert(#list > 0)
    for _, item in ipairs(list) do
        assert(not unique[item], 'duplicate item '..item)
        local row = assert(items[item], item)
        assert(row[1] ~= '' and row[2] >= 0 and row[2] <= 7 and row[3] ~= '')
        assert(row[4]:sub(1, 16) == [[Interface\Icons\]] and #row[4] > 16, item)
        assert(row[5] >= 0 and row[6] >= 0)
        unique[item], used[item] = true, true
    end
end
for _, map in pairs(AzerothRouteInteriors) do
    for _, floor in ipairs(map.floors) do
        for _, boss in ipairs(floor.bosses) do
            pins = pins + 1
            for _, npc in ipairs(boss[5]) do
                local row = assert(bosses[npc], boss[1])
                if boss.heroic then
                    assert(not row.normal and row.heroic, boss[1])
                else
                    checkTable(row.normal)
                end
                if row.heroic then checkTable(row.heroic); modes = modes + 1 end
                seen[npc] = true
            end
        end
    end
end
for npc in pairs(bosses) do assert(seen[npc], npc); count = count + 1 end
for id in pairs(items) do assert(used[id], id); inventory = inventory + 1 end
assert(pins == 364 and count == 395 and modes == 61)
local function has(npc, mode, item)
    for _, id in ipairs(bosses[npc][mode]) do if id == item then return true end end
    return false
end
-- The two boss-specific RFC lists and the quest summon match the in-game report.
for _, id in ipairs({14145,14148,14149,14540}) do assert(has(11520,'normal',id)) end
for _, id in ipairs({14147,14150,14151}) do assert(has(11518,'normal',id)) end
assert(#bosses[11520].normal == 4 and #bosses[11518].normal == 3)
assert(items[14150][1] == 'Robe of Evocation' and items[14150][3] == 'Chest, Cloth')
assert(has(17830,'normal',24225) and items[24225][1]=='Blood of the Wrathful')
assert(items[24225][3]=='Quest Item' and #bosses[17830].normal == 1)
assert(bosses[11517].commonOnly and bosses[11519].commonOnly and not bosses[11520].commonOnly)
-- Grouped, nested reference, chest, raid-size and Heroic-only rewards.
assert(has(17308,'normal',24069) and not has(17308,'heroic',24069))
assert(has(17308,'heroic',27462) and not has(17308,'normal',27462))
assert(has(17537,'normal',24044) and not has(17537,'heroic',24044))
assert(has(17537,'heroic',29346) and items[24044][7]=='Reinforced Fel Iron Chest')
assert(has(19218,'normal',28249) and has(19710,'heroic',28249))
assert(has(23035,'heroic',32768) and not bosses[23035].normal)
assert(has(22520,'normal',28747) and items[28747][7]=='Dust Covered Chest')
assert(has(9039,'normal',11922) and has(12018,'normal',18646))
assert(has(10184,'normal',49308) and not has(10184,'heroic',49308))
assert(has(10184,'heroic',49490) and not has(10184,'normal',49490))
assert(has(22917,'normal',32837) and has(22917,'normal',32838))
print(('Verified %d encounters, %d loot entries, %d alternate or Heroic tables and %d items.'):format(pins,count,modes,inventory))
