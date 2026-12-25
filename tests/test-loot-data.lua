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
local active, tokens, quests, legendary = 0, 0, 0, 0
local rank = {}
for index, category in ipairs({'Token','Cloth','Leather','Mail','Plate','Back','Neck',
    'Finger','Trinket','Shield','Held In Off-hand','Relic','Weapon','Ammo','Bag','Mount',
    'Companion','Recipe','Quest Item','Gem','Trade Goods','Consumable','Miscellaneous'}) do
    rank[category] = index
end
local function checkTable(list)
    local unique, previous = {}, 0
    for _, item in ipairs(list) do
        assert(not unique[item], 'duplicate item '..item)
        local rate = assert(list.rates[item], 'missing drop rate for '..item)
        local percent = assert(rate:match('^(.-)%%[cvq]*$'), rate)
        local lo, hi = percent:match('^([%d.]+)–([%d.]+)$')
        lo, hi = tonumber(lo or percent:match('^<?([%d.]+)$')), tonumber(hi)
        assert(lo and lo > 0 and lo <= 100 and (not hi or (lo < hi and hi <= 100)), rate)
        local row = assert(items[item], item)
        assert(row[1] ~= '' and row[2] >= 0 and row[2] <= 7 and row[3] ~= '')
        assert((row[2] >= 3 and row[2] <= 5) or row[3] == 'Token' or row[3] == 'Quest Item', item)
        local slot, kind = row[3]:match('^([^,]+), (.+)$')
        local current = rank[kind] or rank[slot] or rank[row[3]] or rank.Weapon
        assert(current >= previous, 'out of order: '..item..' '..row[3])
        previous = current
        assert(row[4]:sub(1, 16) == [[Interface\Icons\]] and #row[4] > 16, item)
        assert(row[5] >= 0 and row[6] >= 0)
        unique[item], used[item] = true, true
    end
    return unique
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
            if #boss[5] > 1 then
                for _, mode in ipairs({'normal', 'heroic'}) do
                    local combined = checkTable(AzerothRouteLoadLootData(boss[5], mode))
                    for _, npc in ipairs(boss[5]) do
                        for _, id in ipairs(bosses[npc][mode]) do
                            assert(combined[id] ~= nil, 'missing shared loot '..id)
                            combined[id] = false
                        end
                    end
                    for id, extra in pairs(combined) do assert(not extra, 'unexpected shared loot '..id) end
                end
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
    if row[2] == 5 then legendary = legendary + 1 end
end
assert(pins == 364 and active == 361 and count == 395 and modes == 61)
assert(inventory == 3174 and tokens == 88 and quests == 233 and legendary == 6)
-- A single item's odds are scoped to a boss and difficulty. Repeated
-- equipment rolls, a conditional chest and quest loot carry distinct odds.
assert(bosses[16152].normal.rates[30480] == '1%')
assert(bosses[16152].normal.rates[28453] == '16.67%')
assert(bosses[11502].normal.rates[17204] == '3%')
assert(bosses[11502].normal.rates[19017] == '100%q')
assert(bosses[11501].normal.rates[18532] == '7.5–30.47%cv')
assert(bosses[17537].heroic.rates[27452] == '60%c')
assert(bosses[10184].normal.rates[49636] == '1%' and bosses[10184].heroic.rates[49636] == '2%')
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
-- Keep both identically named Warglaives together and distinguish the slots.
assert(has(22917,'normal',32837) and has(22917,'normal',32838))
assert(items[32837][2] == 5 and items[32837][3] == 'Main Hand, Sword')
assert(items[32838][2] == 5 and items[32838][3] == 'Off Hand, Sword')
assert(table.concat(bosses[22917].normal,' '):find('32837 32838'))
assert(has(25315,'normal',34334) and has(11502,'normal',17204))
for _, id in ipairs({18563,18564}) do assert(items[id][3] == 'Quest Item', id) end
for _, id in ipairs({2589,1179}) do assert(not items[id], id) end
-- All four of Lady Vashj's tokens precede her cloth, leather, mail and plate.
local vashj = bosses[21212].normal
assert(#vashj == 35 and table.concat(vashj,' ',1,4) == '29434 30242 30243 30244')
assert(items[vashj[5]][3] == 'Chest, Cloth' and items[vashj[9]][3] == 'Hands, Plate')
assert(items[32458][3] == 'Mount' and has(19622,'normal',32458) and has(19622,'normal',30280))
print(('Verified %d/%d loot markers, %d NPCs, %d alternate or Heroic tables, %d items (%d tokens, %d quest items, %d legendary).')
    :format(active,pins,count,modes,inventory,tokens,quests,legendary))
