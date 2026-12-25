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

-- Resolve the pin's entrance without consulting the player's location or
-- starting a visit. Use the full stop name to select the right wing.
function guide:PreviewFor(stop)
    if stop[4] ~= "portal" and stop[4] ~= "raid" and stop[4] ~= "alternate" then return end
    local name = stop[3]:match("^(.-) · ") or stop[3]
    local id = name:match("^Dire Maul ") and 429 or instanceID(name)
    if id then return id, initialWing(id, stop[3]) end
end

function guide:Active() return run ~= nil end
function guide:Difficulty() return run and run.difficulty end
function guide:Automatic() return run ~= nil and position.Pilot(run.id) end
function guide:Entrance() return self.targetIndex == 0 end

-- The tracker labels its destination even while the player previews
-- another floor. Use the same full name as the map's dropdown.
function guide:FloorLabel(fi)
    local floor = self.map and self.map.floors[fi]
    if not floor then return end
    if #self.map.floors == 1 then return "Main Floor" end
    return floor.name
end

-- The entrance used to start this visit survives checkpoint and kill
-- corrections. A connected interior can also have another usable exit.
function guide:ExitFloor()
    if not run then return end
    return run.entrance or run.entryFloor or (self.map.floors[run.wing].entry and run.wing or 1)
end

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
function guide:CanReset() return run ~= nil and next(run.done) == nil end

local function setEntry(wing)
    run.wing = wing
    local floor = guide.map.floors[wing].entry and wing or 1
    run.entryFloor = floor
    local point = guide.map.floors[floor].entry
    run.origin = point and {floor = floor, index = 0, x = point[1], y = point[2]}
end

-- An optional opener is a suggestion for arrivals at the main entrance.
-- A service door or mid-run position should not send players back there.
local function nearStart(info)
    local fi, x, y = guide:PlayerPosition()
    if fi ~= info.floor or fi ~= guide:ExitFloor() then return false end
    local floor, boss = guide.map.floors[fi], info.boss
    local limit = (50 / floor.size)^2
    return (x-floor.entry[1])^2 + (y-floor.entry[2])^2 <= limit
        or (x-boss[3])^2 + (y-boss[4])^2 <= limit
end

local function nextTarget(defeated)
    if run.entrance then return run.entrance, 0 end
    local first, selected, final, last, remaining, opener
    for fi, floor in ipairs(guide.map.floors) do
        local wing = wingFor(run.id, fi)
        if wing == run.wing or wing == 0 then
            for _, boss in ipairs(floor.bosses) do
                if guide:Available(boss) then
                    local key = boss[5][1]
                    local required = not boss.optional and not boss.questOnly
                    if required then last = key end
                    if boss.final then final = key end
                    if not guide:Done(boss) then
                        if not boss.questOnly then remaining = true end
                        if required and not first then first = encounters[key] end
                        if boss.opener and not boss.questOnly then opener = encounters[key] end
                        if run.selected == key then selected = encounters[key] end
                    end
                end
            end
        end
    end
    -- The last required encounter normally ends a wing. A route can
    -- continue past its designated finale, e.g. Taragaman in Ragefire.
    final = final or last
    -- The finishing kill supersedes an earlier selection. A skull chosen
    -- afterwards stays selected until killed, even through a UI reload.
    local finishingKill = defeated and (defeated == final or not remaining)
    if selected and not finishingKill then
        return selected.floor, selected.index, selected.boss
    end
    run.selected = nil
    if not remaining or run.done[final] then
        run.entrance = guide:ExitFloor()
        return run.entrance, 0
    end
    if opener and not next(run.done) and nearStart(opener) then
        first = opener
    end
    if first then return first.floor, first.index, first.boss end
end

local function refresh(focus, defeated)
    guide.targetFloor, guide.targetIndex, guide.boss = nextTarget(defeated)
    if focus and guide.targetFloor then guide.floor = guide.targetFloor end
    AzerothRoutePointer:Instance(guide, settings.enabled)
    AzerothRouteInstanceMap:Refresh()
end

function guide:Reset()
    if not self:CanReset() then return end
    run.done, run.kills, run.selected, run.entrance, engaged = {}, {}, nil, nil, {}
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
    if run and run.id == id and run.difficulty == difficulty then return end
    -- A teleport can move straight between two instances without an
    -- outdoor event. Release the previous visit in either case.
    if run then
        position.Stop()
        AzerothRouteInstanceMap:Close()
        AzerothRoutePointer:Instance(nil, false)
        AzerothRouteReleaseEncounters(self.map)
        self.id, self.map, self.boss, self.floor, self.targetFloor, self.targetIndex = nil, nil, nil, nil, nil, nil
        run, encounters, engaged, settings = nil, nil, nil, nil
    end
    if not id then
        if not kind or saved.internalMaps then saved.instanceRun = nil end
        return
    end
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
    -- Looking at another floor on the way out must never move the
    -- player to a different portal or restore automatic boss selection.
    if not self:Entrance() and selectWing(fi) then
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
    run.entrance = nil
    run.selected = boss[5][1]
    refresh(true)
end

function guide:TargetEntrance(fi)
    fi = fi or self:ExitFloor()
    local floor = run and self.map.floors[fi]
    if not floor or not floor.entry or not AzerothRouteIndoorFloors.Connected(run.id, run.wing, fi) then return end
    run.selected, run.entrance = nil, fi
    refresh(true)
end

function guide:Checkpoint(x, y)
    if not run or self:Automatic() or x < 0 or x > 1 or y < 0 or y > 1 then return end
    run.origin = {floor = self.floor, x = x, y = y}
    position.Anchor(run.origin)
    refresh(false)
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
    local boss, fi = info.boss, info.floor
    local key = boss[5][1]
    run.done[key] = true
    if position.Encounter(fi, boss) and not self:Automatic() then
        run.origin = {floor = fi, index = info.index, x = boss[3], y = boss[4]}
    end
    refresh(true, key)
end

-- The world axes in the client data are west and north. Only use live
-- coordinates if the displayed map and floor have a known projection.
livePosition = function()
    if not GetPlayerMapPosition or not GetMapInfo or (GetMapInfo() or ""):lower() ~= guide.map.file:lower() then return end
    local level = GetCurrentMapDungeonLevel and GetCurrentMapDungeonLevel() or 0
    local b = guide.map.bounds[level]
    if not b then return end
    local x, y = GetPlayerMapPosition("player")
    if not x or not y or (x == 0 and y == 0) or not (x >= 0 and x <= 1 and y >= 0 and y <= 1) then return end
    return b[1] - x * b[3], b[2] - y * b[4]
end

function guide:Origin()
    return run and run.origin
end

-- The tracker and hover tooltips measure from the same player position.
-- Looking up another destination never updates the selected target.
local function measure(targetFloor, index)
    local floor = run and guide.map.floors[targetFloor]
    if not floor then return end
    local x, y
    if index == 0 then
        if not floor.entry then return end
        x, y = floor.entry[1], floor.entry[2]
    else
        local boss = floor.bosses[index]
        if not boss or not guide:Available(boss) then return end
        x, y = boss[3], boss[4]
    end
    local west, north, fi = position.Get()
    if not west or (UnitIsDeadOrGhost and UnitIsDeadOrGhost("player")) then return end
    local nativeWest, nativeNorth = livePosition()
    if nativeWest then west, north = nativeWest, nativeNorth end
    local east = west - (floor.west - floor.size * x)
    local south = north - (floor.north - floor.size * y)
    local distance = math.sqrt(east * east + south * south)
    local yards = distance
    if fi ~= targetFloor then
        -- Stacked floors can share coordinates. Use only a mapped path
        -- between them, never the straight-line bearing's horizontal range.
        local here = guide.map.floors[fi]
        yards = AzerothRouteIndoorRouting.Distance(run.id, fi,
            (here.west - west) / here.size, (here.north - north) / here.size, targetFloor, index)
    end
    return yards and math.floor(yards + .5), east, south, distance
end

function guide:Distance(fi, bi)
    return (measure(fi, bi))
end

function guide:Direction()
    if not run or not self.targetFloor then return nil, "Open the map to review this run." end
    local label = self:FloorLabel(self.targetFloor)
    local yards, east, south, distance = measure(self.targetFloor, self.targetIndex)
    if yards then label = label .. "    " .. yards .. "yd" end
    local facing = GetPlayerFacing and GetPlayerFacing()
    if not facing or not distance or distance < 3 then return nil, label end
    return math.floor((math.atan2(east, -south) + facing) * 8 / math.pi + 0.5) % 16, label
end

function guide:Open()
    if not run then return end
    self.floor = self.targetFloor or self.floor
    AzerothRouteInstanceMap:Open()
end
