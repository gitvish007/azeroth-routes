-- Lua 5.1. Run against the shipped atlas and actual route solver without WoW frames.
local root = arg[1] or 'AzerothRoutes/'
dofile(root..'InteriorData.lua')
dofile(root..'IndoorPaths.lua')
dofile(root..'IndoorTerrain.lua')
dofile(root..'IndoorFloors.lua')
dofile(root..'IndoorRouting.lua')
local atlas = AzerothRouteInteriors
local route, walkable = AzerothRouteIndoorRouting.Path, AzerothRouteIndoorFloors.Walkable

-- Changing the target should reuse the graph. Its temporary coordinate
-- and link arrays must be collectable without first leaving the dungeon.
do
    local loadPaths, reads = AzerothRouteLoadIndoorPaths, 0
    local scratch = setmetatable({}, {__mode = 'v'})
    function AzerothRouteLoadIndoorPaths(id)
        assert(id == 389)
        local data = loadPaths(id)
        reads = reads + 1
        scratch[1], scratch[2] = data.nodes, data.links
        return data
    end
    local x, y = unpack(atlas[389].floors[1].entry)
    collectgarbage('collect')
    local before = collectgarbage('count')
    assert(route(389, 1, x, y, 1, 1))
    collectgarbage('collect')
    assert(not next(scratch))
    -- Rebuilding the destination tree should need only the small frontier
    -- queue. Compare to the retained graph, independent of Lua word size.
    local loaded = collectgarbage('count')
    collectgarbage('stop')
    for i = 1, 20 do
        assert(AzerothRouteIndoorRouting.Distance(389, 1, x, y, 1, i % 5 + 1))
    end
    local allocated = collectgarbage('count') - loaded
    collectgarbage('restart')
    assert(allocated < loaded - before, 'too much temporary memory switching boss targets')
    assert(route(389, 1, x, y, 1, 2) and reads == 1)
    AzerothRouteIndoorRouting.Clear()
    assert(route(389, 1, x, y, 1, 1) and reads == 2)
    AzerothRouteIndoorRouting.Clear()
    AzerothRouteLoadIndoorPaths = loadPaths
end

local maps, nodes, links, bosses, entrances = 0, 0, 0, 0, 0
local function path(id, fi, x, y, floor, index, trail)
    local f = atlas[id].floors[floor]
    local boss = index == 0 and {'Entrance', '', unpack(f.entry)} or f.bosses[index]
    local result = assert(route(id, fi, x, y, floor, index, trail), boss[1])
    local first, last = result[1], result[#result]
    assert(first.floor == fi and first[1] == x and first[2] == y, 'player origin: '..boss[1])
    assert(last.floor == floor and last[#last-1] == boss[3] and last[#last] == boss[4], boss[1])
    local measured, prevW, prevN = 0
    for i, leg in ipairs(result) do
        assert(#leg >= 2 and #leg % 2 == 0 and atlas[id].floors[leg.floor], boss[1])
        local frame = atlas[id].floors[leg.floor]
        for j=1,#leg,2 do
            local w,n = frame.west - frame.size*leg[j], frame.north - frame.size*leg[j+1]
            if prevW then measured = measured + math.sqrt((w-prevW)^2 + (n-prevN)^2) end
            prevW,prevN = w,n
        end
        local nextLeg = result[i+1]
        if nextLeg and nextLeg.floor ~= leg.floor then
            assert(leg.exit == nextLeg.floor, 'missing floor transition: '..boss[1])
        end
    end
    local yards = AzerothRouteIndoorRouting.Distance(id, fi, x, y, floor, index)
    if result.nearby then
        assert(fi == floor and index ~= 0 and #result == 1 and #first == 4 and first.kind == 'nearby')
        assert(measured <= 20 and yards > 120, 'bearing must not shorten the walking graph: '..boss[1])
    elseif result.gap or result.transfer then
        assert(not yards, 'uncertain distance: '..boss[1])
    else
        assert(yards and math.abs(yards-measured)<.1, 'wrong length including landings: '..boss[1])
    end
    return result
end

for id, map in pairs(atlas) do
    local graph = assert(AzerothRouteLoadIndoorPaths(id), map.name)
    assert(#graph.nodes % 3 == 0 and #graph.targets == #map.floors, map.name)
    maps = maps + 1
    local points = {}
    for i = 1, #graph.nodes, 3 do
        local fi, x, y = unpack(graph.nodes, i, i+2)
        local f = assert(map.floors[fi], map.name)
        assert(x >= 0 and x <= 1 and y >= 0 and y <= 1, f.name)
        local w, n = f.west - f.size*x, f.north - f.size*y
        assert(walkable(id, fi, w, n), 'node outside terrain: '..f.name)
        points[#points+1] = {floor=fi, w=w, n=n, adjacent={}}
        nodes = nodes + 1
    end
    for _, edges in ipairs({graph.links, graph.transfers or {}, graph.gaps or {}}) do
        assert(#edges % 2 == 0, map.name)
        for i = 1, #edges, 2 do
            local a, b = points[edges[i]], points[edges[i+1]]
            assert(a and b and a ~= b and not a.adjacent[b], 'invalid or duplicate edge: '..map.name)
            a.adjacent[b], b.adjacent[a] = true, true
            -- Never interpolate between two floor crops or across a lift or gap.
            if edges == graph.links then
                links = links + 1
                if a.floor == b.floor then
                    local dw, dn = b.w-a.w, b.n-a.n
                    local steps = math.ceil(math.sqrt(dw*dw + dn*dn))
                    assert(steps > 0, map.name)
                    for k = 1, steps-1 do
                        assert(walkable(id, a.floor, a.w+dw*k/steps, a.n+dn*k/steps), map.name)
                    end
                end
            end
        end
    end

    -- Separate wings may have different entrances. Flood from each entrance
    -- so a fallback direction to a disconnected boss cannot pass this test.
    local queue = {}
    for fi, f in ipairs(map.floors) do
        if f.entry then
            local start = assert(points[graph.entries[fi]], f.name)
            assert(start.floor == fi, f.name)
            assert(start.w == f.west-f.size*f.entry[1] and start.n == f.north-f.size*f.entry[2], f.name)
            entrances = entrances + 1
            start.entry = fi
            queue[#queue+1] = start
        end
    end
    local head = 1
    while queue[head] do
        local point = queue[head]
        for other in pairs(point.adjacent) do
            if not other.entry then
                other.entry = point.entry
                queue[#queue+1] = other
            end
        end
        head = head + 1
    end
    assert(#queue == #points, 'orphan corridor: '..map.name)
    for fi, floor in ipairs(map.floors) do
        assert(#graph.targets[fi] == #floor.bosses, floor.name)
        for bi, boss in ipairs(floor.bosses) do
            local target = assert(points[graph.targets[fi][bi]], boss[1])
            assert(target.floor == fi and target.entry, boss[1])
            local x, y = unpack(map.floors[target.entry].entry)
            local result = path(id, target.entry, x, y, fi, bi)
            assert(#result[1] > 2, 'no approach from entrance: '..boss[1])
            local offset = 3 * graph.targets[fi][bi]
            local reached = false
            for _, leg in ipairs(result) do
                if leg.floor == fi then
                    for i = 1, #leg, 2 do
                        if leg[i] == graph.nodes[offset-1] and leg[i+1] == graph.nodes[offset] then
                            reached = true
                            break
                        end
                    end
                end
            end
            assert(reached, 'missed target node: '..boss[1])
            local back = path(id, fi, boss[3], boss[4], target.entry, 0)
            assert(#back[#back] > 2, 'no way back from '..boss[1])
            bosses = bosses + 1
        end
    end
end
assert(maps == 50 and bosses == 364 and entrances == 59, 'incomplete route coverage')

-- Select any Ragefire boss on a fresh visit. Switching targets does not
-- require killing the previous encounter or moving to its location.
local rfc = atlas[389].floors[1]
local function ragefire(x, y, index)
    local result = path(389, 1, x, y, 1, index)
    assert(#result == 1 and not result.gap and not result.transfer and #result[1] > 4)
    return result[1]
end
local x, y = unpack(rfc.entry)
for _, index in ipairs({2, 4, 1, 3, 5}) do ragefire(x, y, index) end
local full = ragefire(x, y, 2)
local k = 2 * math.floor(#full / 4) - 1
local midX, midY = (full[k]+full[k+2])/2, (full[k+1]+full[k+3])/2
local moved = ragefire(midX, midY, 2)
assert(#moved < #full and moved[3] == full[k+2] and moved[4] == full[k+3], 'backtracked after moving')
local yards = AzerothRouteIndoorRouting.Distance
assert(yards(389,1,midX,midY,1,2) < yards(389,1,x,y,1,2), 'corridor distance follows movement')
assert(not yards(389,1,0,0,1,2), 'unknown approach from outside the floor')
ragefire(midX, midY, 1)
local second = rfc.bosses[2]
ragefire(second[3], second[4], 1)
local back = ragefire(midX, midY, 0)
assert(back[3] == full[k] and back[4] == full[k+1], 'route back must reverse the corridor')

-- From the east bridge Taragaman was visible 22 yards ahead, but the
-- route doubled back and circled the lava via the south bridge.
do
    local function bridge(east, south)
        local px, py = second[3]+east/rfc.size, second[4]+south/rfc.size
        local p = path(389, 1, px, py, 1, 2)
        assert(#p == 1 and not p.nearby and not p.gap, 'missing eastern bridge to Taragaman')
        local length = yards(389, 1, px, py, 1, 2)
        assert(length <= math.sqrt(east^2+south^2)+2, 'detour around Taragaman')
        assert(AzerothRouteIndoorFloors.ClearBearing(389, 1, px, py, second[3], second[4]))
        return length
    end
    AzerothRouteIndoorRouting.Clear()
    assert(bridge(21, 7) < 24) -- open the map halfway along the bridge
    AzerothRouteIndoorRouting.Clear()
    local previous = bridge(31.55, 11.3)
    for step = 32, 0, -2 do
        local length = bridge(21*step/22, 7*step/22)
        assert(length < previous, 'backtracked towards the east bank')
        previous = length
    end
    assert(previous < .01)
    -- Turning around on the same bridge should lead back towards the bank.
    local px, py = second[3]+21/rfc.size, second[4]+7/rfc.size
    local p = path(389, 1, px, py, 1, 0)
    assert(not p.gap and p[1][5] > px, 'return routed back across the boss platform')
end

assert(not route(389, 1, x, y, 2, 0), 'nonexistent entrance floor')
assert(not route(543, 1, x, y, 2, 0), 'floor has no entrance')
local sx, sy = unpack(atlas[189].floors[1].entry)
assert(not route(189, 1, sx, sy, 2, 0), 'disconnected entrance has no return path')

local function fromEntry(id, fi, bi)
    local px, py = unpack(atlas[id].floors[1].entry)
    return path(id, 1, px, py, fi, bi)
end
local top = atlas[543].floors[2].bosses[1]
local down = path(543, 2, top[3], top[4], 1, 1)
assert(#down == 2 and down[1].exit == 1 and not down.gap and not down.transfer)
local ramps = fromEntry(543, 2, 1)
assert(#ramps == 2 and ramps[1].exit == 2 and not ramps.gap and not ramps.transfer)
assert(fromEntry(554, 2, 1).transfer, 'Mechanar lift must stay distinct from a walking route')
assert(fromEntry(409, 1, 10).gap, 'no walking shortcut through lava to Ragnaros')
assert(fromEntry(189, 2, 1).gap, 'no walking shortcut between Scarlet Monastery wings')

-- These walkable sidesteps along the path to Oggleflint are closer to
-- another branch in XY. From that branch it takes hundreds of yards to
-- get back. A continuous walk must stay on the original ledge in both
-- directions. Querying loot/hover distances must not advance the match.
local function checkLedge(ax, ay, bx, by, step)
    AzerothRouteIndoorRouting.Clear()
    local raw = yards(389, 1, bx, by, 1, 1)
    local before = yards(389, 1, ax, ay, 1, 1)
    local back = yards(389, 1, ax, ay, 1, 0)
    assert(raw - before > 100, 'fixture no longer straddles different ledges')
    path(389, 1, ax, ay, 1, 1)
    yards(389, 1, x, y, 1, 3)
    yards(543, 1, .1, .2, 2, 1)
    local matched = yards(389, 1, bx, by, 1, 1)
    assert(math.abs(matched - before - step) < .1, 'sidestep jumped to another ledge')
    path(389, 1, bx, by, 1, 1)
    assert(yards(389, 1, bx, by, 1, 1) == matched)
    path(389, 1, bx, by, 1, 0)
    assert(math.abs(yards(389, 1, bx, by, 1, 0) - back - step) < .1, 'return used a different corridor')
    path(389, 1, ax, ay, 1, 0)
    assert(math.abs(yards(389, 1, ax, ay, 1, 0) - back) < .1)
    -- Reacquire the true nearest branch after teleporting or losing position.
    path(389, 1, x, y, 1, 1)
    path(389, 1, bx, by, 1, 1)
    assert(yards(389, 1, bx, by, 1, 1) == raw)
    assert(not route(389, nil, nil, nil, 1, 1))
    path(389, 1, ax, ay, 1, 1)
    assert(yards(389, 1, ax, ay, 1, 1) == before)
end
checkLedge(.60828, .47163, .60869, .46989, 1)
checkLedge(.59928, .46948, .60052, .46427, 3)
checkLedge(.59646, .46881, .59854, .46012, 5)
checkLedge(.70311, .50502, .70138, .50459, 1)

-- At this wall 17 yards from Oggleflint the upper and lower corridors
-- overlap on the map. The upper route really is over 400 yards long.
do
    local boss = rfc.bosses[1]
    local function near(dx, dy, trail)
        return path(389, 1, boss[3]+dx/rfc.size, boss[4]+dy/rfc.size, 1, 1, trail)
    end
    AzerothRouteIndoorRouting.Clear()
    assert(near(12, 12).nearby, 'cold map open on an ambiguous ledge')
    assert(near(11, 12).nearby and near(12, 12).nearby, 'small steps must not confirm a guess')
    assert(not near(4, 4).nearby, 'resume the short walking path near the boss')
    AzerothRouteIndoorRouting.Clear()
    for _, p in ipairs({{34, 2}, {23, 1}, {18, 1}, {16, -2}, {15, 2}, {14, 4}}) do
        assert(not near(unpack(p)).nearby)
    end
    assert(near(13, 8).nearby and near(12, 12).nearby, 'lost lower corridor beside the wall')
    -- Opening the map on the upper walkway with a recent approach
    -- should keep the actual detour, even at precisely the same XY.
    AzerothRouteIndoorRouting.Clear()
    local w, n = rfc.west - boss[3]*rfc.size, rfc.north - boss[4]*rfc.size
    local upper = near(12, 12, {floor = 1, {w-12, n-29}, {w-12, n-19}})
    assert(not upper.nearby and #upper[1] > 50)
    assert(not near(12, 13).nearby)
    -- The two endpoints are both on terrain but separated by a hole.
    local temple = atlas[109].floors[1]
    local spawn = temple.bosses[1]
    local blocked = path(109, 1, spawn[3]+10/temple.size, spawn[4]+12/temple.size, 1, 1)
    assert(not blocked.nearby and #blocked[1] > 4, 'keep the route around the hole at Spawn of Hakkar')
end

-- The west ramp doubles back over the stable on a higher walkway.
-- From Attumen's room the shorter way out is through the Gatehouse.
do
    local floor = atlas[532].floors[1]
    local function toMoroes(x, y)
        local legs = path(532, 1, x, y, 2, 1)
        assert(#legs == 2 and legs[1].exit == 2 and not legs.gap and not legs.transfer)
        local line = legs[1]
        local w = floor.west - floor.size*line[#line-1]
        local n = floor.north - floor.size*line[#line]
        if legs.stairs then
            assert(legs.stairs == 2 and math.abs(w+1968.3) < 1 and math.abs(n+10984) < 1)
        else
            assert(math.abs(w+1973.5) < 1 and math.abs(n+11036) < 1, 'missed the Gatehouse stairs')
        end
        return line, yards(532, 1, x, y, 2, 1)
    end
    AzerothRouteIndoorRouting.Clear()
    local boss = floor.bosses[1]
    path(532, 1, boss[3], boss[4], 1, 1)
    toMoroes(boss[3], boss[4])
    -- Reopen near the north wall and walk the entire suggested line.
    AzerothRouteIndoorRouting.Clear()
    local leg, remaining = toMoroes(.3225, .7912)
    for i = 3, #leg, 2 do
        local x, y = leg[i-2], leg[i-1]
        local dx, dy = leg[i]-x, leg[i+1]-y
        local steps = math.ceil(math.sqrt(dx*dx + dy*dy)*floor.size/2)
        for j = 1, steps do
            local _, distance = toMoroes(x+dx*j/steps, y+dy*j/steps)
            assert(distance < remaining, 'backtracked inside the stable')
            remaining = distance
        end
    end
    -- A player already on the upper walkway should still use that exit.
    AzerothRouteIndoorRouting.Clear()
    local upper = path(532, 1, .2493, .8756, 2, 1)[1]
    assert(upper.exit == 2 and math.abs(floor.west-floor.size*upper[#upper-1]+1909.6) < 1)
end

-- Follow the long Gatehouse staircase in both directions while the
-- client still reports the floor where the player started the climb.
do
    local plans = atlas[532].floors
    local function stairs(fi, target, index)
        AzerothRouteIndoorRouting.Clear()
        local f, previous = plans[fi]
        for i = 0, 12 do
            local fraction = (fi == 1 and i or 12-i) / 12
            local w, n = -1973.5 + 5.2*fraction, -11036 + 52*fraction
            local x, y = (f.west-w)/f.size, (f.north-n)/f.size
            local legs = path(532, fi, x, y, target, index)
            assert(legs[1].exit == target and not legs.gap and not legs.transfer)
            local remaining = assert(yards(532, fi, x, y, target, index))
            if previous then
                assert(math.abs(previous - remaining - 4.35) < .2, 'stair progress must shorten the route')
                local leg = legs[1]
                local endN = f.north - leg[#leg]*f.size
                assert(math.abs(endN - (fi == 1 and -10984 or -11036)) < 1,
                       'route should show the way to the far landing')
            end
            previous = remaining
        end
    end
    stairs(1, 2, 1)
    stairs(2, 1, 0)
    -- Replay the straight climb through the pillars. The room name can
    -- change during either flight. Keep following the crossing even if
    -- the floor changes before arrival, or the player turns back.
    for _, west in ipairs({-1980, -1975, -1965}) do
        AzerothRouteIndoorRouting.Clear()
        local function traverse(north, fi, target)
            local f = plans[fi]
            local x, y = (f.west-west)/f.size, (f.north-north)/f.size
            local legs = path(532, fi, x, y, target, target-1)
            local distance, stairsTo = yards(532, fi, x, y, target, target-1)
            assert(legs.stairs == target and stairsTo == target and distance < 200)
            local firstN = f.north - legs[1][4]*f.size
            assert(target == 2 and firstN > north or target == 1 and firstN < north)
            return distance
        end
        local previous
        for n = -11034, -10988, 2 do
            local d = traverse(n, n < -11002 and 1 or 2, 2)
            assert(not previous or d < previous)
            previous = d
        end
        for _, target in ipairs({2, 1}) do
            AzerothRouteIndoorRouting.Clear()
            for n = -10988, -11034, -2 do traverse(n, n > -11010 and 2 or 1, target) end
        end
    end
    -- A closed map can supply the active tracker with the same short
    -- movement history. A hover range never changes the crossing.
    AzerothRouteIndoorRouting.Clear()
    local trail = {floor=1, {-1980,-11037}, {-1980,-11034}, {-1980,-11030}, {-1980,-11026}}
    for n = -11026, -10988, 2 do
        local f = plans[1]
        local x, y = (f.west+1980)/f.size, (f.north-n)/f.size
        local d, to = yards(532, 1, x, y, 2, 1, trail)
        assert(to == 2 and d < 180)
        yards(532, 1, x, y, 1, 0)
    end
    -- A single position underneath the stairs is insufficient evidence.
    AzerothRouteIndoorRouting.Clear()
    local floor = plans[1]
    local x, y = (floor.west+1966.5)/floor.size, (floor.north+11013.1)/floor.size
    assert(not yards(532, 1, x, y, 2, 1))
end

-- Walking backwards on a long edge must increase the remaining distance.
local ax, ay, dx, dy = .7116, .4129, .7124-.7116, .4678-.4129
local length = math.sqrt(dx*dx+dy*dy)*rfc.size
local function walk(d)
    local x, y = ax+d*dx/length, ay+d*dy/length
    path(389, 1, x, y, 1, 1)
    return yards(389, 1, x, y, 1, 1)
end
local start = walk(5)
assert(math.abs(walk(10) - start + 5) < .01 and math.abs(walk(4) - start - 1) < .01)

-- Two ends of a Slave Pens gap lie only 2.5 yards apart. The previous
-- side cannot override a landing even when it is inside the tolerance.
local function slavePens(k)
    local nodes = AzerothRouteLoadIndoorPaths(547).nodes
    return path(547, 1, nodes[3*k-1], nodes[3*k], 1, 3)
end
assert(not slavePens(32).gap and slavePens(31).gap and not slavePens(32).gap)
AzerothRouteIndoorRouting.Clear()
print(('Checked %d nodes, %d walking links, %d bosses and %d return portals in %d instances.'):format(nodes, links, bosses, entrances, maps))
