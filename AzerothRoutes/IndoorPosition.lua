-- Build 12340. Positions are in yards, positive west and north. A minimap
-- offset is relative to the player, never an absolute dungeon coordinate.
local position = {}
AzerothRouteIndoorPosition = position
local floors = AzerothRouteIndoorFloors
local transitions = AzerothRouteIndoorTravel
local active, driver, guard
local events = {"MINIMAP_PING", "MINIMAP_UPDATE_ZOOM", "PLAYER_DEAD"}
local function finite(x)
    return type(x) == "number" and x == x and math.abs(x) < math.huge
end

function position.Pilot(id)
    return id == 389 or id == 543 or id == 532
end

-- The stock MinimapPing frame plays MapPing in its OnEvent handler. Filter
-- just our own pending centre event there. Never change PlaySound, sound
-- CVars, the minimap's settings or the delivery of events to other frames.
local function restore(g)
    if not g or guard ~= g then return end
    guard = nil
    if g.frame:GetScript("OnEvent") == g.filter then
        g.frame:SetScript("OnEvent", g.previous)
    end
end

local function ownCenter(who, x, y)
    return x == 0 and y == 0 and (who == "player" or (who and UnitIsUnit and UnitIsUnit(who, "player")))
end

local function centerPing(s)
    if guard or s.saved.sent or not Minimap or not Minimap.PingLocation then return end
    if not position.Pilot(s.id) then return end
    -- A real ping is broadcast to the group even if locally silenced.
    if (GetNumPartyMembers and GetNumPartyMembers() > 0)
       or (GetNumRaidMembers and GetNumRaidMembers() > 0) then return end
    if (SpellIsTargeting and SpellIsTargeting()) or (InCombatLockdown and InCombatLockdown()) then return end
    local frame = MinimapPing
    if not frame or not frame.GetScript or not frame.SetScript
       or (frame.IsProtected and frame:IsProtected()) then return end
    local previous = frame:GetScript("OnEvent")
    if type(previous) ~= "function" then return end
    local g = {frame = frame, previous = previous, age = 0}
    g.filter = function(self, event, ...)
        if guard == g and event == "MINIMAP_PING" then
            if ownCenter(...) then
                restore(g)
                return
            end
        end
        return previous(self, event, ...)
    end
    -- Fail closed if the stock sound path cannot be guarded. Set the
    -- per-visit flag before calling into the client (events may be synchronous).
    guard = g
    if not pcall(frame.SetScript, frame, "OnEvent", g.filter) or frame:GetScript("OnEvent") ~= g.filter then
        restore(g)
        return
    end
    s.saved.sent = true
    s.x, s.y = nil, nil
    if not pcall(Minimap.PingLocation, Minimap, 0, 0) then restore(g) end
end

-- The same zoom index represents two different diameters (yards). Where
-- both CVars match, compare actual movement to the two candidate scales.
-- This avoids probing by changing the user's zoom.
local inside = {[0]=300, 240, 180, 120, 80, 50}
local outside = {[0]=1400/3, 400, 1000/3, 800/3, 200, 400/3}
local function diameter(s, z, delta, travel)
    local inner, outer = inside[z], outside[z]
    local iz = tonumber(GetCVar("minimapInsideZoom") or "")
    local oz = tonumber(GetCVar("minimapZoom") or "")
    if iz ~= oz and (z == iz or z == oz) then
        s.outdoors = z == oz
    elseif travel > 0.1 and delta > 0 then
        local ratio = travel / delta
        if ratio > inner * .8 and ratio < outer * 1.18 then
            s.outdoors = math.abs(ratio - outer) < math.abs(ratio - inner)
        end
    end
    return s.outdoors and outer or inner
end

local function face()
    local f = GetPlayerFacing and GetPlayerFacing()
    if finite(f) then return f end
end

-- Return movement of the fixed reference on the minimap in east/north
-- yards. The player has moved by the opposite vector. Invalid or replaced
-- references start a new baseline, never a jump to the ping location.
local function displacement(s, facing, travel, maxStep)
    local x, y = Minimap:GetPingPosition()
    local zoom = Minimap:GetZoom()
    local rotate = GetCVar("rotateMinimap") == "1"
    if not finite(x) or not finite(y) or not inside[zoom] or (rotate and not facing) then
        s.x = nil
        return nil, nil, false
    end
    local px, py, oldFacing = s.x, s.y, s.facing
    local continuous = px and s.zoom == zoom and s.rotate == rotate
    s.x, s.y, s.facing, s.zoom, s.rotate = x, y, facing, zoom, rotate
    if not continuous then return nil, nil, true end

    local dx, dy = x - px, y - py
    if rotate then
        -- Facing is counterclockwise from north. Undo the rotation of
        -- BOTH samples to keep a stationary turn from producing movement.
        local c, sn = math.cos(facing), math.sin(facing)
        local pc, ps = math.cos(oldFacing), math.sin(oldFacing)
        local rx = x*c - y*sn - (px*pc - py*ps)
        local ry = x*sn + y*c - (px*ps + py*pc)
        -- Some clients return north-up offsets even with a rotating UI.
        -- Learn this only on a turn with clear evidence for one convention.
        if facing ~= oldFacing then
            local a = math.sqrt(rx*rx + ry*ry) * inside[zoom]
            local b = math.sqrt(dx*dx + dy*dy) * inside[zoom]
            local threshold = travel == 0 and .01 or maxStep
            if a > threshold and b < threshold then s.northUp = true
            elseif b > threshold and a < threshold then s.northUp = false end
        end
        if not s.northUp then dx, dy = rx, ry end
    end
    local length = math.sqrt(dx*dx + dy*dy)
    local scale = diameter(s, zoom, length, travel)
    if length * scale > maxStep then return nil, nil, true end
    return dx * scale, dy * scale, true
end

local function updateFloor(s)
    local p = s.saved
    local zone = GetSubZoneText and GetSubZoneText() or ""
    local mini = GetMinimapZoneText and GetMinimapZoneText() or ""
    local changed = s.zone ~= zone or s.mini ~= mini
    if not changed and p.west == s.lastWest and p.north == s.lastNorth then return end
    s.zone, s.mini, s.lastWest, s.lastNorth = zone, mini, p.west, p.north
    if not p.floorOnly then
        p.floor = floors.Resolve(s.id, p.west, p.north, p.floor, zone, mini, transitions) or p.floor
    end
    if changed and not s.live then
        local room = floors.Room(s.id, zone, mini)
        -- Step the current sample before consulting Current. A room name
        -- can change while the player is still on a surveyed staircase.
        -- Movement offsets cannot reconstruct an unobserved teleport.
        -- Never project sewer coordinates onto a different floor, or
        -- assume that a raid member's kill locates this player.
        if room and room ~= p.floor and not floors.Walkable(s.id, room, p.west, p.north)
           and not (p.west and transitions.Current(s.id, p.west, p.north, room)) then
            transitions.Reset()
            p.floor, p.floorOnly, p.west, p.north = room, true, nil, nil
            s.x, s.trail, s.measured, s.reliable, s.offMap = nil, nil, false, false, nil
        end
    end
end

local function estimate(s, distance, facing)
    if distance <= 0 then return end
    s.reliable = false
    if not facing then s.blocked = true; return end
    local p = s.saved
    local w, n = p.west + math.sin(facing)*distance, p.north + math.cos(facing)*distance
    local fi = floors.Resolve(s.id, w, n, p.floor, s.zone, s.mini, transitions) or p.floor
    if floors.Walkable(s.id, fi, w, n) or transitions.Current(s.id,w,n) then
        p.west, p.north, p.floor = w, n, fi
        s.blocked = nil
    else
        transitions.Reset()
        s.blocked = true
    end
    s.drift = s.drift + distance
end

-- A delayed minimap reading can cover several samples. Keep the short
-- debounce window's headings in case the reference disappears instead.
-- A real delta consumes the whole window without adding the estimates.
local function finishPending(s, useEstimates)
    if not s.pending then return end
    local steps = s.steps
    for i = 1, #steps, 2 do
        if useEstimates then estimate(s, steps[i], steps[i+1]) end
        steps[i], steps[i+1] = nil, nil
    end
    s.pending = nil
end

-- Remember a short approach even when the map is closed. The map can
-- reconstruct the ledge on open without running the pathfinder in the
-- background. This stays in memory for the current visit only.
local function remember(s)
    local p, trail = s.saved, s.trail
    if trail and trail.floor == p.floor then
        local prev = trail[#trail]
        local d2 = (p.west-prev[1])^2 + (p.north-prev[2])^2
        if d2 < 1 then return end
        if d2 > 15^2 then trail = nil end
    else
        trail = nil
    end
    if not trail then
        trail = {floor = p.floor}
        s.trail = trail
    end
    local point = #trail >= 10 and table.remove(trail, 1) or {}
    point[1], point[2] = p.west, p.north
    trail[#trail+1] = point
end

function position.Trail()
    return active and active.trail
end

local function sample(s, dt)
    if UnitIsDeadOrGhost and UnitIsDeadOrGhost("player") then
        finishPending(s, false)
        s.trail = nil
        s.x, s.dead, s.reliable = nil, true, false
        return
    end
    s.dead = false
    local p, facing = s.saved, face()
    local w, n, nativeFloor = s.native()
    local speed = GetUnitSpeed and GetUnitSpeed("player") or 0
    if not finite(speed) or speed < 0 then speed = 0 end
    local travel = speed * math.min(dt, .25)
    local limit = math.max(1, (math.max(speed, s.speed) + 3) * dt * 1.6)
    s.speed = speed
    local dx, dy, valid
    local pending = s.pending or 0
    if s.canRead then dx, dy, valid = displacement(s, facing, travel + pending, limit + pending) end

    local live = finite(w) and finite(n)
    if s.live and not live then s.zone = nil end
    s.live = live
    if s.live then
        finishPending(s, false)
        p.west, p.north, p.floorOnly = w, n, nil
        s.blocked = nil
        s.reliable, s.drift, s.stale, s.missing = true, 0, 0, 0
    elseif p.floorOnly then
        finishPending(s, false)
        updateFloor(s)
        return
    elseif dx and (math.abs(dx) + math.abs(dy) > .001) then
        -- A real displacement also covers strafing and backwards motion.
        finishPending(s, false)
        p.west, p.north = p.west + dx, p.north - dy
        s.blocked = nil
        s.measured, s.reliable = true, s.drift < 4
        s.stale, s.missing = 0, 0
    else
        -- Stillness alone does not indicate failure. Give a passive reference
        -- time to change with movement before considering a single fallback.
        s.missing = valid and 0 or s.missing + dt
        if travel > 0 then
            s.stale = s.stale + dt
            -- Only debounce a continuous, stationary reference. A lost
            -- sample and the next baseline cannot be recovered by a later
            -- delta, even if movement resumes within the debounce window.
            if dx and s.measured and s.stale <= .35 then
                s.steps = s.steps or {}
                local i = #s.steps
                s.steps[i+1], s.steps[i+2] = travel, facing or false
                s.pending = pending + travel
            else
                -- Once the window expires, start afresh so a late
                -- catch-up delta cannot count the same steps twice.
                if s.pending and dx then s.x = nil end
                finishPending(s, true)
                estimate(s, travel, facing)
            end
        else
            finishPending(s, true)
            s.stale = 0
            if not s.offMap or s.offMap < .5 then s.blocked = nil end
        end
        if s.canRead and not p.sent and s.age >= .5 and (s.stale >= .35 or s.missing >= 1) then
            centerPing(s)
        end
    end
    -- Lifts and portals can move between overlapping floors without
    -- changing X/Y. Use an unambiguous client floor on its own footprint.
    if type(nativeFloor) == "table" then
        -- The Upper Spire and Frostwing Halls share Icecrown's level 5.
        -- An overlap still needs the normal movement-based resolver.
        local match
        for _, fi in ipairs(nativeFloor) do
            if floors.Walkable(s.id, fi, w, n) then
                if match then match = nil; break end
                match = fi
            end
        end
        nativeFloor = match
    end
    if nativeFloor and floors.Walkable(s.id, nativeFloor, w, n) then
        if nativeFloor ~= p.floor then transitions.Reset() end
        p.floor = nativeFloor
    else
        updateFloor(s)
    end
    if p.floorOnly then finishPending(s, false); return end
    -- Keep sampling across short gaps and surveyed stairs. Stop routing
    -- from a persistently unmapped estimate or a stuck fallback at a wall.
    if s.live or (not s.blocked and (transitions.Current(s.id, p.west, p.north)
            or floors.Walkable(s.id, p.floor, p.west, p.north))) then
        s.offMap = nil
    else
        s.offMap = (s.offMap or 0) + dt
        if s.offMap >= .5 then
            s.trail, s.reliable = nil, false
            return
        end
    end
    remember(s)
end

local function onUpdate(_, elapsed)
    if guard then
        guard.age = guard.age + elapsed
        if guard.age >= 1 then restore(guard) end
    end
    local s = active
    if not s then return end
    -- A loading screen is not a series of failed passive samples.
    elapsed = math.min(elapsed, .25)
    s.age, s.elapsed = s.age + elapsed, s.elapsed + elapsed
    if s.elapsed >= .05 then
        local dt = s.elapsed
        s.elapsed = 0
        local before = s.reliable and s.saved.floor
        sample(s, dt)
        if before ~= 1 and s.saved.floor == 1 and s.reliable and AzerothRouteInstances and AzerothRouteInstances.exit then
            AzerothRouteInstances:ReachedHub()
        end
    end
end

local function onEvent(_, event, who, x, y)
    local s = active
    if not s then return end
    -- A party ping changes the reference, not the player's location.
    s.x, s.stale, s.missing = nil, 0, 0
    if event == "PLAYER_DEAD" then
        finishPending(s, false)
        transitions.Reset()
        s.trail = nil
        s.dead, s.reliable = true, false
        restore(guard)
    elseif event == "MINIMAP_PING" and s.canRead and ownCenter(who, x, y) then
        -- Preserve the very first step after a confirmed centre ping. This
        -- also works if the UI's sound handler runs before this frame.
        local facing, rotate = face(), GetCVar("rotateMinimap") == "1"
        if not rotate or facing then
            s.x, s.y, s.facing, s.zoom, s.rotate = 0, 0, facing, Minimap:GetZoom(), rotate
        end
    end
end

function position.Stop()
    if not active then return end
    active = nil
    transitions.Start(nil)
    floors.Clear()
    restore(guard)
    driver:SetScript("OnUpdate", nil)
    for _, event in ipairs(events) do driver:UnregisterEvent(event) end
end

function position.Start(id, run, native)
    position.Stop()
    if not floors.Supported(id) then return end
    transitions.Start(id)
    local p = run.indoor
    if type(p) ~= "table" or not AzerothRouteInteriors[id].floors[p.floor]
       or (not p.floorOnly and (not finite(p.west) or not finite(p.north))) then
        local origin = run.origin
        local fi = origin and origin.floor or 1
        local f = AzerothRouteInteriors[id].floors[fi]
        local x, y = origin and origin.x or f.entry[1], origin and origin.y or f.entry[2]
        p = {west = f.west - x*f.size, north = f.north - y*f.size, floor = fi}
        -- The Karazhan service door arrives at the Broken Stair.
        if id == 532 and ((GetSubZoneText and GetSubZoneText() == "The Broken Stair")
            or (GetMinimapZoneText and GetMinimapZoneText() == "The Broken Stair")) then
            p.west, p.north = -1996.85, -11040.1
        end
        run.indoor = p
    end
    active = {id = id, native = native, saved = p, age = 0, elapsed = 0, stale = 0, missing = 0,
              drift = 0, speed = 0, canRead = Minimap and Minimap.GetPingPosition and Minimap.GetZoom and GetCVar}
    if not driver then
        driver = CreateFrame("Frame")
        driver:SetScript("OnEvent", onEvent)
    end
    for _, event in ipairs(events) do driver:RegisterEvent(event) end
    driver:SetScript("OnUpdate", onUpdate)
    sample(active, 0)
end

-- Correct the estimate when a player explicitly chooses an entrance or
-- sets a checkpoint. A boss checklist edit never calls this function.
function position.Anchor(origin)
    local s = active
    if not s or not origin then return end
    finishPending(s, false)
    transitions.Reset()
    local f, p = AzerothRouteInteriors[s.id].floors[origin.floor], s.saved
    p.floor, p.floorOnly = origin.floor, nil
    p.west, p.north = f.west - origin.x*f.size, f.north - origin.y*f.size
    s.trail, s.offMap, s.blocked, s.lastWest, s.lastNorth = nil, nil, nil, nil, nil
    s.x, s.reliable, s.drift, s.measured, s.stale = nil, false, 0, false, 0
end

function position.Get()
    if not active or active.dead then return end
    local p = active.saved
    return p.west, p.north, p.floor, active.reliable
end

-- A raw offset can still be useful to the sampler after the displayed
-- position has become unsafe to route from.
function position.ForRoute()
    if active and not active.dead and active.offMap and active.offMap >= .5 then
        return nil, nil, active.saved.floor
    end
    return position.Get()
end

function position.CanCorrect(fi)
    if not active or active.dead or active.live then return false end
    local room = floors.Room(active.id, active.zone, active.mini)
    return not room or room == fi
end

-- Only a combat-confirmed nearby encounter can correct a fallback estimate.
-- Selecting a skull or witnessing a distant party kill must not move the player.
function position.Encounter(fi, boss)
    local s = active
    if not s or s.dead or s.reliable or s.saved.floorOnly or s.offMap then return end
    local f, p = AzerothRouteInteriors[s.id].floors[fi], s.saved
    local w, n = f.west - boss[3]*f.size, f.north - boss[4]*f.size
    if (p.west-w)^2 + (p.north-n)^2 > 35^2 then return end
    transitions.Reset()
    p.floor = fi
    if s.drift > 4 then
        p.west, p.north, s.drift = w, n, 0
        s.trail = nil
    end
    return true
end
