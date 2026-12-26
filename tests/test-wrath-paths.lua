-- Exercise the generated Wrath additions through the shipped atlas and route solver.
local root = arg[1] or "AzerothRoutes/"
for _, file in ipairs({
    'Data', 'DungeonRuns', 'InteriorData', 'IndoorTerrain', 'IndoorFloors', 'TransitionData',
    'IndoorTravel', 'IndoorPosition', 'IndoorPaths', 'IndoorRouting', 'FloorArt', 'WrathData',
    'WrathEvents', 'IndoorExits', 'Instances', 'LootData', 'Loot',
}) do
    dofile(root..file..'.lua')
end
local routing, floors, loot = AzerothRouteIndoorRouting, AzerothRouteIndoorFloors, AzerothRouteLoot
local function noop() end
local frame = {RegisterEvent=noop, UnregisterEvent=noop}
function frame:SetScript(name, fn) self[name] = fn end
function CreateFrame() return frame end
AzerothRoutePointer = {Instance=noop}
AzerothRouteInstanceMap = {Enter=noop, Close=noop, Refresh=noop}
local guide = AzerothRouteInstances
guide.StartLockouts, guide.StopLockouts, guide.RequestLockout = noop, noop, noop
local saved = {internalMaps=true}
local current, kind, level, u, v
function GetInstanceInfo() return current.name, kind, 2 end
function GetMapInfo() return current.file end
function GetCurrentMapDungeonLevel() return level end
function GetPlayerMapPosition(unit) assert(unit == "player") return u, v end

-- Build 12340 numbers several maps differently from encounter order. Client
-- level 5 in Icecrown is shared by two plans, with the Blood Queen in between.
local levels = {
    [533]={2,4,3,1,6}, [601]={3,2,1}, [603]={0,1,2,4,3}, [615]={0},
    [631]={1,2,3,5,6,5,4,7}, [658]={0}, [724]={0},
}
local function replay(id, fi, floor, boss)
    level = levels[id] and levels[id][fi] or fi
    local b = assert(current.bounds[level], floor.name)
    assert(b[3] > 0 and b[4] > 0, floor.name)
    u = (b[1] - floor.west + floor.size*boss[3]) / b[3]
    v = (b[2] - floor.north + floor.size*boss[4]) / b[4]
    assert(u >= 0 and u <= 1 and v >= 0 and v <= 1, 'outside native map: '..boss[1])
    -- Match the client's terrain entry before the indoor floors.
    function DungeonUsesTerrainMap() return id == 603 or id == 595 end
    if DungeonUsesTerrainMap() then level = level + 1 end
    frame:OnUpdate(.1)
    assert(select(4, AzerothRouteIndoorPosition.Get()), 'missing live position: '..boss[1])
    local plan, x, y = guide:PlayerPosition()
    assert(plan == fi and math.abs(x-boss[3]) < 1e-6 and math.abs(y-boss[4]) < 1e-6,
           'wrong live projection: '..boss[1])
    if id == 631 and boss[5][1] == 36612 then
        -- Browsing Frostmourne must not relocate the player even if the
        -- client continues returning the Lower Citadel map fractions.
        level = 8
        frame:OnUpdate(.1)
        local again, px, py = guide:PlayerPosition()
        assert(again == plan and x == px and y == py, 'Frostmourne changed the live position')
    end
end

local function art(id, fi, floor)
    local path = root..'Interiors/'..id..'-'..fi..'.tga'
    local file = assert(io.open(path, 'rb'))
    local header, pixels = file:read(18), file:read('*a')
    file:close()
    -- Uncompressed 512 x 256 BGRA with eight alpha bits and bottom-left origin.
    assert(header:byte(3) == 2 and header:sub(13,18) == string.char(0,2,0,1,32,8), path)
    assert(#pixels == 512*256*4, path)
    local layout = assert(AzerothRouteFloorArt[id][fi], floor.name)
    assert(layout[3] > 0 and type(layout[5]) == 'boolean', path)
    return function(x, y)
        assert(x >= 0 and x <= 1 and y >= 0 and y <= 1, path)
        local w, n = floor.west-floor.size*x, floor.north-floor.size*y
        assert(floors.Walkable(id, fi, w, n), 'outside terrain: '..path)
        local a, b = layout[1]+layout[3]*x, layout[2]+layout[3]*y
        assert(a >= 20 and a <= 970 and b >= 20 and b <= 560, 'clipped marker: '..path)
        local px, py = math.floor(a*512/990), math.floor(b*256/580)
        for i = px-2, px+2 do
            for j = py-2, py+2 do
                if pixels:byte(((255-j)*512+i)*4+4) > 150 then return w, n end
            end
        end
        error('marker over transparent art: '..path)
    end
end

local function connections(id, graph, points)
    local function connect(edges, kind)
        if not edges then return end
        assert(#edges % 2 == 0, current.name)
        for i = 1, #edges, 2 do
            local a, b = edges[i], edges[i+1]
            local p, q = points[a], points[b]
            assert(p and q and p ~= q and not p.links[b], 'invalid edge: '..current.name)
            p.links[b], q.links[a] = kind, kind
            if kind == 'walk' then
                if p.floor == q.floor then
                    local dw, dn = q.w-p.w, q.n-p.n
                    local steps = math.ceil(math.sqrt(dw*dw + dn*dn))
                    assert(steps > 0, current.name)
                    for j = 1, steps-1 do
                        assert(floors.Walkable(id, p.floor, p.w+dw*j/steps, p.n+dn*j/steps), current.name)
                    end
                else
                    assert(AzerothRouteIndoorTravel.Length(id, a, b), 'missing passage: '..current.name)
                end
            end
        end
    end
    connect(graph.links, 'walk')
    connect(graph.gaps, 'gap')
    connect(graph.transfers, 'transfer')

    -- A fallback line to a disconnected boss must not count as a route.
    -- Repeat the flood without each special edge type to identify required legs.
    local function flood(skip)
        local first = graph.entries[1]
        local queue, seen = {first}, {[first]=true}
        for _, i in ipairs(queue) do
            for j, edge in pairs(points[i].links) do
                if edge ~= skip and not seen[j] then
                    seen[j], queue[#queue+1] = true, j
                end
            end
        end
        if not skip then assert(#queue == #points, 'orphan corridor: '..current.name) end
        return seen
    end
    flood()
    return flood('gap'), flood('transfer')
end

local function endpoint(fi, index, x, y, node, name)
    local size = current.floors[fi].size
    assert(node.floor == fi and ((node.x-x)^2+(node.y-y)^2)*size^2 <= 10^2,
           'approach over 10 yards from marker: '..name)
    return {floor=fi, index=index, x=x, y=y, node=node}
end

local function path(id, from, to, needsGap, needsTransfer, name)
    routing.Clear()
    local route = assert(routing.Path(id, from.floor, from.x, from.y, to.floor, to.index), name)
    local first, last = route[1], route[#route]
    assert(first.floor == from.floor and first[1] == from.x and first[2] == from.y, name)
    assert(last.floor == to.floor and last[#last-1] == to.x and last[#last] == to.y, name)
    local gap, transfer, reached
    for i, leg in ipairs(route) do
        assert(#leg >= 2 and #leg % 2 == 0 and current.floors[leg.floor], name)
        if leg.kind == 'gap' then gap = true
        elseif leg.kind == 'transfer' then transfer = true
        else assert(leg.kind == nil, name) end
        local nextLeg = route[i+1]
        if nextLeg and nextLeg.floor ~= leg.floor then
            assert(leg.exit == nextLeg.floor and leg.exitKind == nextLeg.kind, name)
        end
        if leg.floor == to.floor then
            for j = 1, #leg, 2 do
                if leg[j] == to.node.x and leg[j+1] == to.node.y then reached = true end
            end
        end
    end
    assert(reached and not route.nearby, 'missed graph target: '..name)
    assert(route.gap == gap and (gap or false) == needsGap, 'unexpected gap status: '..name)
    assert(route.transfer == transfer and (transfer or false) == needsTransfer, 'unexpected transfer status: '..name)
    local distance = routing.Distance(id, from.floor, from.x, from.y, to.floor, to.index)
    if gap or transfer then assert(not distance, 'uncertain walking distance: '..name)
    else assert(distance and distance > 0 and distance < math.huge, name) end
end

local maps, plans, bosses = 0, 0, 0
local function check(id, map)
    local list, category = loot:Bosses(map.name)
    assert(AzerothRouteLootData.wrath[map.name] and list, map.name)
    local keys = {}
    for _, boss in ipairs(list) do
        local key = boss[5][1]
        assert(not keys[key], 'duplicate loot key: '..boss[1])
        keys[key] = boss
    end
    current, kind = map, category == 'D' and 'party' or 'raid'
    level, u, v = 0, 0, 0
    guide:Location(saved, kind)
    assert(guide.id == id and guide:AtlasFor(map.name) == id, map.name)

    local graph = assert(AzerothRouteLoadIndoorPaths(id), map.name)
    assert(#graph.nodes % 3 == 0 and #graph.targets == #map.floors, map.name)
    assert(#AzerothRouteFloorArt[id] == #map.floors and #AzerothRouteIndoorTerrain[id] == #map.floors, map.name)
    local points = {}
    for fi, floor in ipairs(map.floors) do
        local marker = art(id, fi, floor)
        for i = 1, #graph.nodes, 3 do
            if graph.nodes[i] == fi then
                local x, y = graph.nodes[i+1], graph.nodes[i+2]
                local w, n = marker(x, y)
                points[(i+2)/3] = {floor=fi, x=x, y=y, w=w, n=n, links={}}
            end
        end
        if floor.entry then marker(unpack(floor.entry)) end
        for _, boss in ipairs(floor.bosses) do marker(boss[3], boss[4]) end
        plans = plans + 1
    end
    assert(#points*3 == #graph.nodes, map.name)
    local noGap, noTransfer = connections(id, graph, points)
    if id == 649 then
        -- The landing after the floor collapses is directly under the
        -- arena center. There is no walkable return up through the ice.
        local lower = map.floors[2]
        local x, y = (lower.west-139.571)/lower.size, (lower.north-563.673)/lower.size
        local route = routing.Path(id, 2, x, y, 1, 2)
        local yards, _, _, _, cue = routing.Distance(id, 2, x, y, 1, 2)
        assert(route.transfer and not yards and cue == 'Boss above' and route.level == cue)
    end
    local ex, ey = unpack(map.floors[1].entry)
    local entrance = endpoint(1, 0, ex, ey, points[graph.entries[1]], map.name)
    for fi, floor in ipairs(map.floors) do
        assert(#graph.targets[fi] == #floor.bosses, floor.name)
        for bi, boss in ipairs(floor.bosses) do
            local name, key = boss[1], boss[5][1]
            local expected = assert(keys[key], 'missing primary loot key: '..name)
            assert(expected[1] == name and expected.heroic == boss.heroic, name)
            assert(#AzerothRouteLoadLootData({key}, boss.heroic and 'heroic' or 'normal') > 0, name)
            keys[key] = nil
            replay(id, fi, floor, boss)
            local index = graph.targets[fi][bi]
            local marker = endpoint(fi, bi, boss[3], boss[4], points[index], name)
            -- Drake flight, the shattered arena floor and the Frozen Throne
            -- portal must never turn into ordinary walking links.
            if key == 27656 or key == 34564 or key == 36597 then assert(not noTransfer[index], name) end
            path(id, entrance, marker, not noGap[index], not noTransfer[index], name)
            path(id, marker, entrance, not noGap[index], not noTransfer[index], name)
            bosses = bosses + 1
        end
    end
    assert(not next(keys), 'unmapped loot encounter: '..map.name)
    -- The last room has a one-way transfer. A real position change,
    -- rather than browsing another floor, should advance the return.
    local via = ({[533]="Orb of Naxxramas", [603]="Ulduar Teleporter", [631]="Leave the Frozen Throne"})[id]
    if via then
        local first, last = map.floors[1], map.floors[#map.floors]
        local final = last.bosses[#last.bosses]
        replay(id, #map.floors, last, final)
        guide:ImportDefeats({final[1]})
        assert(guide.exit and guide.exit.name == via, map.name)
        if id == 631 then assert(not guide:Direction() and not guide.exit.anchor) end
        -- Return positions of spells 72613, 64014 and 70781.
        local n, w = unpack(({[533]={3038.98,-3434.47}, [603]={-706.122,-92.602}, [631]={-17.0711,2211.47}})[id])
        replay(id, 1, first, {"Return", nil, (first.west-w)/first.size, (first.north-n)/first.size, {0}})
        assert(guide:Entrance() and guide.targetFloor == 1, map.name)
        if id == 533 then assert(guide.exit and guide.exit.anchor == 634, 'north portal from the orb')
        elseif id == 603 then assert(guide.exit and guide.exit.name == 'Portal to Dalaran', map.name)
        else assert(not guide.exit, 'the entrance is closer from this landing') end
    end
    guide:Location(saved)
    maps = maps + 1
end

for id, map in pairs(AzerothRouteInteriors) do
    if map.wrath then check(id, map) end
end
assert(maps == 24 and plans == 50 and bosses == 125)
print(('Checked %d Wrath maps, %d floor plans and %d round trips to boss markers.'):format(maps, plans, bosses))

-- Exercise the actual catalog names with no active route, including the
-- shared Onyxia entry and TBC dungeons. Size and difficulty are independent.
local visits = 0
for _, map in pairs(AzerothRouteInteriors) do
    local name = map.name
    local _, category = loot:Bosses(name)
    if category == 'D' then
        visits = visits + 1
        for mode = 1, 2 do
            function GetInstanceInfo() return name, 'party', mode, '', 5 end
            assert(guide:LiveDifficulty(name) == mode, name)
        end
    elseif category == 'H' or category == 'R' then
        visits = visits + 1
        for mode = 1, category == 'H' and 4 or 2 do
            local base = (mode - 1) % 2 + 1
            local size = base == 1 and 10 or 25
            function GetInstanceInfo() return name, 'raid', mode, '', size end
            assert(guide:LiveDifficulty(name) == mode, name)
            function GetInstanceInfo() return name, 'raid', base, '', size, mode > 2 and 1 or 0, true end
            assert(guide:LiveDifficulty(name) == mode, name)
        end
    end
end
assert(visits == 41)
print('Checked live mode lookups for 32 dungeons and 9 raids without a route.')
