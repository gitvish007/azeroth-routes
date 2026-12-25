-- No client item cache or AtlasLoot installation is required to inspect the catalog.
local root = arg[1] or 'AzerothRoutes/'
dofile(root..'InteriorData.lua')
assert(not AzerothRouteLootData)
dofile(root..'LootData.lua')
dofile(root..'Loot.lua')
local loot, packed = AzerothRouteLoot, AzerothRouteLootData
-- Only this test expands every record. The UI reads a single mode and
-- decodes item fields only for the rows that fit on its current page.
local bosses, items = {}, {}
for block, records in pairs(packed.items) do
    assert(type(records) == 'string')
    for token in records:gmatch('@(%d+)|') do
        local id = tonumber(token)
        assert(math.floor(id/100) == block and not items[id])
        items[id] = {loot:ItemInfo(id)}
    end
end
assert(not loot:ItemInfo(1) and not loot:ItemInfo(14140))
local seen, used, count, pins, modes, inventory = {}, {}, 0, 0, 0, 0
local active, tokens, quests = 0, 0, 0
local function checkTable(list)
    local unique = {}
    for _, item in ipairs(list) do
        assert(not unique[item], 'duplicate item '..item)
        local row = assert(items[item], item)
        assert(row[1] ~= '' and row[2] >= 0 and row[2] <= 7 and row[3] ~= '')
        assert(row[2] == 3 or row[2] == 4 or row[3] == 'Token' or row[3] == 'Quest Item', item)
        assert(row[4]:sub(1, 16) == [[Interface\Icons\]] and #row[4] > 16, item)
        assert(row[5] >= 0 and row[6] >= 0)
        unique[item], used[item] = true, true
    end
end
for _, map in pairs(AzerothRouteInteriors) do
    for _, floor in ipairs(map.floors) do
        for _, boss in ipairs(floor.bosses) do
            pins = pins + 1
            local hasLoot = false
            for _, npc in ipairs(boss[5]) do
                local row = {normal=AzerothRouteLoadLootData({npc}, 'normal'),
                             heroic=AzerothRouteLoadLootData({npc}, 'heroic')}
                bosses[npc] = row
                if boss.heroic then
                    assert(#row.normal == 0 and #row.heroic > 0, boss[1])
                else
                    checkTable(row.normal)
                end
                if #row.heroic > 0 then checkTable(row.heroic); modes = modes + 1 end
                local nonempty = #row.normal > 0 or #row.heroic > 0
                assert((packed.bosses[npc] ~= nil) == nonempty, npc)
                if nonempty then hasLoot = true end
                seen[npc] = true
            end
            assert(loot:HasLoot(boss) == hasLoot, boss[1])
            if hasLoot then active = active + 1 end
        end
    end
end
for npc in pairs(bosses) do assert(seen[npc], npc); count = count + 1 end
for npc, encoded in pairs(packed.bosses) do assert(seen[npc] and type(encoded) == 'string', npc) end
for id, row in pairs(items) do
    assert(used[id], id)
    inventory = inventory + 1
    if row[3] == 'Token' then tokens = tokens + 1 end
    if row[3] == 'Quest Item' then quests = quests + 1 end
end
assert(pins == 364 and active == 361 and count == 395 and modes == 61)
assert(inventory == 3170 and tokens == 88 and quests == 233)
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
-- No miscellaneous drops for Oggleflint, Bazzalan or Hamhock.
for _, npc in ipairs({11517,11519,1717}) do
    assert(not packed.bosses[npc] and #bosses[npc].normal == 0)
end
-- Grouped, nested reference, chest, raid-size and Heroic-only rewards.
assert(has(17308,'normal',24069) and not has(17308,'heroic',24069))
assert(has(17308,'heroic',27462) and not has(17308,'normal',27462))
assert(has(17537,'normal',24044) and not has(17537,'heroic',24044))
assert(has(17537,'heroic',29346) and items[24044][7]=='Reinforced Fel Iron Chest')
assert(has(19218,'normal',28249) and has(19710,'heroic',28249))
assert(has(23035,'heroic',32768) and #bosses[23035].normal == 0)
assert(has(22520,'normal',28747) and items[28747][7]=='Dust Covered Chest')
assert(has(9039,'normal',11922) and has(12018,'normal',18646))
assert(has(10184,'normal',49308) and not has(10184,'heroic',49308))
assert(has(10184,'heroic',49490) and not has(10184,'normal',49490))
-- Vendor exchanges, currency, raid armor and quest-based exchange tokens.
for _, id in ipairs({29434,47241,28558,29753,21229}) do assert(items[id][3] == 'Token', id) end
-- Dedicated quest turn-ins qualify even if legendary. Ordinary legendary drops,
-- linen cloth and drinking water do not qualify.
for _, id in ipairs({18563,18564}) do assert(items[id][3] == 'Quest Item', id) end
for _, id in ipairs({32837,32838,34334,17204,2589,1179}) do assert(not items[id], id) end
print(('Verified %d/%d loot markers, %d NPCs, %d alternate or Heroic tables, %d items (%d tokens, %d quest items).')
    :format(active,pins,count,modes,inventory,tokens,quests))
