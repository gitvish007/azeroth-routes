-- Open walks from a zone entry. Only the distance covered inside the
-- zone counts toward the optimum. Exit proximity breaks equal costs.
local root = "AzerothRoutes/"
dofile(root.."Data.lua")
dofile(root.."PointerData.lua")
dofile(root.."ZoneRoute.lua")
local planner = AzerothRouteZoneRoute
local eps = 1e-6

local function check(map, stops, pending, outside, x, y, label)
    local function distance(x1, y1, n)
        local p = stops[n]
        local dx, dy = (p[7]-x1)*map.width/100, (p[8]-y1)*map.height/100
        return math.sqrt(dx*dx + dy*dy)
    end
    local function nearest(x1, y1, list, seen)
        local best, cost
        for _, n in ipairs(list) do
            if not seen or not seen[n] then
                local d = distance(x1, y1, n)
                if not best or d < cost then best, cost = n, d end
            end
        end
        return best, cost or 0
    end
    local taken, greedy, u, v = {}, 0, x, y
    for i = 1, #pending do
        local n, d = nearest(u, v, pending, taken)
        taken[n], greedy, u, v = true, greedy+d, stops[n][7], stops[n][8]
    end

    local state = planner.New(map, stops, pending, outside, x, y)
    local slices = 0
    while not state.complete do
        planner.Step(state, 16)
        slices = slices+1
        assert(slices <= 4096, label.." solver did not finish")
    end
    local walked = 0
    u, v = x, y
    for _, n in ipairs(state.order) do
        assert(taken[n], label.." repeated or foreign stop "..n)
        taken[n] = nil
        walked = walked+distance(u, v, n)
        u, v = stops[n][7], stops[n][8]
    end
    local _, exit = nearest(u, v, outside)
    assert(not next(taken), label.." missed a discovery")
    assert(math.abs(walked-state.cost) < eps and math.abs(exit-state.exitCost) < eps, label.." incorrect distance")
    assert(walked <= greedy+eps, label.." longer than nearest-first")

    -- Independently enumerate every order for the small fixtures.
    if #pending <= 7 then
        local best, tie = math.huge, math.huge
        local function visit(a, b, d, left)
            if left == 0 then
                local _, onward = nearest(a, b, outside)
                if d < best-eps or (math.abs(best-d) <= eps and onward < tie) then best, tie = d, onward end
                return
            end
            for _, n in ipairs(pending) do
                if not taken[n] then
                    taken[n] = true
                    visit(stops[n][7], stops[n][8], d+distance(a,b,n), left-1)
                    taken[n] = nil
                end
            end
        end
        visit(x, y, 0, #pending)
        assert(math.abs(walked-best) < eps and math.abs(exit-tie) < eps, label.." missed optimum")
    end
    return table.concat(state.order, ","), greedy-walked
end

-- Equidistant first stops. The exit to the left wins the tie even
-- though another external stop appears first in the input.
local map = {width=100, height=100}
local stops = {{[7]=40,[8]=50}, {[7]=60,[8]=50}, {[7]=80,[8]=50}, {[7]=39,[8]=50}}
assert(check(map, stops, {1,2}, {3,4}, 50,50, "symmetric") == "2,1")
assert(check(map, stops, {1,2}, {3,4}, 49.99,50, "shorter by 0.02 yd") == "1,2")

local outland = AzerothRoutePointerMaps.Expansion01
local pins = AzerothRouteData.Expansion01.stops
local bounds = outland.zones.Netherstorm
local x, y = bounds[1]+.28*bounds[3], bounds[2]+.93*bounds[4]
-- Area 52 (#49) is closer, but visiting Manaforge Coruu first saves over 880 yards.
local order, saving = check(outland, pins, {47,49,65}, {}, x,y, "Netherstorm")
assert(order == "65,49,47" and saving > 880)
-- Ending at the bridge would save distance to Blade's Edge at the
-- expense of a longer trip within Netherstorm.
assert(check(outland, pins, {46,61,66}, {40}, x,y, "bridge") == "46,66,61")

-- Simulate a western approach in every zone with all discoveries pending.
local zones, discoveries = 0, 0
for key, route in pairs(AzerothRouteData) do
    local projection = AzerothRoutePointerMaps[key]
    for file, area in pairs(projection.zones) do
        local pending, outside = {}, {}
        for i = 1, route.numbered do
            local p = route.stops[i]
            if p[4] == "explore" and projection.zones[p[2]][5] == area[5] then
                local list = p[2] == file and pending or outside
                list[#list+1] = i
            end
        end
        if #pending > 0 then
            check(projection, route.stops, pending, outside, area[1]+.05*area[3], area[2]+.5*area[4], file)
            zones, discoveries = zones+1, discoveries+#pending
        end
    end
end
assert(zones == 61 and discoveries == 879)
print("Checked 879 discoveries across 61 zone routes, shortest walks and exit tie breaks.")
