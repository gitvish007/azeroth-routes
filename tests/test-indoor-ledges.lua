-- Simulate changing direction and stepping across a second corridor's XY
-- projection. These are candidate ledges. A wall can also separate two paths.
local root = arg[1] or 'AzerothRoutes/'
for _, name in ipairs({'InteriorData', 'IndoorTerrain', 'IndoorFloors', 'TransitionData',
                       'IndoorTravel', 'IndoorPaths', 'IndoorRouting'}) do
    dofile(root..name..'.lua')
end
local routing, travel = AzerothRouteIndoorRouting, AzerothRouteIndoorTravel

-- Independently relax walking distances from a target or corridor node.
-- Leave out gaps and lifts, which break the continuity of a walking trace.
local function costs(start)
    local queue, cost = {start}, {[start] = 0}
    for _, p in ipairs(queue) do
        for _, e in ipairs(p) do
            local d = cost[p] + e.length
            if not cost[e.other] or d < cost[e.other] then
                cost[e.other] = d
                queue[#queue+1] = e.other
            end
        end
    end
    return cost
end

local function graph(id, map, data)
    local points, floors = {}, {}
    for i = 1, #data.nodes, 3 do
        local fi, x, y = unpack(data.nodes, i, i+2)
        local f = map.floors[fi]
        local p = {fi=fi, x=x, y=y, w=f.west-x*f.size, n=f.north-y*f.size, index=#points+1}
        p.near = {}
        -- The custom Gatehouse lanes have their own tests for overlapping landings.
        p.lane = routing.AtGatehouse(id, fi, p.w, p.n)
        points[#points+1] = p
        if not floors[fi] then floors[fi] = {} end
        local list = floors[fi]
        list[#list+1] = p
    end
    for i = 1, #data.links, 2 do
        local a, b = points[data.links[i]], points[data.links[i+1]]
        local d = math.max(.01, math.sqrt((a.w-b.w)^2 + (a.n-b.n)^2))
        if a.fi ~= b.fi then d = travel.Length(id,a.index,b.index) or d end
        a[#a+1] = {other=b, length=d}
        b[#b+1] = {other=a, length=d}
    end
    -- Compare projected neighbors only once. A dungeon can have many bosses.
    for _, list in ipairs(floors) do
        table.sort(list, function(a, b) return a.w < b.w or (a.w == b.w and a.index < b.index) end)
        for i, a in ipairs(list) do
            local walking
            for j = i+1, #list do
                local b = list[j]
                if b.w - a.w > 6 then break end
                local d2 = (a.w-b.w)^2 + (a.n-b.n)^2
                -- Match the six-yard tracking tolerance. Identical samples
                -- cannot force a new projection, so require some displacement.
                if d2 > .01 and d2 <= 36 then
                    walking = walking or costs(a)
                    if walking[b] and walking[b] >= 120 then
                        a.near[#a.near+1] = b
                        b.near[#b.near+1] = a
                    end
                end
            end
        end
    end
    return points, floors
end

-- Approach B on a shortest walking path from A. Identify a nearby C whose
-- location alone would change the estimated distance by more than 40 yards.
local function candidate(b, cost)
    if not cost[b] or b.lane then return end
    local approach, step, other
    for _, link in ipairs(b) do
        local a = link.other
        if a.fi == b.fi and not a.lane and link.length > 1
           and math.abs(cost[a]-cost[b]-link.length) < .001 then
            approach, step = a, math.min(5, link.length/2)
            break
        end
    end
    if not approach then return end
    local score = step
    for _, c in ipairs(b.near) do
        if cost[c] and not c.lane then
            local delta = math.abs(cost[c]-cost[b])
            if delta > score and delta > 40 then other, score = c, delta end
        end
    end
    return approach, step, other, score
end

-- Prefer the strongest contrast on each plan. Use a normal corridor and
-- a one-yard lateral offset on plans without an ambiguous branch.
local function selectWalk(list, points, targets, entry, f)
    local best, score = nil, 0
    for index = entry and 0 or 1, #targets do
        local target = points[index == 0 and entry or targets[index]]
        local boss = f.bosses[index]
        local offset = boss and math.sqrt((target.x-boss[3])^2 + (target.y-boss[4])^2)*f.size or 0
        if offset <= 10 then -- the tracker hides distances beyond mapped terrain
            local cost = costs(target)
            for _, b in ipairs(list) do
                local a, step, c, rank = candidate(b, cost)
                if rank and rank > score then
                    best = {a=a, b=b, c=c, index=index, step=step, d=cost[b]+offset}
                    score = rank
                end
            end
        end
    end
    return best
end

local function replay(id, map, fi, walk)
    local a, b, c, d, step = walk.a, walk.b, walk.c, walk.d, walk.step
    local label = ('%s floor %d, approach %d -> %d, goal %d'):format(map.name, fi, a.index, b.index, walk.index)
    local dx, dy = a.x-b.x, a.y-b.y
    local scale = math.sqrt(dx^2 + dy^2) * map.floors[fi].size
    dx, dy = dx/scale, dy/scale
    local function check(x, y, expected, tolerance)
        local f = map.floors[fi]
        local w, n = f.west-x*f.size, f.north-y*f.size
        local actual = AzerothRouteIndoorFloors.Resolve(id, w, n, fi, '', '', travel)
        assert(actual == fi, label..' switched to floor '..tostring(actual))
        local path = assert(routing.Path(id, fi, x, y, fi, walk.index), label)
        assert(not path.transfer and not path.gap, label)
        local yards = assert(routing.Distance(id, fi, x, y, fi, walk.index), label)
        assert(math.abs(yards-expected) < (tolerance or .1),
            ('%s, expected %.2f yd, got %.2f'):format(label, expected, yards))
    end

    routing.Clear()
    travel.Reset()
    if c then
        local cold = assert(routing.Distance(id, fi, c.x, c.y, fi, walk.index), label)
        assert(math.abs(cold-d) > 40, 'ambiguous projection missing at '..label)
    end
    check(b.x+dx*step, b.y+dy*step, d+step)
    check(b.x, b.y, d)
    -- The sidestep models horizontal position error, even when a wall or
    -- drop separates the two corridors. Keep the detour below 20 yards.
    if c then check(c.x, c.y, d, 20) else check(b.x-dy, b.y+dx, d, 5) end
    check(b.x, b.y, d)
    check(b.x+dx*step, b.y+dy*step, d+step)
end

local maps, single, replays, stacked, singleStacked = 0, 0, 0, 0, 0
for id, map in pairs(AzerothRouteInteriors) do
    travel.Start(id)
    local data = AzerothRouteLoadIndoorPaths(id)
    local points, floors = graph(id, map, data)
    for fi, f in ipairs(map.floors) do
        local walk = assert(selectWalk(floors[fi], points, data.targets[fi], data.entries[fi], f), map.name)
        replay(id, map, fi, walk)
        replays = replays + 1
        if walk.c then
            stacked = stacked + 1
            if #map.floors == 1 then singleStacked = singleStacked + 1 end
        end
    end
    maps = maps + 1
    if #map.floors == 1 then single = single + 1 end
end
assert(maps == 50 and single == 24 and replays == 113)
assert(stacked >= 34 and singleStacked >= 7, 'lost ledge replay coverage')
print(('Simulated %d walks in %d maps (%d single-plan), including %d ambiguous projections.')
    :format(replays, maps, single, stacked))
