-- Recover the translation from relative movement to a position on the
-- map. Search all floors unless a room identified one. The selected
-- destination is deliberately not an input.
local recovery = {}
AzerothRouteIndoorRecovery = recovery
local floors = AzerothRouteIndoorFloors
local sqrt, floor, ceil, abs = math.sqrt, math.floor, math.ceil, math.abs

function recovery.New(id, fi, west, north, radius)
    local map = AzerothRouteInteriors[id]
    if not map or (fi and not map.floors[fi]) then return end
    local s = {id=id, fi=fi, w=0, n=0, pending=0, trail={}, samples=0}
    recovery.Narrow(s, west, north, radius)
    return s
end

-- Express a proximity observation as a bound on the unknown origin. Never
-- place the player on a boss or let a distant sighting override a prior.
function recovery.Narrow(s, w, n, radius)
    if not s or not w or not n or not radius or radius <= 0 then return end
    local x, y = w-s.w, n-s.n
    if s.radius and (radius >= s.radius
       or (x-s.x)^2 + (y-s.y)^2 > (s.radius+radius)^2) then return end
    s.x, s.y, s.radius, s.observed = x, y, radius, s.samples
end

-- Only build this index when there is an actual bend to compare. Index
-- same-floor walking edges in yards, excluding gaps, transfers and stairs
-- between plans. A 10-yard cell contains every edge within five yards.
local function index(s)
    local data = AzerothRouteLoadIndoorPaths(s.id)
    local plans = AzerothRouteInteriors[s.id].floors
    local nodes, grids, edges = data.nodes, {}, {}
    for i = 1, #data.links, 2 do
        local a, b = data.links[i]*3, data.links[i+1]*3
        local fi = nodes[a-2]
        if (not s.fi or s.fi == fi) and nodes[b-2] == fi then
            local f = plans[fi]
            local grid = grids[fi]
            if not grid then grid = {}; grids[fi] = grid end
            local x, y = f.west-f.size*nodes[a-1], f.north-f.size*nodes[a]
            local u, v = f.west-f.size*nodes[b-1], f.north-f.size*nodes[b]
            local dx, dy = u-x, v-y
            local length2 = dx*dx + dy*dy
            if length2 > 0 then
                local e = {x=x, y=y, dx=dx, dy=dy, inv=1/length2,
                           steps=ceil(sqrt(length2)/2), fi=fi, grid=grid}
                edges[#edges+1] = e
                if x > u then x, u = u, x end
                if y > v then y, v = v, y end
                for row = floor((y-5)/10), floor((v+5)/10) do
                    for k = row*4096 + floor((x-5)/10), row*4096 + floor((u+5)/10) do
                        local cell = grid[k]
                        if not cell then cell = {}; grid[k] = cell end
                        cell[#cell+1] = e
                    end
                end
            end
        end
    end
    s.edges = edges
end

local function error2(grid, x, y)
    local cell = grid[floor(y/10)*4096 + floor(x/10)]
    if not cell then return end
    local best = 25
    for i = 1, #cell do
        local e = cell[i]
        local u, v = x-e.x, y-e.y
        local t = (u*e.dx + v*e.dy)*e.inv
        if t > 1 then t = 1 elseif t < 0 then t = 0 end
        u, v = u-t*e.dx, v-t*e.dy
        local d = u*u + v*v
        if d < best then best = d end
    end
    if best < 25 then return best end
end

-- Require travel in two dimensions. A long corridor, a reversal, or many
-- tiny steps in place cannot distinguish two locations along a straight.
local function shape(trail, last)
    local far, corner, span, width, direct = nil, nil, 0, 0, 0
    for i = 1, #trail do
        local p = trail[i]
        if p.measured then direct = direct+1 end
        local d = (p.w-last.w)^2 + (p.n-last.n)^2
        if d > span then far, span = p, d end
    end
    local estimated = direct < #trail*.65
    if span < (estimated and 36^2 or 24^2) then return end
    for i = 1, #trail do
        local p = trail[i]
        local d = abs((p.w-last.w)*(far.n-last.n) - (p.n-last.n)*(far.w-last.w))
        if d > width then corner, width = p, d end
    end
    if width >= sqrt(span)*(estimated and 13 or 8) then return far, corner end
end

local function score(s, grid, x, y, far, corner)
    if s.radius and (x-s.x)^2 + (y-s.y)^2 > (s.radius+1)^2 then return end
    local trail = s.trail
    if not grid[floor((y+far.n)/10)*4096 + floor((x+far.w)/10)]
       or not grid[floor((y+corner.n)/10)*4096 + floor((x+corner.w)/10)] then return end
    local total = 0
    for i = 1, #trail-1 do
        local p = trail[i]
        local d = error2(grid, x+p.w, y+p.n)
        if not d then return end
        total = total + d
        if total > #trail*2^2 then return end
    end
    return total/#trail
end

local function match(s, last, far, corner)
    if not s.edges then index(s) end
    local best, x, y, fi, left, right, top, bottom = 1.4^2
    -- Try translations along every edge including points between nodes.
    -- Accept a tight fit (under 1.4 yards RMS) only if all plausible fits
    -- (up to 2 yards RMS) share a floor and an eight-yard envelope.
    for _, e in ipairs(s.edges) do
        for j = 0, e.steps do
            local t = j/e.steps
            local u, v = e.x+t*e.dx-last.w, e.y+t*e.dy-last.n
            local d = score(s, e.grid, u, v, far, corner)
            if d then
                if not fi then fi, left, right, top, bottom = e.fi, u, u, v, v end
                if u < left then left = u elseif u > right then right = u end
                if v < bottom then bottom = v elseif v > top then top = v end
                if e.fi ~= fi or (right-left)^2 + (top-bottom)^2 > 8^2 then return end
                if d < best then best, x, y = d, u, v end
            end
        end
    end
    if not x then return end
    for _, p in ipairs(s.trail) do
        if not floors.Walkable(s.id, fi, x+p.w, y+p.n) then return end
    end
    return x, y, fi
end

-- Resample by distance rather than by frame rate. Keep at most 105 yards
-- and compare every nine yards. A new estimate must survive a later walk.
function recovery.Step(s, dw, dn, measured)
    if not s then return end
    local length = sqrt(dw*dw + dn*dn)
    if length == 0 then return end
    if length > 15 then
        s.trail, s.pending, s.radius, s.bestX, s.estimated = {}, 0, nil, nil, nil
        return
    end
    s.w, s.n = s.w+dw, s.n+dn
    s.pending = s.pending+length
    if not measured then s.estimated = true end
    while s.pending >= 3 do
        s.pending = s.pending-3
        local trail = s.trail
        local p = #trail >= 36 and table.remove(trail, 1) or {}
        p.w, p.n = s.w-dw*s.pending/length, s.n-dn*s.pending/length
        p.measured = measured and not s.estimated
        trail[#trail+1] = p
        s.samples, s.estimated = s.samples+1, nil
        if s.samples % 3 == 0 and s.pending < 9 then
            if s.radius and s.samples-s.observed >= 36 then s.radius = nil end
            local far, corner = shape(trail, p)
            local x, y, fi
            if far then x, y, fi = match(s, p, far, corner) end
            if x and s.bestX and s.bestFloor == fi and (x-s.bestX)^2+(y-s.bestY)^2 <= 3^2 then
                s.hits = s.hits+1
                if s.hits >= 3 and floors.Walkable(s.id, fi, x+s.w, y+s.n) then
                    return x+s.w, y+s.n, fi
                end
            else
                s.hits = 1
            end
            s.bestX, s.bestY, s.bestFloor = x, y, fi
        end
    end
end
