-- Replays use the actual atlas. Height hints describe nearby paths, never
-- boss progression, a live door state or the player's exact altitude.
local root = arg[1] or 'AzerothRoutes/'
for _, file in ipairs({'InteriorData','IndoorPaths','IndoorTerrain','IndoorFloors',
                       'TransitionData','IndoorTravel','IndoorRouting'}) do
    dofile(root..file..'.lua')
end
local atlas, routing = AzerothRouteInteriors, AzerothRouteIndoorRouting

-- The library above Jandice and the room below use the same floor crop.
-- Start at the doorway, cross her skull and continue toward the stairs.
local f = atlas[289].floors[1]
local boss = f.bosses[3]
assert(boss[1] == 'Jandice Barov')
local function approach(dx, dy, inRange)
    local x, y = boss[3]+dx/f.size, boss[4]+dy/f.size
    local path = assert(routing.Path(289,1,x,y,1,3,nil,inRange))
    local yards, _, east, south, level = routing.Distance(289,1,x,y,1,3,nil,inRange)
    assert(path.level == level)
    return path, yards, east, south
end
local cold, _, coldDirection = approach(0,7)
assert(cold.nearby and cold.level == 'Check level' and not coldDirection)
for _, offset in ipairs({4, 6, 7, 9}) do
    routing.Clear()
    for i = 28, -12, -2 do
        local p, yards, east, south = approach(i, offset)
        if i*i + offset*offset <= 20^2 then
            assert(p.level == 'Boss below' and not p.nearby and not p.gap)
            assert(#p[1] > 30 and yards > 300 and east*east + south*south >= 4)
            if i == 0 then
                local direct, short = approach(i, offset, true)
                assert(direct.nearby and not direct.level and #direct[1] == 4 and direct[1].kind == 'nearby')
                assert(math.abs(short-offset) < .01 and approach(i, offset).level == 'Boss below')
                -- Even a live target cannot authorize a route across empty terrain.
                local clear = AzerothRouteIndoorFloors.ClearBearing
                AzerothRouteIndoorFloors.ClearBearing = function() return false end
                assert(approach(i, offset, true).level == 'Boss below')
                AzerothRouteIndoorFloors.ClearBearing = clear
            end
        else
            assert(not p.level)
        end
    end
    assert(not approach(-23,offset).level, 'lingering level cue away from the boss')
end
-- A jump loses the old match. Only a nearby target confirms arrival.
assert(approach(0,0).level == 'Check level')
local arrived, yards = approach(0,0,true)
assert(not arrived.level and not arrived.nearby and yards < 1)

-- Rattlegore and the hatchlings share a footprint. The route along the
-- upper room runs about 12 yards east of the skull, then south to the stairs.
do
    local rattlegore = f.bosses[4]
    assert(rattlegore[5][1] == 11622 and rattlegore.levels)
    local function step(dx, dy, nearby)
        local x, y = rattlegore[3]+dx/f.size, rattlegore[4]+dy/f.size
        local p = routing.Path(289,1,x,y,1,4,nil,nearby)
        local d, _, east, south, level = routing.Distance(289,1,x,y,1,4,nil,nearby)
        assert(p.level == level)
        return p, d, east, south
    end
    routing.Clear()
    assert(step(1,0).level == 'Check level')
    assert(step(1,0,false).level == 'Check level')
    assert(not step(1,0,true).level)
    routing.Clear()
    step(17,-30)
    step(17,-19)
    step(11,-12)
    step(6,-6)
    for dx = 1, -1, -1 do
        local p, d, _, south = step(dx,0,false)
        assert(p.level == 'Boss below' and not p.gap and not p.nearby)
        assert(d > 150 and south > 20, 'keep guiding toward the stairs above Rattlegore')
    end
    routing.Clear()
    for dy=30,0,-10 do step(-10,dy) end
    local p, d = step(-1,0)
    assert(not p.level and d < 2, 'the lower corridor reaches Rattlegore normally')
end

-- Facing the other level of the study. The plan scales and origins differ.
local function study(fi, target, index, dy, expected)
    routing.Clear()
    local here, dest = atlas[289].floors[fi], atlas[289].floors[target]
    local b = dest.bosses[index]
    local x = (here.west-dest.west+b[3]*dest.size)/here.size
    local y = (here.north-dest.north+b[4]*dest.size+dy)/here.size
    for _, inRange in ipairs({false, true}) do
        local p = routing.Path(289,fi,x,y,target,index,nil,inRange)
        local distance, _, dx, south, level = routing.Distance(289,fi,x,y,target,index,nil,inRange)
        assert(p.level == expected and level == expected and distance > 40 and dx and south, b[1])
    end
end
study(3,4,1,0,'Boss below')
study(4,3,2,3,'Boss above')

-- Check every signed reference after the graph is repacked. A fresh match
-- with a live boss in short range must not produce a spurious warning.
local maps, bosses, stacked, locations, actions, summons, accessMaps = 0,0,0,0,0,0,0
for id, map in pairs(atlas) do
    local data = AzerothRouteLoadIndoorPaths(id)
    local hasLevels, hasAction = false, false
    maps = maps+1
    for fi, floor in ipairs(map.floors) do
        for bi, b in ipairs(floor.bosses) do
            bosses = bosses+1
            if b.access then
                assert(not b.summon and #b[2] <= 100 and b[2]:match('%.$'), b[1])
                actions, hasAction = actions+1, true
            elseif b.summon then
                summons, hasAction = summons+1, true
            end
            if b.levels then
                local target = data.targets[fi][bi]
                local seen = {}
                for token in b.levels:gmatch('%-?%d+') do
                    local node = math.abs(tonumber(token))
                    local other = data.nodes[3*node-2]
                    assert(other and node ~= target and not seen[node], b[1])
                    seen[node] = true
                    local plan = map.floors[other]
                    local w = plan.west-data.nodes[3*node-1]*plan.size
                    local n = plan.north-data.nodes[3*node]*plan.size
                    local dx = w-(floor.west-data.nodes[3*target-1]*floor.size)
                    local dy = n-(floor.north-data.nodes[3*target]*floor.size)
                    assert(dx*dx + dy*dy <= 30.01^2, b[1])
                end
                routing.Clear()
                local p = routing.Path(id,fi,b[3],b[4],fi,bi,nil,true)
                assert(next(seen) and not p.level, b[1])
                stacked, hasLevels = stacked+1, true
            end
        end
    end
    if hasLevels then locations = locations+1 end
    if hasAction then accessMaps = accessMaps+1 end
end
assert(maps == 50 and bosses == 364)
assert(stacked >= 90 and actions >= 141 and summons >= 10)
print(('Checked level data for %d bosses in %d maps and %d access hints plus %d summons across %d maps.')
    :format(stacked, locations, actions, summons, accessMaps))
