-- Map markers use the achievement encounters regardless of boss order,
-- character progress or the number of creatures represented by one pin.
local root = arg[1] or 'AzerothRoutes/'
dofile(root..'Data.lua')
dofile(root..'DungeonRuns.lua')
dofile(root..'InteriorData.lua')
local credit = AzerothRouteDungeonRuns.IsCreditBoss
local atlas = AzerothRouteInteriors

-- The expected NPCs include both bosses in the Cathedral and Ramparts
-- paired encounters. Zul'Farrak's shared pin only requires Ukorz.
local required = {
    [33]={4275}, [34]={1716}, [36]={639}, [43]={3654}, [47]={4421},
    [48]={4829}, [70]={2748}, [90]={7800}, [109]={5709}, [129]={7358},
    [189]={4543,6487,3975,3976,3977}, [209]={7267}, [229]={9568,10363},
    [230]={9019}, [249]={10184}, [269]={17881}, [289]={10508,1853},
    [309]={14834}, [329]={10813,10440}, [349]={12201}, [389]={11520},
    [409]={11502}, [429]={11492,11496,11501}, [469]={11583},
    [509]={15339}, [531]={15727}, [532]={15690}, [534]={17968},
    [540]={16808}, [542]={17377}, [543]={17308,17536,17537}, [544]={17257},
    [545]={17798}, [546]={17882}, [547]={17942}, [548]={21212},
    [550]={19622}, [552]={20912}, [553]={17977}, [554]={19220}, [555]={18708},
    [556]={18473}, [557]={18344}, [558]={18373}, [560]={18096}, [564]={22917},
    [565]={19044}, [568]={23863}, [580]={25315}, [585]={24664},
}
local function expected(id, npc)
    for _, key in ipairs(required[id]) do if key == npc then return true end end
    return false
end

local maps, markers, criteria = 0, 0, 0
for id, map in pairs(atlas) do
    maps = maps + 1
    local found = 0
    for _, floor in ipairs(map.floors) do
        for _, boss in ipairs(floor.bosses) do
            local marked = false
            for _, npc in ipairs(boss[5]) do
                local needed = expected(id, npc)
                assert(credit(id, {[5]={npc}}) == needed, boss[1]..' '..npc)
                if needed then marked, found = true, found + 1 end
            end
            assert(credit(id, boss) == marked, map.name..' / '..boss[1])
            if marked then
                assert(not boss.optional and not boss.questOnly, 'credit boss missing from route: '..boss[1])
                markers = markers + 1
            end
        end
    end
    for variant, npc in pairs(map.variants) do
        assert(credit(id, {[5]={variant}}) == expected(id, npc), variant)
    end
    assert(found == #required[id], map.name)
    criteria = criteria + found
end
assert(maps == 50 and markers == 59 and criteria == 61)
assert(credit(209, {[5]={7797,7267}}), 'check all creatures on a shared pin')
assert(not credit(389, {[5]={-58630}}), 'scripted spell criteria are not creatures')
assert(not credit(595, {[5]={26529}}), 'Wrath floors are handled by the client')
print(('Checked %d achievement skulls for %d creatures in %d instances.'):format(markers, criteria, maps))
