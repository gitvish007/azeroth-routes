-- Only relative deltas enter the matcher. The floor and true origin are
-- available to the simulator for judging a fix, never to the matcher.
for _, file in ipairs({"InteriorData", "IndoorTerrain", "IndoorFloors", "TransitionData",
                       "IndoorTravel", "IndoorPaths", "IndoorRouting", "IndoorRecovery",
                       "FloorArt", "WrathData"}) do
    dofile("AzerothRoutes/"..file..".lua")
end
local atlas = AzerothRouteInteriors
local recover = AzerothRouteIndoorRecovery
local report = arg[1] == "--report"

-- Use the longest contiguous walk on any entrance-to-boss itinerary in
-- each instance. Exclude transfers and cross-floor movement.
local function longest(id)
    local map = atlas[id]
    local best, length = nil, 0
    for fi, f in ipairs(map.floors) do
        local entry = f.entry
        if entry then
            for dest, plan in ipairs(map.floors) do
                for bi in ipairs(plan.bosses) do
                    local route = AzerothRouteIndoorRouting.Path(id, fi, entry[1], entry[2], dest, bi)
                    for _, leg in ipairs(route or {}) do
                        if not leg.kind then
                            local d = 0
                            for i = 3, #leg, 2 do
                                d = d + math.sqrt((leg[i]-leg[i-2])^2+(leg[i+1]-leg[i-1])^2)
                            end
                            d = d * map.floors[leg.floor].size
                            if d > length then best, length = leg, d end
                        end
                    end
                end
            end
        end
    end
    return assert(best, map.name)
end

local function replay(id, leg, step, measured, noise, speed, fraction)
    local f = atlas[id].floors[leg.floor]
    local from, to = 1, #leg-1
    if step < 0 then from, to = to, from end
    if fraction then from = from + step*math.floor((to-from)/step*fraction) end
    local w, n = f.west-f.size*leg[from], f.north-f.size*leg[from+1]
    local s = recover.New(id, nil)
    -- Check against the actual walk, including any off-center deviation.
    local pw, pn, total = w, n+noise, 0
    for i = from+step, to, step do
        local dw, dn = f.west-f.size*leg[i]-w, f.north-f.size*leg[i+1]-n
        local span = math.sqrt(dw^2+dn^2)
        local count = math.ceil(span/1.3)
        for j = 1, count do
            w, n = w+dw/count, n+dn/count
            total = total + span/count
            if total > 300 then return end
            local tw, tn = w+noise*math.sin(total/9), n+noise*math.cos(total/9)
            local x, y, fi = recover.Step(s, (tw-pw)*speed, (tn-pn)*speed, measured)
            if x then
                local err = math.sqrt((x-tw)^2+(y-tn)^2)
                assert(fi == leg.floor and err <= 5, atlas[id].name.." incorrect fix ("..err.." yd)")
                return total, err
            end
            pw, pn = tw, tn
        end
    end
end

local ids = {}
for id in pairs(atlas) do ids[#ids+1] = id end
table.sort(ids)
assert(#ids == 74)
local trials = {
    {label="Measured", measured=true, noise=0, speed=1, min=124, hits=0, distance=0, worst=0},
    {label="Estimated", measured=false, noise=1.35, speed=1.03, min=99, hits=0, distance=0, worst=0},
}
local walks = {}
if report then print("Instance | Floor | Measured out / back | Estimated out / back (distance, error in yards)") end
for _, id in ipairs(ids) do
    local leg = longest(id)
    walks[id] = leg
    local line = {atlas[id].name, leg.floor}
    for _, t in ipairs(trials) do
        for _, step in ipairs({2, -2}) do
            local distance, err = replay(id, leg, step, t.measured, t.noise, t.speed)
            if distance then
                t.hits = t.hits+1
                t.distance = t.distance+distance
                t.worst = math.max(t.worst, err)
            end
            line[#line+1] = distance and ("%.0f (%.2f)"):format(distance, err) or "withheld"
        end
    end
    if report then print(table.concat(line, " | ")) end
end
for _, t in ipairs(trials) do
    assert(t.hits >= t.min, t.label.." recovery coverage dropped to "..t.hits)
    print(("%s recovery in 74 instances: %d/148 fixes, %d withheld, mean %.1f yd, worst error %.2f yd")
          :format(t.label, t.hits, 148-t.hits, t.distance/t.hits, t.worst))
end

-- Re-enable after being summoned partway through the walk. Start at
-- the quarter, middle and three-quarter vertices in both directions.
for _, t in ipairs(trials) do
    local hits, worst = 0, 0
    for _, id in ipairs(ids) do
        local leg = walks[id]
        for _, step in ipairs({2,-2}) do
            for _, fraction in ipairs({.25,.5,.75}) do
                local distance, err = replay(id, leg, step, t.measured, t.noise, t.speed, fraction)
                if distance then
                    hits, worst = hits+1, math.max(worst, err)
                end
            end
        end
    end
    assert(hits >= (t.measured and 359 or 287), t.label.." mid-walk coverage dropped to "..hits)
    print(("%s mid-walk recovery: %d/444 fixes, %d withheld, worst error %.2f yd")
          :format(t.label, hits, 444-hits, worst))
end

-- With a two-yard deviation, part of the return from Opera Hall on
-- Karazhan floor 3 resembles floor 9 for two scans. Withholding a fix is
-- fine, placing the player in a different room over 200 yards away is not.
replay(532, walks[532], -2, true, 2, 1.03)

-- Two indistinguishable right angles, either side by side or stacked.
-- A room can identify a floor and a nearby landmark can rule out one
-- corridor. Neither observation by itself is an exact player position.
local id = 99999
local original = AzerothRouteLoadIndoorPaths
local function fixture(stacked, blocked)
    local plan = {west=0, north=0, size=256}
    local rows = string.rep(blocked and "|" or "00ff|", 64)
    atlas[id] = {floors={plan, stacked and plan or nil}}
    AzerothRouteIndoorTerrain[id] = {rows, rows}
    AzerothRouteIndoorFloors.Clear()
    local data = {nodes={}, links={1,2, 2,3, 4,5, 5,6}}
    for fi = 1, 2 do
        local offset = stacked and 0 or (fi-1)*100
        for _, p in ipairs({{10,10}, {60,10}, {60,65}}) do
            local n = #data.nodes
            data.nodes[n+1], data.nodes[n+2], data.nodes[n+3] = stacked and fi or 1, (p[1]+offset)/256, p[2]/256
        end
    end
    function AzerothRouteLoadIndoorPaths() return data end
end

local function turn(s, hint)
    assert(not recover.Step(s, 0, 0, true))
    for i = 1, 50 do
        assert(not recover.Step(s, -1, 0, true), "matched a straight corridor")
        if hint and i == 25 then
            recover.Narrow(s, -36, -10, 8)
            recover.Narrow(s, -135, -10, 5) -- conflicting sighting
        end
    end
    for i = 1, 55 do
        local w, n, fi = recover.Step(s, 0, -1, true)
        if w then
            assert(math.abs(w+60) < 2 and math.abs(n+10+i) < 2)
            return fi
        end
    end
end

fixture(false, false)
assert(not turn(recover.New(id, 1)), "ambiguous corridors")
assert(turn(recover.New(id, 1, -10, -10, 20)) == 1)
assert(turn(recover.New(id, 1), true) == 1)
local moved = recover.New(id, 1, -10, -10, 20)
assert(not recover.Step(moved, 45, 0, true))
assert(not turn(moved), "a teleport retained stale evidence")
fixture(true, false)
assert(not turn(recover.New(id, nil), true), "ambiguous floors")
assert(turn(recover.New(id, 2)) == 2)
fixture(true, true)
assert(not turn(recover.New(id, 2)), "matched through blocked terrain")
AzerothRouteLoadIndoorPaths = original
atlas[id], AzerothRouteIndoorTerrain[id] = nil, nil
AzerothRouteIndoorFloors.Clear()
