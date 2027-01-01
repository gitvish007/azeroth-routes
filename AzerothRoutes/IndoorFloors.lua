-- North-up coordinates, in yards. No altitude is available on an unpatched
-- client. Prefer a named room when the same X/Y occurs on several levels.
local floors = {}
AzerothRouteIndoorFloors = floors

-- WMOAreaTable (build 12340, Karazhan area 3457). Keys omit the initial
-- article and trailing spaces. Only rooms with an identifiable view belong
-- here. The Broken Stair spans several levels and is deliberately ambiguous.
local rooms = {
    ["gatehouse"] = 1, ["livery stables"] = 1, ["servants' quarters"] = 1,
    ["banquet hall"] = 2, ["grand ballroom"] = 2,
    ["guest chambers"] = 3, ["opera hall"] = 3,
    ["master's terrace"] = 4, ["menagerie"] = 5,
    ["repository"] = 6, ["guardian's library"] = 7,
    ["celestial watch"] = 8, ["gamesman's hall"] = 9,
    ["netherspace"] = 10,
}

-- A footprint check can touch several floors on a staircase. Reuse the
-- decoded rows for this visit, never a grid of cells for every dungeon.
local terrain = AzerothRouteIndoorTerrain
local current, grids, transitions, roomNames

function floors.Clear()
    current, grids, transitions, roomNames = nil, nil, nil, nil
end

local function selectMap(id)
    if current ~= id then
        current, grids, transitions, roomNames = id, {}, nil, nil
    end
end

function floors.Rows(id, fi)
    local source = terrain[id] and terrain[id][fi]
    if not source then return end
    selectMap(id)
    if not grids[fi] then
        local rows = {}
        for row in source:gmatch("(%x*)|") do rows[#rows+1] = row end
        grids[fi] = rows
    end
    return grids[fi]
end

function floors.Supported(id)
    return terrain[id] ~= nil
end

local function contains(row, x, margin)
    if not row then return false end
    for i = 1, #row, 4 do
        if x + margin < tonumber(row:sub(i, i+1), 16) then return false end
        if x - margin < tonumber(row:sub(i+2, i+3), 16) then return true end
    end
    return false
end

local function footprint(id, fi, west, north, margin)
    local rows = floors.Rows(id, fi)
    if not rows or not west or not north then return false end
    local plan = AzerothRouteInteriors[id].floors[fi]
    local scale = #rows / plan.size
    local x = math.floor((plan.west - west) * scale)
    local y = math.floor((plan.north - north) * scale) + 1
    -- Landings can touch the very edge of a cropped floor. Keep the
    -- same one-cell allowance there as on the interior of the plan.
    if x < -margin or x >= #rows + margin or y < 1 - margin or y > #rows + margin then return false end
    return contains(rows[y], x, margin)
       or (margin > 0 and (contains(rows[y-1], x, margin) or contains(rows[y+1], x, margin)))
end

function floors.Walkable(id, fi, west, north)
    return footprint(id, fi, west, north, 1)
end

-- Reject a short map bearing if it would cross even one empty cell.
-- Unlike floor detection, this uses no margin around the walkable mask.
function floors.ClearBearing(id, fi, x, y, tx, ty)
    local rows = floors.Rows(id, fi)
    if not rows then return false end
    if y > ty then x, y, tx, ty = tx, ty, x, y end
    x, y, tx, ty = x * #rows, y * #rows, tx * #rows, ty * #rows
    local from = math.floor(x)
    for row = math.floor(y), math.floor(ty) do
        local to = math.floor(tx)
        if row + 1 < ty then
            to = math.floor(x + (tx - x) * (row + 1 - y) / (ty - y))
        end
        for col = math.min(from, to), math.max(from, to) do
            if not contains(rows[row+1], col, 0) then return false end
        end
        from = to
    end
    return true
end

local function roomName(label)
    if label and label ~= "" then
        return (label:lower():gsub("^%s+", ""):gsub("^the ", ""):gsub("%s+$", ""))
    end
end

-- A room identifies a plan, never an X/Y or the selected destination.
-- Use unique, complete plan names only within this instance. The instance
-- name itself may appear everywhere. Keep Wrath's native floor mapping.
function floors.Room(id, subzone, minimapZone)
    local map = AzerothRouteInteriors[id]
    if not map or map.wrath or #map.floors < 2 then return end
    selectMap(id)
    if not roomNames then
        roomNames = {}
        for i, f in ipairs(map.floors) do
            local name = roomName(f.name)
            if name and name ~= roomName(map.name) then
                roomNames[name] = roomNames[name] == nil and i or false
            end
        end
        if id == 532 then
            for name, i in pairs(rooms) do roomNames[name] = i end
        end
    end
    return roomNames[roomName(minimapZone)] or roomNames[roomName(subzone)] or nil
end

-- Floors are named in encounter order. A staircase can skip a number,
-- while consecutive entries can be completely separate wings.
local function neighbors(id, fi)
    selectMap(id)
    if not transitions then
        local graph = AzerothRouteLoadIndoorPaths(id)
        if not graph then return end
        local links = {}
        for i = 1, #terrain[id] do links[i] = {} end
        local function add(list)
            if not list then return end
            for i = 1, #list, 2 do
                local a, b = graph.nodes[3*list[i]-2], graph.nodes[3*list[i+1]-2]
                if a ~= b then links[a][b], links[b][a] = true, true end
            end
        end
        add(graph.links)
        add(graph.transfers)
        add(graph.gaps)
        transitions = links
    end
    return transitions[fi]
end

-- Two entrances can belong to the same interior (e.g. Stratholme).
-- Browsing such a wing should retain the player's measured location.
function floors.Connected(id, a, b)
    local seen = {}
    local function reaches(fi)
        if fi == b then return true end
        seen[fi] = true
        for other in pairs(neighbors(id, fi) or {}) do
            if not seen[other] and reaches(other) then return true end
        end
        return false
    end
    return reaches(a)
end

local function roomHint(id, west, north, subzone, minimapZone)
    local hint = floors.Room(id, subzone, minimapZone)
    if hint and floors.Walkable(id, hint, west, north) then return hint end
    if hint and subzone and minimapZone then
        local other = floors.Room(id, subzone)
        if other and other ~= hint and floors.Walkable(id, other, west, north) then return other end
    end
end

function floors.Resolve(id, west, north, previous, subzone, minimapZone, travel)
    local grids = terrain[id]
    if not grids then return end
    if #grids == 1 then return 1 end
    if not grids[previous] then previous = nil end
    local hint = roomHint(id,west,north,subzone,minimapZone)
    if travel and previous then
        local crossing = travel.Step(previous,west,north)
        if hint and hint ~= previous then travel.Reset() end
        if hint or crossing then return hint or crossing end
    elseif hint then return hint end
    -- One cell of hysteresis prevents a wobble between floors on stairs.
    if previous and floors.Walkable(id, previous, west, north) then return previous end

    local connected = previous and neighbors(id, previous)
    local best, score
    for fi = 1, #grids do
        -- Without a room cue, a bridge high above the player can look like
        -- the only valid floor in a small gap in the current plan. Stay on
        -- nearby levels until there is evidence for a larger transition.
        if (not previous or (connected and connected[fi]) or (not connected and math.abs(fi - previous) <= 1))
           and footprint(id, fi, west, north, 0) then
            -- Only used to break ties on initial alignment or when two
            -- adjacent landings project to the same point.
            local f = AzerothRouteInteriors[id].floors[fi]
            for _, boss in ipairs(f.bosses) do
                local dx = f.west - f.size * boss[3] - west
                local dy = f.north - f.size * boss[4] - north
                local distance = dx * dx + dy * dy
                if not score or distance < score then best, score = fi, distance end
            end
        end
    end
    return best or previous or 1
end
