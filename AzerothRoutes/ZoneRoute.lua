-- Shortest open path from the player's zone entry through the pending discoveries.
-- All coordinates use continent percentages. Only the caller decides which other
-- zones are reachable. Their distances break ties, never extend the path cost.
AzerothRouteZoneRoute = {}
local planner = AzerothRouteZoneRoute
local tolerance, rounds = 1e-6, 80

-- Save the best candidate per endpoint within a millionth of a yard of the
-- true minimum. Comparing to the minimum avoids drift through successive ties.
local function offer(state, work)
    local path, distance, n = work.path, work.distance, work.n
    local cost = 0
    for i = 1, n do cost = cost + distance[path[i-1]][path[i]] end
    local last = path[n]
    local old = work.candidates[last]
    if cost > work.minimum + tolerance or (old and cost >= old.cost) then return end
    work.minimum = math.min(cost, work.minimum)
    local order = {}
    for i = 1, n do order[i] = work.stops[path[i]] end
    work.candidates[last] = {cost = cost, order = order}
    local winner
    for i = 1, n do
        local candidate = work.candidates[i]
        if candidate and candidate.cost <= work.minimum + tolerance
           and (not winner or work.exit[i] < work.exit[winner]
                or (work.exit[i] == work.exit[winner] and candidate.cost < work.candidates[winner].cost)) then
            winner = i
        end
    end
    local best = work.candidates[winner]
    state.cost, state.order, state.exitCost = best.cost, best.order, work.exit[winner]
end

-- A usable provisional route and an upper bound. Try different first stops
-- and one pass of 2-opt reversals per seed. The exact search can improve it.
local function seed(state, work, first)
    local path, d, n = work.path, work.distance, work.n
    local used = {}
    for i = 1, n do
        local row, nextStop = d[path[i-1]], first
        if not nextStop then
            for j = 1, n do
                if not used[j] and (not nextStop or row[j] < row[nextStop]) then nextStop = j end
            end
        end
        path[i], used[nextStop], first = nextStop, true, nil
    end
    for i = 1, n-1 do
        for j = i+1, n do
            local a, b, c, e = path[i-1], path[i], path[j], path[j+1]
            if d[a][b] + d[c][e] > d[a][c] + d[b][e] + tolerance then
                local left, right = i, j
                while left < right do
                    path[left], path[right] = path[right], path[left]
                    left, right = left+1, right-1
                end
            end
        end
    end
    offer(state, work)
end

-- Every completion must enter the remaining vertices, span them, then
-- connect to a dummy finish. Prim's minimum spanning tree plus cheapest
-- independent entry and finish edges is therefore a lower bound. Scratch
-- arrays are reused across all branches, without allocating a tree per node.
local function lowerBound(work, from, degree)
    local edges, free, key, parent = work.edges, work.free, work.key, work.parent
    local k, entry, finish, start, last = 0, math.huge, math.huge
    for v = 1, work.n do
        if not work.used[v] then
            k = k+1
            free[k], key[v] = v, math.huge
            if edges[from][v] < entry then entry, start = edges[from][v], v end
            if work.price[v] < finish then finish, last = work.price[v], v end
            if degree then degree[v] = -2 end
        end
    end
    if degree then
        degree[start] = degree[start]+1
        degree[last] = degree[last]+1
    end
    local root = free[k]
    for i = k-1, 1, -1 do
        local row, minimum, index = edges[root], math.huge
        for j = 1, i do
            local v = free[j]
            if row[v] < key[v] then key[v], parent[v] = row[v], root end
            if key[v] < minimum then minimum, index = key[v], j end
        end
        finish = finish + minimum
        root, free[index] = free[index], free[i]
        if degree then
            degree[root] = degree[root]+1
            degree[parent[root]] = degree[parent[root]]+1
        end
    end
    return entry, finish
end

-- Held-Karp vertex prices strengthen the bound. With a zero-cost dummy
-- finish every stop has degree two in any valid route, so adding each
-- vertex's price to every incident edge shifts ALL route costs equally.
local function reweight(work)
    local bias, price = 0, work.price
    for i = 0, work.n do
        local row, d = work.edges[i], work.distance[i]
        for j = 1, work.n do row[j] = d[j] + price[i] + price[j] end
        bias = bias + 2*price[i]
    end
    work.bias = bias
end

local function improveBound(work)
    reweight(work)
    local degree, price = work.degree, work.price
    local entry, tree = lowerBound(work, 0, degree)
    local bound, norm = entry + tree - work.bias, 0
    if bound > work.bestBound then
        work.bestBound = bound
        for i = 1, work.n do work.bestPrice[i] = price[i] end
    end
    for i = 1, work.n do norm = norm + degree[i]*degree[i] end
    work.round = work.round+1
    if norm == 0 or bound >= work.minimum - tolerance then work.round = rounds end
    if work.round < rounds then
        local step = (work.minimum - bound) / norm * (1.5 * (1-work.round/rounds) + 0.05)
        for i = 1, work.n do price[i] = price[i] + step * degree[i] end
    end
end

local function beginSearch(work)
    work.price = work.bestPrice
    reweight(work)
    work.depth = 0
    for i = 0, work.n do
        local row, choices = work.edges[i], {}
        for j = 1, work.n do choices[j] = j end
        table.sort(choices, function(a, b)
            return row[a] < row[b] or (row[a] == row[b] and a < b)
        end)
        work.choices[i] = choices
    end
end

-- One branch-and-bound step. The stack stores only the current prefix and
-- a cursor per depth. Even a difficult zone takes bounded space across frames.
local function search(state, work)
    local depth, path = work.depth, work.path
    local from = path[depth]
    if depth == work.n then
        offer(state, work)
    else
        if not work.cursor[depth] then
            local _, tree = lowerBound(work, from)
            work.base[depth] = work.cost[depth] + tree - work.bias
            work.cursor[depth] = 1
        end
        -- The spanning tree is valid for every child. Substituting the
        -- chosen entry edge lets us prune all later, costlier siblings.
        local choices, row = work.choices[from], work.edges[from]
        local limit = work.minimum + tolerance
        if state.exitCost == work.minExit then limit = work.minimum - 1e-9 end
        for j = work.cursor[depth], work.n do
            local v = choices[j]
            if work.base[depth] + row[v] > limit then break end
            if not work.used[v] then
                work.cursor[depth] = j+1
                work.depth, path[depth+1], work.used[v] = depth+1, v, true
                work.cost[depth+1] = work.cost[depth] + row[v]
                return
            end
        end
    end
    if depth == 0 then
        state.complete, state.work = true, nil
    else
        work.cursor[depth], work.used[from], work.depth = nil, nil, depth-1
    end
end

function planner.New(map, stops, localPending, externalPending, startX, startY)
    local n = #localPending
    if n == 0 then return {order = {}, cost = 0, exitCost = 0, complete = true} end
    local work = {
        n = n, stops = {}, path = {[0] = 0, [n+1] = n+1}, candidates = {}, minimum = math.huge,
        distance = {}, exit = {}, minExit = math.huge, edges = {}, used = {},
        free = {}, key = {}, parent = {}, degree = {}, price = {}, bestPrice = {[0] = 0},
        seed = 1, round = 0, bestBound = -math.huge,
        choices = {}, cursor = {}, base = {}, cost = {[0] = 0},
    }
    for i = 1, n do work.stops[i] = localPending[i] end
    table.sort(work.stops)
    local width, height = map.width/100, map.height/100
    local x, y = {[0] = startX * width}, {[0] = startY * height}
    for i = 1, n do
        local point = stops[work.stops[i]]
        x[i], y[i] = point[7] * width, point[8] * height
    end
    for i = 0, n do
        local row = {[n+1] = 0} -- free finish
        for j = 1, n do
            local dx, dy = x[i]-x[j], y[i]-y[j]
            row[j] = math.sqrt(dx*dx + dy*dy)
        end
        work.distance[i], work.edges[i], work.price[i] = row, {}, 0
        if i > 0 then
            local nearest = math.huge
            for _, number in ipairs(externalPending) do
                local point = stops[number]
                local dx, dy = x[i] - point[7]*width, y[i] - point[8]*height
                local squared = dx*dx + dy*dy
                if squared < nearest then nearest = squared end
            end
            work.exit[i] = nearest == math.huge and 0 or math.sqrt(nearest)
            work.minExit = math.min(work.minExit, work.exit[i])
        end
    end
    local state = {work = work, complete = false}
    seed(state, work)
    if n == 1 then state.complete, state.work = true, nil end
    return state
end

-- Call once per frame with a fixed budget. A unit runs a seed, a bound
-- refinement, search setup, or four small steps of the explicit stack.
function planner.Step(state, budget)
    local work = state.work
    for i = 1, budget do
        if state.complete then break end
        if work.depth then
            for j = 1, 4 do
                search(state, work)
                if state.complete then break end
            end
        elseif work.seed <= work.n then
            seed(state, work, work.seed)
            work.seed = work.seed+1
        elseif work.round < rounds then
            improveBound(work)
        else
            beginSearch(work)
        end
    end
    return state.complete
end
