-- A run belongs to one visit to an instance. Never change route overrides or
-- award achievement credit for a checkpoint, a boss click or a floor change.
local guide = {}
AzerothRouteInstances = guide
local atlas, runs = AzerothRouteInteriors, AzerothRouteDungeonRuns
local position = AzerothRouteIndoorPosition
local livePosition
local settings, run, encounters, engaged
local names = {
    stockades = 34, stormwindstockade = 34, stormwindstockades = 34,
    sunkentemple = 109, lowerblackrockspire = 229, upperblackrockspire = 229,
    ahnqiraj = 531, battleofmounthyjal = 534, hyjalsummit = 534, mounthyjal = 534,
    tempestkeep = 550, tempestkeepeye = 550, tempestkeeptheeye = 550,
    escapefromdurnholde = 560, escapefromdurnholdekeep = 560, oldhillsbrad = 560,
    openingofdarkportal = 269, openingofthedarkportal = 269,
    coilfangreservoirserpentshrinecavern = 548, hyjalpast = 534, sunwell = 580,
    ahnqirajruins = 509, ahnqirajtemple = 531,
}
local function normalize(name)
    return (name or ""):lower():gsub("^the%s+", ""):gsub("[^a-z0-9]", "")
end
for id, map in pairs(atlas) do names[normalize(map.name)] = id end

local function instanceID(name)
    if not name or name == "" then return end
    return names[normalize(name)] or names[normalize((name:gsub(" %- .+$", "")))]
end

-- Physically distinct entrances can share a map ID. Ordinary floors can be
-- inspected freely. Choosing another wing changes the automatic boss order.
local wings = {
    [189] = {1, 2, 3, 4}, [429] = {1, 1, 3, 3, 5}, [329] = {1, 2},
    [229] = {1, 1, 3}, [349] = {1, 2, 0, 0}, -- both paths join at Poison Falls
}
local function wingFor(id, floor)
    return wings[id] and wings[id][floor] or 1
end
local function initialWing(id, stop)
    local name = normalize(stop)
    if id == 189 then
        if name:find("library") then return 2 end
        if name:find("armory") then return 3 end
        if name:find("cathedral") then return 4 end
    elseif id == 429 then
        if name:find("diremaulwest") then return 3 end
        if name:find("diremaulnorth") then return 5 end
    elseif id == 349 and name:find("purple") then return 2
    elseif id == 329 and name:find("service") then return 2
    elseif id == 229 and name:find("upperblackrock") then return 3 end
    return 1
end

function guide:Active() return run ~= nil end
function guide:Automatic() return run ~= nil and position.Pilot(run.id) end

function guide:PlayerPosition()
    if not run then return end
    local west, north, fi = position.Get()
    local floor = self.map.floors[fi]
    if not floor then return end
    return fi, (floor.west - west) / floor.size, (floor.north - north) / floor.size,
           GetPlayerFacing and GetPlayerFacing()
end
function guide:Available(boss) return not boss.heroic or run.difficulty == 2 end
function guide:Done(boss) return run.done[boss[5][1]] == true end

local function setEntry(wing)
    run.wing = wing
    local floor = guide.map.floors[wing].entry and wing or 1
    local point = guide.map.floors[floor].entry
    run.origin = point and {floor = floor, index = 0, x = point[1], y = point[2]}
end

local function nextTarget()
    local selected
    for fi, floor in ipairs(guide.map.floors) do
        local wing = wingFor(run.id, fi)
        if wing == run.wing or wing == 0 then
            for bi, boss in ipairs(floor.bosses) do
                if guide:Available(boss) and not guide:Done(boss) then
                    if run.selected == boss[5][1] then return fi, bi, boss end
                    if not selected and not boss.optional then selected = {fi, bi, boss} end
                end
            end
        end
    end
    run.selected = nil
    if selected then return unpack(selected) end
end

local function refresh(focus)
    guide.targetFloor, guide.targetIndex, guide.boss = nextTarget()
    if focus and guide.boss then guide.floor = guide.targetFloor end
    AzerothRoutePointer:Instance(guide, settings.enabled)
    AzerothRouteInstanceMap:Refresh()
end

function guide:Reset()
    run.done, run.kills, run.selected, engaged = {}, {}, nil, {}
    setEntry(run.wing)
    self.floor = run.wing
    refresh(true)
end

function guide:Location(saved, kind, stop)
    local id, difficulty
    if kind and saved.internalMaps and GetInstanceInfo then
        local name, _, level, _, _, _, _, mapID = GetInstanceInfo()
        -- A few backports supply a numeric instance ID. Stock 3.3.5a has
        -- only the name. Never infer the instance from the map being browsed.
        id = atlas[mapID] and mapID or instanceID(name)
            or instanceID(GetRealZoneText()) or instanceID(GetZoneText())
        if name and (name:find(" - ", 1, true) or name == "Upper Blackrock Spire") then stop = name end
        difficulty = level or 1
    end
    if not id then
        if run then
            position.Stop()
            AzerothRouteInstanceMap:Close()
            AzerothRoutePointer:Instance(nil, false)
            self.id, self.map, self.boss, self.floor, self.targetFloor, self.targetIndex = nil, nil, nil, nil, nil, nil
            run, encounters, engaged, settings = nil, nil, nil, nil
        end
        if not kind or saved.internalMaps then saved.instanceRun = nil end
        return
    end
    if run and run.id == id and run.difficulty == difficulty then return end
    settings, self.id, self.map = saved, id, atlas[id]
    run = saved.instanceRun
    if type(run) ~= "table" or run.id ~= id or run.difficulty ~= difficulty
       or not self.map.floors[run.wing] or type(run.done) ~= "table" or type(run.kills) ~= "table" then
        run = {id = id, difficulty = difficulty, done = {}, kills = {}}
        saved.instanceRun = run
        setEntry(initialWing(id, stop))
    end
    encounters, engaged = {}, {}
    for fi, floor in ipairs(self.map.floors) do
        for bi, boss in ipairs(floor.bosses) do
            if self:Available(boss) then
                local info = {floor = fi, index = bi, boss = boss}
                for _, npc in ipairs(boss[5]) do encounters[npc] = info end
            end
        end
    end
    self.floor = run.wing
    position.Start(id, run, livePosition)
    refresh(true)
    AzerothRouteInstanceMap:Enter()
end

local function selectWing(fi)
    local wing = wingFor(run.id, fi)
    if wing == 0 or wing == run.wing then return false end
    if AzerothRouteIndoorFloors.Connected(run.id, run.wing, wing) then
        run.wing = wing
    else
        -- A different portal is the only supported way into this wing.
        setEntry(wing)
        position.Anchor(run.origin)
    end
    return true
end

function guide:Browse(fi)
    if not run or not self.map.floors[fi] then return end
    AzerothRouteInstanceMap:ManualFloor(fi)
    self.floor = fi
    if selectWing(fi) then
        run.selected = nil
        refresh(false)
    else
        AzerothRouteInstanceMap:Refresh()
    end
end

function guide:Target(fi, bi)
    local floor = run and self.map.floors[fi]
    local boss = floor and floor.bosses[bi]
    if not boss or not self:Available(boss) or self:Done(boss) then return end
    selectWing(fi)
    run.selected = boss[5][1]
    refresh(true)
end

function guide:Checkpoint(x, y)
    if not run or self:Automatic() or x < 0 or x > 1 or y < 0 or y > 1 then return end
    run.origin = {floor = self.floor, x = x, y = y}
    position.Anchor(run.origin)
    refresh(false)
end

function guide:Toggle(fi, bi, killed)
    local floor = run and self.map.floors[fi]
    local boss = floor and floor.bosses[bi]
    if not boss or not self:Available(boss) then return end
    local key = boss[5][1]
    if self:Done(boss) then
        run.done[key] = nil
        for _, id in ipairs(boss[5]) do run.kills[id] = nil end
    else
        run.done[key] = true
        if run.selected == key then run.selected = nil end
        -- Only a combat event supplies evidence about player location.
        if killed and position.Encounter(fi, boss) and not self:Automatic() then
            run.origin = {floor = fi, index = bi, x = boss[3], y = boss[4]}
        end
    end
    refresh(true)
end

function guide:CombatLog(_, event, _, _, flags, dest)
    local damage = runs.DamageEvents[event]
    if not run or (not damage and event ~= "PARTY_KILL" and event ~= "UNIT_DIED") then return end
    local id = runs.CreatureID(dest)
    if not id then return end
    id = self.map.variants[id] or id
    local info = encounters[id]
    if not info or self:Done(info.boss) then return end
    local party = flags and flags % 8 ~= 0
    if damage then
        if party then engaged[dest] = true end
        return
    end
    local credit = engaged[dest] or (event == "PARTY_KILL" and party)
    engaged[dest] = nil
    if not credit then return end
    run.kills[id] = true
    if not info.boss.any then
        for _, npc in ipairs(info.boss[5]) do if not run.kills[npc] then return end end
    end
    self:Toggle(info.floor, info.index, true)
end

-- The world axes in the client data are west and north. Only use live
-- coordinates if the displayed map and floor have a known projection.
livePosition = function()
    if not GetPlayerMapPosition or not GetMapInfo or (GetMapInfo() or ""):lower() ~= guide.map.file:lower() then return end
    local level = GetCurrentMapDungeonLevel and GetCurrentMapDungeonLevel() or 0
    local b = guide.map.bounds[level]
    if not b then return end
    local x, y = GetPlayerMapPosition("player")
    if not x or not y or (x == 0 and y == 0) or x < 0 or y < 0 or x > 1 or y > 1 then return end
    return b[1] - x * b[3], b[2] - y * b[4]
end

function guide:Origin()
    return run and run.origin
end

function guide:Direction()
    if not run or not self.boss then return nil, "Open the map to review this run." end
    local floor, origin = self.map.floors[self.targetFloor], run.origin
    local label = "Floor " .. self.targetFloor
    local west, north, live
    if self:Automatic() then
        local fi
        west, north, fi, live = position.Get()
        if not west then return nil, label end
        live = live and fi == self.targetFloor
    else
        west, north = livePosition()
        live = west ~= nil
        if not west then
            local fi, reliable
            west, north, fi, reliable = position.Get()
            live = reliable and fi == self.targetFloor
            if west and not live and origin then
                local source = origin.index == 0 and "entrance" or origin.index and "last boss" or "checkpoint"
                label = label .. "  •  From " .. source
            end
        end
    end
    if not west then
        if not origin then return nil, label .. "  •  Click map to set position" end
        local start = self.map.floors[origin.floor]
        west, north = start.west - start.size * origin.x, start.north - start.size * origin.y
        local from = origin.index == 0 and "entrance" or origin.index and "last boss" or "checkpoint"
        label = label .. "  •  From " .. from
    end
    local east = west - (floor.west - floor.size * self.boss[3])
    local south = north - (floor.north - floor.size * self.boss[4])
    local distance = math.sqrt(east * east + south * south)
    if live then label = label .. ("  •  %d yd"):format(math.floor(distance + 0.5)) end
    local facing = GetPlayerFacing and GetPlayerFacing()
    if not facing or distance < 3 then return nil, label end
    return math.floor((math.atan2(east, -south) + facing) * 8 / math.pi + 0.5) % 16, label
end

function guide:Open()
    if not run then return end
    self.floor = self.targetFloor or self.floor
    AzerothRouteInstanceMap:Open()
end
