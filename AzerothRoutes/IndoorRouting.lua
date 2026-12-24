-- Reverse the walking graph once per destination. While the player moves,
-- only the closest point on the current floor and the remaining legs change.
local routing = {}
AzerothRouteIndoorRouting = routing
local active
local sqrt, max = math.sqrt, math.max

local function distance(a, b)
    return sqrt((a.w - b.w)^2 + (a.n - b.n)^2)
end

local function graph(id)
    if active and active.id == id then return active end
    local map, data = AzerothRouteInteriors[id], AzerothRouteIndoorPaths[id]
    local g = {id = id, data = data, map = map, nodes = {}, edges = {}, floors = {}}
    for i = 1, #data.nodes, 3 do
        local fi, x, y = data.nodes[i], data.nodes[i+1], data.nodes[i+2]
        local f = map.floors[fi]
        local node = {fi = fi, x = x, y = y, w = f.west - x*f.size, n = f.north - y*f.size}
        g.nodes[#g.nodes+1] = node
        local list = g.floors[fi]
        if not list then list = {}; g.floors[fi] = list end
        list[#list+1] = node
    end
    local function connect(links, kind)
        if not links then return end
        for i = 1, #links, 2 do
            local a, b = g.nodes[links[i]], g.nodes[links[i+1]]
            local cost = max(.01, distance(a,b))
            -- Only use an uncharted connection when walking won't get there.
            if kind == "gap" then cost = cost + 100000 end
            a[#a+1] = {to = b, cost = cost, kind = kind}
            b[#b+1] = {to = a, cost = cost, kind = kind}
            if not kind and a.fi == b.fi then
                local list = g.edges[a.fi]
                if not list then list = {}; g.edges[a.fi] = list end
                list[#list+1] = {a = a, b = b, cost = cost}
            end
        end
    end
    connect(data.links)
    connect(data.transfers, "transfer")
    connect(data.gaps, "gap")
    active = g
    return g
end

-- Dijkstra with a small priority queue. A shorter distance can supersede
-- an existing queue entry, so only the first pop of each node expands it.
local function targetTree(g, target)
    if g.target == target then return end
    g.target = target
    g.origin = nil
    for _, node in ipairs(g.nodes) do
        node.cost, node.next, node.visited, node.walkable = math.huge, nil, nil, false
    end
    local queue = {}
    local function push(node, cost)
        local i = #queue + 1
        while i > 1 do
            local p = math.floor(i/2)
            if queue[p].cost <= cost then break end
            queue[i], i = queue[p], p
        end
        queue[i] = {node = node, cost = cost}
    end
    local function pop()
        local first, last, i = queue[1], table.remove(queue), 1
        if #queue > 0 then
            while i*2 <= #queue do
                local j = i*2
                if queue[j+1] and queue[j+1].cost < queue[j].cost then j = j+1 end
                if queue[j].cost >= last.cost then break end
                queue[i], i = queue[j], j
            end
            queue[i] = last
        end
        return first.node
    end
    target.cost, target.walkable = 0, true
    push(target, 0)
    while #queue > 0 do
        local node = pop()
        if not node.visited then
            node.visited = true
            for _, link in ipairs(node) do
                local other, cost = link.to, node.cost + link.cost
                if cost < other.cost then
                    other.cost, other.next, other.kind = cost, node, link.kind
                    other.walkable = node.walkable and not link.kind
                    push(other, cost)
                end
            end
        end
    end
end

-- Join the nearest corridor in either direction, including half way along
-- an edge. Project only onto this floor, never onto an overlapping stair.
local function join(g, fi, x, y)
    local best, score, u, v = nil, math.huge
    for _, node in ipairs(g.floors[fi]) do
        local d = (node.x-x)^2 + (node.y-y)^2
        if d < score then best, score, u, v = node, d, node.x, node.y end
    end
    local edges = g.edges[fi]
    if edges then
        for _, e in ipairs(edges) do
            local a, b = e.a, e.b
            local dx, dy = b.x - a.x, b.y - a.y
            local length = dx*dx + dy*dy
            if length > 0 then
                local t = ((x-a.x)*dx + (y-a.y)*dy) / length
                if t > 0 and t < 1 then
                    local px, py = a.x+t*dx, a.y+t*dy
                    local d = (px-x)^2 + (py-y)^2
                    if d < score then
                        score, u, v = d, px, py
                        best = a.cost+t*e.cost < b.cost+(1-t)*e.cost and a or b
                    end
                end
            end
        end
    end
    return best, u, v, sqrt(score) * g.map.floors[fi].size
end

-- The map and the tracker use the same projection onto the graph. Cache the
-- join so turning in place never has to rescan every segment on this floor.
local function approach(id, fi, x, y, targetFloor, targetIndex)
    if not fi or not x or not y or not targetFloor or not targetIndex then return end
    local g = graph(id)
    local target = g.nodes[g.data.targets[targetFloor][targetIndex]]
    local boss = g.map.floors[targetFloor].bosses[targetIndex]
    if not target or not g.floors[fi] then return end
    targetTree(g, target)
    if g.origin ~= fi or g.x ~= x or g.y ~= y then
        g.origin, g.x, g.y = fi, x, y
        g.start, g.u, g.v, g.offset = join(g, fi, x, y)
    end
    local last = sqrt((target.x-boss[3])^2 + (target.y-boss[4])^2) * g.map.floors[targetFloor].size
    return g, boss, last
end

-- The graph's costs are horizontal yards, including between landings.
-- A gap has an artificial pathfinding penalty, and lift travel is unknown.
-- Reject both before displaying a distance. No need to allocate route legs.
function routing.Distance(id, fi, x, y, targetFloor, targetIndex)
    local g, _, last = approach(id, fi, x, y, targetFloor, targetIndex)
    if not g or not g.start or not g.start.walkable or g.offset > 10 or last > 10 then return end
    local node = g.start
    local partial = sqrt((node.x-g.u)^2 + (node.y-g.v)^2) * g.map.floors[fi].size
    return g.offset + partial + node.cost + last
end

-- Legs use floor-local coordinates. Never draw a straight line from a
-- point on one floor to a point in a different coordinate system.
function routing.Path(id, fi, x, y, targetFloor, targetIndex)
    local g, boss, last = approach(id, fi, x, y, targetFloor, targetIndex)
    if not g then return end
    local start, u, v, offset = g.start, g.u, g.v, g.offset
    local result = {}
    local leg
    local function add(floor, px, py, kind)
        if not leg or leg.floor ~= floor or leg.kind ~= kind then
            local previous = leg
            leg = {floor = floor, kind = kind}
            result[#result+1] = leg
            if previous and previous.floor ~= floor then
                previous.exit = floor
            elseif previous then
                leg[1], leg[2] = previous[#previous-1], previous[#previous]
            end
        end
        if leg[#leg-1] ~= px or leg[#leg] ~= py then
            leg[#leg+1], leg[#leg+2] = px, py
        end
        if kind == "gap" then result.gap = true end
        if kind == "transfer" then result.transfer = true end
    end
    add(fi, x, y)
    if not start or start.cost == math.huge then
        add(targetFloor, boss[3], boss[4], "gap")
        return result
    end
    add(fi, u, v, offset > 10 and "gap" or nil)
    local node, kind = start
    while node do
        add(node.fi, node.x, node.y, kind)
        node, kind = node.next, node.kind
    end
    add(targetFloor, boss[3], boss[4], last > 10 and "gap" or nil)
    return result
end

function routing.Clear()
    active = nil
end
