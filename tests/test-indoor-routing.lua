-- Lua 5.1. Run against the shipped atlas and actual route solver without WoW frames.
local root = arg[1] or 'AzerothRoutes/'
dofile(root..'InteriorData.lua')
dofile(root..'IndoorPaths.lua')
dofile(root..'IndoorTerrain.lua')
dofile(root..'IndoorFloors.lua')
dofile(root..'IndoorRouting.lua')
local atlas, graphs = AzerothRouteInteriors, AzerothRouteIndoorPaths
local route, walkable = AzerothRouteIndoorRouting.Path, AzerothRouteIndoorFloors.Walkable

local maps, nodes, links, bosses = 0, 0, 0, 0
local function path(id, fi, x, y, floor, index)
    local boss = atlas[id].floors[floor].bosses[index]
    local result = assert(route(id, fi, x, y, floor, index), boss[1])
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
    if result.gap or result.transfer then
        assert(not yards, 'uncertain distance: '..boss[1])
    else
        assert(yards and math.abs(yards-measured)<.1, 'wrong length including landings: '..boss[1])
    end
    return result
end

for id, map in pairs(atlas) do
    local graph = assert(graphs[id], map.name)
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
            bosses = bosses + 1
        end
    end
end
assert(maps == 50 and bosses == 363, 'incomplete route coverage')

-- Select any Ragefire boss on a fresh visit. Switching targets does not
-- require killing the previous encounter or moving to its location.
local rfc = atlas[389].floors[1]
local function ragefire(x, y, index)
    local result = path(389, 1, x, y, 1, index)
    assert(#result == 1 and not result.gap and not result.transfer and #result[1] > 4)
    return result[1]
end
local x, y = unpack(rfc.entry)
for _, index in ipairs({2, 4, 1, 3}) do ragefire(x, y, index) end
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
AzerothRouteIndoorRouting.Clear()
print(('Checked %d nodes and %d walking links to %d bosses in %d instances.'):format(nodes, links, bosses, maps))
