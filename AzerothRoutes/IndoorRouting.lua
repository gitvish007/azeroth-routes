-- Reverse the walking graph once per destination. While the player moves,
-- only the closest point on the current floor and the remaining legs change.
local routing = {}
AzerothRouteIndoorRouting = routing
local active
local travel = AzerothRouteIndoorTravel
local sqrt, max = math.sqrt, math.max
local nearbyYards = 20
routing.skullRadius = 5
routing.levelWarning = "Check level. Walkways overlap here."

local function world(map, node)
    local f = map.floors[node.fi]
    return f.west - node.x*f.size, f.north - node.y*f.size
end

local function neighbor(edge, node)
    return edge.a == node and edge.b or edge.a
end

local function close(g, fi, x, y, tx, ty)
    return ((tx-x)^2 + (ty-y)^2) * g.map.floors[fi].size^2 <= nearbyYards^2
end

local function graph(id, track, exit)
    if active and active.id == id and (active.exit == exit or (not track and not exit)) then return active end
    local map, data = AzerothRouteInteriors[id], AzerothRouteLoadIndoorPaths(id)
    -- Once the graph is linked it needs only target and stair indices. Do not
    -- retain a second copy of the node coordinates and connection lists.
    local g = {id = id, entries = data.entries, targets = data.targets, stairLanes = data.stairs,
               map = map, nodes = {}, edges = {}, floors = {}}
    for i = 1, #data.nodes, 3 do
        local fi, x, y = data.nodes[i], data.nodes[i+1], data.nodes[i+2]
        local node = {fi = fi, x = x, y = y, cost = math.huge, walkable = false}
        g.nodes[#g.nodes+1] = node
        local list = g.floors[fi]
        if not list then list = {}; g.floors[fi] = list end
        list[#list+1] = node
    end
    local function indexEdge(fi, edge)
        local list = g.edges[fi]
        if not list then list = {}; g.edges[fi] = list end
        list[#list+1] = edge
    end
    local function connect(links, kind)
        if not links then return end
        for i = 1, #links, 2 do
            local a, b = g.nodes[links[i]], g.nodes[links[i+1]]
            local aw, an = world(map, a)
            local bw, bn = world(map, b)
            local cost = max(.01, sqrt((aw-bw)^2 + (an-bn)^2))
            if travel and not kind and a.fi ~= b.fi then
                cost = travel.Length(id,links[i],links[i+1]) or cost
            end
            -- Only use an uncharted connection when walking won't get there.
            if kind == "gap" then cost = cost + 100000 end
            -- Both directions and the floor projection share the same edge.
            local edge = {a = a, b = b, cost = cost, kind = kind}
            a[#a+1], b[#b+1] = edge, edge
            if not kind then
                indexEdge(a.fi, edge)
                if b.fi ~= a.fi then indexEdge(b.fi, edge) end
            end
        end
    end
    -- Extend just the active return route. Keep the original entrance,
    -- boss targets and generated node numbers intact. Adding the bends
    -- as walkable links lets the player join midway along an exit tunnel.
    if exit then
        local fi, last = exit.floor, exit.anchor
        local f, list = map.floors[fi], g.floors[fi]
        if not list or not g.nodes[last] or g.nodes[last].fi ~= fi then return end
        -- The loader returns fresh scratch arrays. Split a corridor at
        -- its exit so approaching from either end uses the nearer half.
        local links = data.links
        if exit.through then
            for i = 1, #links, 2 do
                local a, b = links[i], links[i+1]
                if (a == last and b == exit.through) or (b == last and a == exit.through) then
                    table.remove(links, i+1)
                    table.remove(links, i)
                    break
                end
            end
        end
        for i = 1, #exit, 2 do
            local node = {fi=fi, x=(f.west-exit[i+1])/f.size, y=(f.north-exit[i])/f.size, cost=math.huge}
            g.nodes[#g.nodes+1], list[#list+1] = node, node
            links[#links+1], links[#links+2] = last, #g.nodes
            last = #g.nodes
        end
        if exit.through then links[#links+1], links[#links+2] = last, exit.through end
        g.exit, g.exitNode = exit, g.nodes[last]
    end
    connect(data.links)
    connect(data.transfers, "transfer")
    connect(data.gaps, "gap")
    -- An unrelated distance lookup must not evict the visible route.
    if exit or track or not active or not active.last then active = g end
    return g
end

-- Dijkstra with a small priority queue. A shorter distance can supersede
-- an existing queue entry, so only the first pop of each node expands it.
local function targetTree(g, target, levels)
    if g.target == target and g.levelData == levels then return end
    g.target, g.levelData, g.levels, g.overlap = target, levels, nil, nil
    if levels then
        g.levels = {}
        for entry in levels:gmatch("%-?%d+") do
            local i = tonumber(entry)
            local node = g.nodes[math.abs(i)]
            g.levels[node] = i > 0 and "Boss above" or "Boss below"
            if node.fi == target.fi and close(g, node.fi, node.x, node.y, target.x, target.y) then
                g.overlap = true
            end
        end
    end
    g.origin = nil
    for _, node in ipairs(g.nodes) do
        node.cost, node.next, node.visited, node.walkable = math.huge, nil, nil, false
    end
    -- Keep the cost at insertion alongside each node, without allocating
    -- a new table for every push when a different boss is hovered.
    local queue, costs, size = {}, {}, 0
    local function push(node, cost)
        size = size + 1
        local i = size
        while i > 1 do
            local p = math.floor(i/2)
            if costs[p] <= cost then break end
            queue[i], costs[i], i = queue[p], costs[p], p
        end
        queue[i], costs[i] = node, cost
    end
    local function pop()
        local first, last, cost, i = queue[1], queue[size], costs[size], 1
        queue[size], costs[size] = nil, nil
        size = size - 1
        if size > 0 then
            while i*2 <= size do
                local j = i*2
                if costs[j+1] and costs[j+1] < costs[j] then j = j+1 end
                if costs[j] >= cost then break end
                queue[i], costs[i], i = queue[j], costs[j], j
            end
            queue[i], costs[i] = last, cost
        end
        return first
    end
    target.cost, target.walkable = 0, true
    push(target, 0)
    while size > 0 do
        local node = pop()
        if not node.visited then
            node.visited = true
            for _, link in ipairs(node) do
                local other, cost = neighbor(link, node), node.cost + link.cost
                if cost < other.cost then
                    other.cost, other.next, other.kind = cost, node, link.kind
                    other.walkable = node.walkable and not link.kind
                    push(other, cost)
                end
            end
        end
    end
end

-- Parallel ledges can be a yard apart on the plan but hundreds of walking
-- yards apart. Around the last projection, allow travel in BOTH directions
-- and through nearby forks. Use physical edges, never remaining boss cost.
local tolerance = 6
local function reachable(g, fi, x, y)
    local last = g.last
    if not last or fi ~= last.fi then return end
    local moved = sqrt((x-last.x)^2 + (y-last.y)^2) * g.map.floors[fi].size
    if moved > 15 then return end -- teleport, checkpoint or missed samples
    local budget = 2*moved + 4 -- bends and projection noise, in yards
    local reach, queue = {}, {}
    local function visit(node, d)
        if d <= budget and (not reach[node] or d < reach[node]) then
            reach[node] = d
            queue[#queue+1] = node
        end
    end
    local prior = last.edge
    if prior then
        visit(prior.a, last.t * prior.cost)
        visit(prior.b, (1-last.t) * prior.cost)
    else
        visit(last.node, 0)
    end
    -- Only flood the small local neighborhood. A lift or an uncharted
    -- break invalidates the walking assumption, even if its ends overlap.
    for _, node in ipairs(queue) do
        for _, link in ipairs(node) do
            if link.kind then return end
            local other = neighbor(link, node)
            if other.fi == fi then visit(other, reach[node] + link.cost) end
        end
    end
    return function(node, edge, t)
        if not edge then return reach[node] end
        return (edge == prior and math.abs(t-last.t) * edge.cost <= budget)
            or (reach[edge.a] and reach[edge.a] + t * edge.cost <= budget)
            or (reach[edge.b] and reach[edge.b] + (1-t) * edge.cost <= budget)
    end
end

-- A stair spans two plans with different scales. Only follow it after
-- approaching its landing along a connected corridor, and only while
-- the route actually leads to the other end. Never acquire stairs from
-- an isolated position on a stacked floor.
local function projection(g, fi, x, y, a, b, accept)
    local ax, ay, bx, by = a.x, a.y, b.x, b.y
    if a.fi ~= b.fi then
        if not accept or g.target.fi == fi then return end
        local f = g.map.floors[fi]
        if a.fi == fi and a.next == b then
            local w, n = world(g.map, b)
            bx, by = (f.west-w)/f.size, (f.north-n)/f.size
        elseif b.fi == fi and b.next == a then
            local w, n = world(g.map, a)
            ax, ay = (f.west-w)/f.size, (f.north-n)/f.size
        else return end
    end
    local dx, dy = bx-ax, by-ay
    local length = dx*dx + dy*dy
    if length == 0 then return end
    local t = ((x-ax)*dx + (y-ay)*dy) / length
    -- The far landing isn't in this floor's node list. Keep matching
    -- it until the room changes, even if the player steps just past it.
    if a.fi ~= b.fi then t = max(0, math.min(1, t))
    elseif t <= 0 or t >= 1 then return end
    return t, ax+t*dx, ay+t*dy
end

-- The next bend can be much farther away than the last one. Use the
-- closer endpoint for height even when we are walking away from it.
local function corridorLevel(g, node, edge, t)
    if not g.levels then return end
    if edge then node = t < .5 and edge.a or edge.b end
    return g.levels[node]
end

local function joinLimit(g, node, edge, t)
    -- The upper corridor through the Great Ossuary runs almost 12 yards
    -- to one side of the skull. Only extend an already matched approach.
    if g.levels and (g.levels[node] or corridorLevel(g, node, edge, t)) then
        return g.last and g.last.confirmed == g.target and 14 or 10
    end
    return tolerance
end

local function offRoute(g)
    return g.offset > 10 and not g.linked
end

-- Project onto a corridor, including halfway along long edges. If the
-- local match drifts off course, reacquire from the entire current floor.
local function join(g, fi, x, y, accept)
    local best, score, u, v, edge, fraction = nil, math.huge
    for _, node in ipairs(g.floors[fi]) do
        local d = (node.x-x)^2 + (node.y-y)^2
        if d < score and (not accept or accept(node)) then best, score, u, v = node, d, node.x, node.y end
    end
    local edges = g.edges[fi]
    if edges then
        for _, e in ipairs(edges) do
            local a, b = e.a, e.b
            local t, px, py = projection(g, fi, x, y, a, b, accept)
            if t then
                local d = (px-x)^2 + (py-y)^2
                if d < score and (not accept or accept(nil, e, t)) then
                    score, u, v = d, px, py
                    edge, fraction = e, t
                    best = a.cost+t*e.cost < b.cost+(1-t)*e.cost and a or b
                end
            end
        end
    end
    local offset = sqrt(score) * g.map.floors[fi].size
    if accept and (offset > joinLimit(g, best, edge, fraction)
       or (offset > 10 and not AzerothRouteIndoorFloors.ClearBearing(g.id, fi, x, y, u, v))) then
        return join(g, fi, x, y)
    end
    return best, u, v, offset, edge, fraction, accept ~= nil
end

function routing.AtGatehouse(id, fi, west, north)
    return id == 532 and (fi == 1 or fi == 2) and west >= -1987 and west <= -1956
        and north >= -11036.1 and north <= -10984
end

-- The wide Gatehouse staircase overlaps the servants' corridor below.
-- Acquire it at either landing, then keep the crossing through a room
-- change. A lone position halfway along the overlap is ambiguous.
local function gatehouse(g, fi, x, y)
    local f = g.map.floors[fi]
    local w, n = f.west-x*f.size, f.north-y*f.size
    if not routing.AtGatehouse(g.id, fi, w, n) then return end
    local last = g.last
    local continued
    if last and last.stairs then
        local lastW, lastN = world(g.map, last)
        continued = (w-lastW)^2 + (n-lastN)^2 <= 15^2
    end
    if not continued and not (fi == 1 and n <= -11030 or fi == 2 and n >= -10994) then return end
    local score, landing
    for i = 1, #g.stairLanes, 2 do
        local a, b = g.nodes[g.stairLanes[i]], g.nodes[g.stairLanes[i+1]]
        local aw, an = world(g.map, a)
        local bw, bn = world(g.map, b)
        local t = max(0, math.min(1, (n-an)/(bn-an)))
        local d = math.abs(w-(aw+t*(bw-aw)))
        local dest = a.cost > b.cost and b or a
        -- The arches are seven yards apart. Keep the same arch when
        -- two lanes converge instead of swapping halfway up the stairs.
        if continued and last.node == dest then d = d - 7 end
        if not score or d < score then score, landing = d, dest end
    end
    local lw, ln = world(g.map, landing)
    if (landing.fi == 2 and n > ln + .05) or (landing.fi == 1 and n < ln - .05) then return end
    -- Draw only toward the far landing, in the scale of the displayed plan.
    -- The remaining climb is walking distance, not an unmapped join.
    g.start, g.u, g.v = landing, (f.west-lw)/f.size, (f.north-ln)/f.size
    g.offset, g.edge, g.t, g.linked = 0, nil, nil, continued
    g.stairDistance = sqrt((lw-w)^2 + (ln-n)^2)
    return true
end

-- Use the remaining bends in world coordinates. Never draw a line from
-- the player to the other end of a curved passage through a wall.
local function crossing(g, fi, x, y)
    if not travel then return end
    local floor = g.map.floors[fi]
    local w,n = floor.west-x*floor.size, floor.north-y*floor.size
    local lane, dest, remaining = travel.Toward(g.id,w,n,g.nodes,g.target.fi)
    if not lane then return end
    local points = lane.points
    local forward = dest.fi == lane.fb
    local i = forward and lane.segment+3 or lane.segment
    local stop, step = forward and #points-2 or 1, forward and 3 or -3
    -- Aim beyond an imminent corner so a tiny position error cannot
    -- flick the arrow backwards at that corner.
    local aim = i
    while aim ~= stop and (points[aim]-w)^2+(points[aim+1]-n)^2 < 2^2 do aim = aim+step end
    g.east, g.south = w-points[aim], n-points[aim+1]
    g.lane,g.first,g.stop,g.step = points,i,stop,step
    g.start,g.u,g.v,g.walk = dest,x,y,remaining
    g.offset,g.edge,g.t,g.linked = 0,nil,nil,false
    return true
end

-- Only a displayed path or the active tracker advances the match.
-- Hovering another boss cannot change the player's corridor.
local function project(g, fi, x, y, track)
    if g.origin ~= fi or g.x ~= x or g.y ~= y then
        g.origin, g.x, g.y = fi, x, y
        g.stairDistance,g.lane,g.walk,g.east,g.south = nil,nil,nil,nil,nil
        if not (g.stairLanes and fi <= 2 and gatehouse(g, fi, x, y))
           and not crossing(g,fi,x,y) then
            g.start, g.u, g.v, g.offset, g.edge, g.t, g.linked = join(g, fi, x, y, reachable(g, fi, x, y))
        end
    end
    if track then
        -- Trust a detour on an overlapping ledge if we followed it in
        -- from outside the boss's vicinity without losing the corridor.
        local confirmed = g.linked and g.last and g.last.confirmed
        if fi == g.target.fi and not close(g, fi, x, y, g.target.x, g.target.y) then
            confirmed = g.target
        end
        local limit = joinLimit(g, g.start, g.edge, g.t)
        g.last = g.offset <= limit and g.start and g.start.cost < math.huge and
            {fi = fi, x = x, y = y, node = g.start, edge = g.edge, t = g.t, confirmed = confirmed} or nil
        if g.last and g.stairDistance then g.last.stairs = true end
    end
end

-- The map and the tracker use the same projection onto the graph. Cache the
-- join so turning in place never has to rescan every segment on this floor.
local function approach(id, fi, x, y, targetFloor, targetIndex, track, trail, exit)
    if not fi or not x or not y or not targetFloor or not targetIndex then return end
    local g = graph(id, track, exit)
    if not g then return end
    local floor = g.map.floors[targetFloor]
    if not floor or not g.floors[fi] then return end
    -- Index zero is the portal. Every physical entrance already has a
    -- graph node, including the distinct portals of multi-wing instances.
    local target, tx, ty, levels
    if exit then
        target = g.exitNode
        tx, ty = target.x, target.y
    elseif targetIndex == 0 then
        if not floor.entry then return end
        target = g.nodes[g.entries[targetFloor]]
        tx, ty = floor.entry[1], floor.entry[2]
    else
        local boss = floor.bosses[targetIndex]
        if not boss then return end
        target = g.nodes[g.targets[targetFloor][targetIndex]]
        tx, ty = boss[3], boss[4]
        levels = boss.levels
    end
    if not target then return end
    targetTree(g, target, levels)
    -- Replay the last few steps once when opening the map mid-corridor.
    if track and not g.started then
        g.started = true
        if trail and trail.floor == fi then
            local here = g.map.floors[fi]
            for _, point in ipairs(trail) do
                project(g, fi, (here.west-point[1])/here.size, (here.north-point[2])/here.size, true)
            end
        end
    end
    project(g, fi, x, y, track)
    if targetIndex == 0 and (not g.start or g.start.cost == math.huge) then return end
    local last = sqrt((target.x-tx)^2 + (target.y-ty)^2) * floor.size
    return g, last, tx, ty
end

-- The client has no altitude. On a shared plan require a continuous
-- approach from outside the overlap before trusting a corridor's height.
-- A lone point directly over the skull is equally plausible downstairs.
local function levelCue(g, last, tx, ty, inRange, targetIndex)
    local node, fi = g.start, g.origin
    if targetIndex == 0 or g.lane or g.stairDistance then return end
    local f, dest = g.map.floors[fi], g.map.floors[g.target.fi]
    local w, n = f.west-g.x*f.size, f.north-g.y*f.size
    local dx, dy = w-(dest.west-tx*dest.size), n-(dest.north-ty*dest.size)
    if dx*dx+dy*dy > nearbyYards^2 then return end
    local level = corridorLevel(g, node, g.edge, g.t)
    -- Remote wings can share coordinates even across a lift or portal.
    -- Floor numbers alone don't tell us which one is higher.
    if g.target.fi ~= fi and dx*dx+dy*dy <= routing.skullRadius^2 then
        if not node or node.fi ~= fi or offRoute(g) or not level then return "Boss on another floor" end
        -- Keep the upcoming corner for known walks. A transfer has no
        -- measured distance or walking bearing through the gap.
        if not node.walkable or last > 10 or node.cost < 40 then return level end
    end
    if not g.levels or not node or node.fi ~= fi or not node.walkable
       or offRoute(g) or last > 10 then return end
    local confirmed = g.last and g.last.confirmed == g.target and g.linked
    if not level or node.cost < 40 then
        -- A fresh projection can land right on the boss node even when
        -- we are standing on the walkway above it. Don't claim arrival.
        if g.overlap and fi == g.target.fi and dx*dx+dy*dy <= routing.skullRadius^2
           and (inRange == false or (inRange == nil and not confirmed)) then return "Check level" end
        return
    end
    -- A living target within interaction range can contradict the inferred
    -- ledge. Offer a short bearing without rewriting the corridor history.
    if inRange and fi == g.target.fi and AzerothRouteIndoorFloors.ClearBearing(g.id, fi, g.x, g.y, tx, ty) then
        return nil, nil, nil, sqrt(dx*dx+dy*dy)
    end
    if fi == g.target.fi and not confirmed then
        return "Check level"
    end
    -- Steer along the route past the skull, skipping imminent corners.
    while node do
        local u, v = world(g.map, node)
        if (w-u)^2+(n-v)^2 >= 2^2 then return level, w-u, n-v end
        node = node.next
    end
end

-- The graph's costs are horizontal yards, including between landings.
-- A gap has an artificial pathfinding penalty, and lift travel is unknown.
-- Reject both before displaying a distance. No need to allocate route legs.
function routing.Distance(id, fi, x, y, targetFloor, targetIndex, trail, inRange, exit)
    local g, last, tx, ty = approach(id, fi, x, y, targetFloor, targetIndex, trail ~= nil, trail, exit)
    if not g then return end
    local level, dx, dy, direct = levelCue(g, last, tx, ty, inRange, targetIndex)
    if not g.start or not g.start.walkable or offRoute(g) or last > 10 then
        return nil, nil, nil, nil, level
    end
    local node = g.start
    local partial = g.edge and (node == g.edge.a and g.t or 1-g.t) * g.edge.cost or 0
    if direct then return direct end
    -- Follow turns in the exit tunnel even when the door and the player
    -- are on the same floor. Skip corners within a couple of steps.
    if exit and not g.stairDistance and not g.lane then
        local aim, scale = node, g.map.floors[fi].size
        while aim and aim.fi == fi do
            dx, dy = (aim.x-x)*scale, (aim.y-y)*scale
            if dx*dx+dy*dy >= 4 or not aim.next then break end
            aim = aim.next
        end
    end
    return g.offset + (g.stairDistance or g.walk or partial) + node.cost + last,
           g.stairDistance and node.fi, g.east or dx, g.south or dy, level
end

-- Without altitude, a cold or lost match can put the player on another
-- ledge right beside a boss. An amber bearing is only a display hint.
-- Never change the graph, walking distance or match for the next step.
local function needsBearing(g, fi, x, y, tx, ty)
    local node = g.start
    if not node or not node.walkable or node.cost <= 6 * nearbyYards
       or (g.last and g.last.confirmed == g.target) or not close(g, fi, x, y, tx, ty) then
        return false
    end
    while node do
        if node.fi ~= fi then return false end
        node = node.next
    end
    return AzerothRouteIndoorFloors.ClearBearing(g.id, fi, x, y, tx, ty)
end

-- Legs use floor-local coordinates. Never draw a straight line from a
-- point on one floor to a point in a different coordinate system.
function routing.Path(id, fi, x, y, targetFloor, targetIndex, trail, inRange, exit)
    local g, last, tx, ty = approach(id, fi, x, y, targetFloor, targetIndex, true, trail, exit)
    if not g then
        if active and active.id == id then active.last, active.origin, active.started = nil, nil, nil end
        return
    end
    local start, u, v, offset = g.start, g.u, g.v, g.offset
    local level, _, _, direct = levelCue(g, last, tx, ty, inRange, targetIndex)
    if direct or (not g.lane and targetIndex ~= 0 and fi == targetFloor and offset <= 10 and last <= 10
       and needsBearing(g, fi, x, y, tx, ty)) then
        return {nearby = true, level = level, {floor = fi, kind = "nearby", x, y, tx, ty}}
    end
    local result = {stairs = g.stairDistance and start.fi, level = level}
    local leg
    local function add(floor, px, py, kind)
        if not leg or leg.floor ~= floor or leg.kind ~= kind then
            local previous = leg
            leg = {floor = floor, kind = kind}
            result[#result+1] = leg
            if previous and previous.floor ~= floor then
                previous.exit, previous.exitKind = floor, kind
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
        add(targetFloor, tx, ty, "gap")
        return result
    end
    add(fi, u, v, offRoute(g) and "gap" or nil)
    if g.lane then
        local f = g.map.floors[fi]
        result.crossing = start.fi
        for i=g.first,g.stop,g.step do
            add(fi,(f.west-g.lane[i])/f.size,(f.north-g.lane[i+1])/f.size)
        end
    end
    local node, kind = start
    while node do
        add(node.fi, node.x, node.y, kind)
        node, kind = node.next, node.kind
    end
    add(targetFloor, tx, ty, last > 10 and "gap" or nil)
    return result
end

function routing.Clear()
    active = nil
end
