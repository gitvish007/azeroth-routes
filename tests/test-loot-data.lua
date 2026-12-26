-- No client item cache or AtlasLoot installation is required to inspect the catalog.
local root = arg[1] or 'AzerothRoutes/'
dofile(root..'Data.lua')
dofile(root..'CreditData.lua')
dofile(root..'InteriorData.lua')
dofile(root..'Instances.lua')
assert(not AzerothRouteLootData)
dofile(root..'LootData.lua')
dofile(root..'Loot.lua')
local loot, packed = AzerothRouteLoot, AzerothRouteLootData
-- Options can open every entrance without disturbing already loaded floors.
local tbc, onyxia = 0, 0
local ramparts = AzerothRouteInteriors[543].floors[1]
local cached = ramparts.bosses
for _, route in pairs(AzerothRouteData) do
    for _, stop in ipairs(route.stops) do
        if stop[4] == 'portal' or stop[4] == 'raid' then
            assert(loot:CanBrowse(stop[3]), stop[3])
            local list, kind = loot:Bosses(stop[3])
            assert(list and #list > 0, stop[3])
            if stop[4] == 'portal' and stop[14] == 'tbc' then
                assert(kind == 'D', stop[3])
                for _, boss in ipairs(list) do
                    assert(#AzerothRouteLoadLootData(boss[5], 'heroic') > 0, boss[1])
                end
                tbc = tbc + 1
            elseif stop[3] == "Onyxia's Lair" then
                assert(kind == 'R' and list[1][5][1] == 10184)
                onyxia = onyxia + 1
            end
        end
    end
end
assert(tbc == 16 and onyxia == 1)
assert(cached == ramparts.bosses and not rawget(AzerothRouteInteriors[532].floors[1], 'bosses'))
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
local seen, used, count, pins, modes, active = {}, {}, 0, 0, 0, 0
local rank = {}
for index, category in ipairs({'Cloth','Leather','Mail','Plate','Back','Neck',
    'Finger','Trinket','Shield','Held In Off-hand','Relic','Weapon','Ammo','Bag',
    'Gem','Consumable','Miscellaneous','Token','Mount','Companion','Quest Item',
    'Recipe','Currency','Trade Goods'}) do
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
        assert((row[2] >= 3 and row[2] <= 5) or row[3] == 'Token' or row[3] == 'Currency'
            or row[3] == 'Quest Item', item)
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
assert(pins == 364 and active == 361 and count == 395 and modes == 61)
local function inventoryCounts()
    local inventory, tokens, currencies, quests, legendary = 0, 0, 0, 0, 0
    for id in pairs(used) do
        local row = items[id]
        inventory = inventory + 1
        if row[3] == 'Token' then tokens = tokens + 1 end
        if row[3] == 'Currency' then currencies = currencies + 1 end
        if row[3] == 'Quest Item' then quests = quests + 1 end
        if row[2] == 5 then legendary = legendary + 1 end
    end
    return inventory, tokens, currencies, quests, legendary
end
local inventory, tokens, currencies, quests, legendary = inventoryCounts()
assert(inventory == 3174 and tokens == 86 and currencies == 2 and quests == 233 and legendary == 6)

-- Native Wrath maps include the Culling in Kalimdor. Onyxia already
-- has an atlas pin. Ulduar hard modes stay within each raid size.
local expected = {}
for _, stop in ipairs(AzerothRouteData.Kalimdor.stops) do
    if stop[14] == 'wrath' and stop[4] == 'portal' then expected[stop[3]] = 'D' end
end
for _, stop in ipairs(AzerothRouteData.Northrend.stops) do
    if stop[4] == 'portal' then
        expected[stop[3]] = 'D'
    elseif stop[4] == 'raid' then
        expected[stop[3]] = AzerothRouteCredit.Northrend[stop[1]].heroic and 'H' or 'R'
    end
end
local difficulties = {
    D = {'normal', 'heroic'}, R = {'normal', '25'}, H = {'normal', '25', '10H', '25H'},
}
local heroicOnly = {[26796]=true, [30258]=true, [29932]=true, [32273]=true}
local wrathMaps, wrathBosses, wrathTables = 0, 0, 0
for name in pairs(packed.wrath) do
    assert(loot:CanBrowse(name), name)
    local encounters, kind = loot:Bosses(name)
    assert(expected[name] and kind == expected[name] and #encounters > 0, name)
    expected[name] = nil
    wrathMaps = wrathMaps + 1
    for _, boss in ipairs(encounters) do
        local npc = boss[5][1]
        assert(#boss[1] > 0 and not seen[npc] and loot:HasLoot(boss), name)
        assert(boss.heroic == heroicOnly[npc], boss[1])
        seen[npc], bosses[npc] = true, {}
        wrathBosses = wrathBosses + 1
        if kind ~= 'H' then
            assert(#AzerothRouteLoadLootData(boss[5], '10H') == 0, boss[1])
            assert(#AzerothRouteLoadLootData(boss[5], '25H') == 0, boss[1])
        end
        for _, mode in ipairs(difficulties[kind]) do
            local list = AzerothRouteLoadLootData(boss[5], mode)
            bosses[npc][mode] = list
            if boss.heroic and mode == 'normal' then
                assert(#list == 0, boss[1])
            else
                assert(#list > 0, boss[1]..' '..mode)
                checkTable(list)
                wrathTables = wrathTables + 1
            end
        end
    end
end
assert(next(expected) == nil, next(expected))
assert(wrathMaps == 24 and wrathBosses == 125 and wrathTables == 290)
for npc, encoded in pairs(packed.bosses) do assert(seen[npc] and type(encoded) == 'string', npc) end
for id in pairs(items) do assert(used[id], id) end
inventory, tokens, currencies, quests, legendary = inventoryCounts()
assert(inventory == 6825 and tokens == 157 and currencies == 5 and quests == 275 and legendary == 9)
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
-- Dungeon overrides, timed encounters, mounts and end-of-run caches.
assert(bosses[29307].normal.rates[35590] == '33.33%' and not has(29307,'heroic',35590))
assert(bosses[29307].heroic.rates[37634] == '25%' and not has(29307,'normal',37634))
assert(bosses[26693].heroic.rates[44151] == '1.5%' and not has(26693,'normal',44151))
assert(bosses[32273].heroic.rates[43951] == '100%')
assert(bosses[27656].normal.rates[36961] == '25%c' and items[36961][7] == 'Cache of Eregos')
assert(bosses[36954].heroic.rates[50302] == '16.67%c')
-- Sartharion has different drakes by raid size. His 25-player glove
-- tokens use a signed reference ID and two draws from the same pool.
assert(bosses[28860].normal.rates[43986] == '100%v' and not has(28860,'25',43986))
assert(bosses[28860]['25'].rates[43954] == '100%v' and not has(28860,'normal',43954))
assert(bosses[28860]['25'].rates[40628] == '55.56%' and items[40628][3] == 'Token')
assert(bosses[33113].normal.rates[45293] == '20%v')
assert(bosses[33288]['25'].rates[45693] == '100%v' and not has(33288,'normal',45693))
assert(bosses[33288]['25'].rates[45897] == '100%v' and items[45897][3] == 'Quest Item')
assert(has(34780,'25',47041) and items[47041][8] == 'Alliance')
assert(has(34780,'25',47271) and items[47271][8] == 'Horde')
-- Check one unique Halion drop in each list, including the two middle
-- modes where a swapped size/difficulty would silently show wrong loot.
local halion = {normal=53103, ['25']=53125, ['10H']=54556, ['25H']=54576}
for _, mode in ipairs(difficulties.H) do
    for source, id in pairs(halion) do assert(has(39863,mode,id) == (mode == source), id) end
    assert(has(34564,mode,49044) == (mode == '10H'))
    assert(has(36597,mode,50818) == (mode == '25H'))
end
assert(bosses[36597]['25H'].rates[50818] == '100%')
assert(bosses[37215]['25H'].rates[50274] == '75%cq')
assert(bosses[37813]['25H'].rates[50274] == '68%cq')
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
for _, id in ipairs({28558,29753,21229,52025,52026,52027}) do assert(items[id][3] == 'Token', id) end
for _, id in ipairs({29434,43228,44990,47241,49426}) do assert(items[id][3] == 'Currency', id) end
-- Keep both identically named Warglaives together and distinguish the slots.
assert(has(22917,'normal',32837) and has(22917,'normal',32838))
assert(items[32837][2] == 5 and items[32837][3] == 'Main Hand, Sword')
assert(items[32838][2] == 5 and items[32838][3] == 'Off Hand, Sword')
assert(table.concat(bosses[22917].normal,' '):find('32837 32838'))
assert(has(25315,'normal',34334) and has(11502,'normal',17204))
for _, id in ipairs({18563,18564}) do assert(items[id][3] == 'Quest Item', id) end
for _, id in ipairs({2589,1179}) do assert(not items[id], id) end
-- Lady Vashj's helmets precede her vial, recipes, badge and Nether Vortex.
local vashj = bosses[21212].normal
assert(#vashj == 35 and table.concat(vashj,' ',13,17) == '30242 30243 30244 29906 30280')
assert(table.concat(vashj,' ',33) == '23884 29434 30183')
assert(items[vashj[1]][3] == 'Chest, Cloth' and items[vashj[5]][3] == 'Hands, Plate')
-- These encounters used to fill the entire eight-row first page with tokens.
local twins = AzerothRouteLoadLootData({25165,25166}, 'normal')
local gluth = bosses[15932]['25']
for _, list in ipairs({bosses[11380].normal, twins, bosses[15932].normal, gluth}) do
    local count = 0
    for i, id in ipairs(list) do
        if items[id][3] == 'Token' then assert(i > 8); count = count + 1 end
    end
    assert(count >= 8)
end
-- Rates stay with their item, including shared loot, tier tokens and emblems.
assert(twins[1] == 34210 and twins.rates[34210] == '22.22%v' and twins.rates[29434] == '100%v')
assert(gluth[1] == 40198 and gluth.rates[40198] == '1.22%')
assert(gluth.rates[40625] == '20.99%' and gluth.rates[47241] == '100%')
local lichKing = bosses[36597]['25H']
assert(table.concat(lichKing,' ',10) == '52027 52030 52026 52029 52025 52028 50818 50274 51315 49426 49908')
assert(items[50818][3] == 'Mount' and items[49908][3] == 'Trade Goods')
assert(lichKing.rates[49426] == '100%' and lichKing.rates[52030] == '33.33%')
-- Deathbringer Saurfang, 25 Normal. All three marks fit on page one.
-- Page two shows the quest shard, Emblem of Frost and Primordial Saronite.
local saurfang = bosses[37813]['25']
assert(table.concat(saurfang,' ',6) == '52027 52026 52025 50274 49426 49908')
assert(saurfang.rates[52026] == '55.56%c' and saurfang.rates[50274] == '38%cq')
assert(saurfang.rates[49426] == '100%c' and saurfang.rates[49908] == '20%c')
assert(items[32458][3] == 'Mount' and has(19622,'normal',32458) and has(19622,'normal',30280))
print(('Verified %d/%d loot markers, %d NPCs, %d alternate or Heroic tables.'):format(active,pins,count,modes))
print(('Verified %d Wrath maps, %d encounters and %d loot tables.'):format(wrathMaps,wrathBosses,wrathTables))
print(('Catalog has %d items (%d tokens, %d currencies, %d quest items, %d legendary).'):format(
    inventory,tokens,currencies,quests,legendary))
