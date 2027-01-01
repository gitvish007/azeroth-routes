-- Build 12340. Positions are in yards, positive west and north. A minimap
-- offset is relative to the player, never an absolute dungeon coordinate.
local position = {}
AzerothRouteIndoorPosition = position
local floors = AzerothRouteIndoorFloors
local transitions = AzerothRouteIndoorTravel
local recovery = AzerothRouteIndoorRecovery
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
        s.votes = 0
    elseif travel > 0.1 and delta > 0 and not s.pending and not s.jump and not s.suspect
       and not s.speedChanged then
        local ratio = travel / delta
        -- A speed aura can update a tick ahead of the minimap. Only
        -- change an established scale after three consistent readings.
        local outerMatch = math.abs(ratio/outer-1) < .1
        if outerMatch or math.abs(ratio/inner-1) < .1 then
            s.votes = (s.votes or 0)+1
            if s.outdoors == nil or s.outdoors == outerMatch or s.votes >= 3 then
                s.outdoors, s.votes = outerMatch, 0
            end
        else
            s.votes = 0
        end
    else
        s.votes = 0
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
    return dx * scale, dy * scale, true, length * scale
end

local function resetTrack(s, keepReference)
    transitions.Reset()
    if AzerothRouteIndoorRouting then AzerothRouteIndoorRouting.Clear() end
    if not keepReference then s.x = nil end
    s.pending, s.steps, s.trail, s.blocked, s.offMap = nil, nil, nil, nil, nil
    s.search, s.landing, s.jump, s.suspect = nil, nil, nil, nil
    s.expected = nil
    s.estimatedWindow, s.goodW, s.goodN, s.goodFloor = nil, nil, nil, nil
    s.lastWest, s.lastNorth, s.measured, s.reliable = nil, nil, false, false
    s.stale, s.missing, s.drift, s.votes = 0, 0, 0, 0
end

local function locate(s, fi, keepReference, w, n, radius)
    resetTrack(s, keepReference)
    local p = s.saved
    if #AzerothRouteInteriors[s.id].floors == 1 then fi = 1 end
    -- The last floor is useful for browsing only. With no room cue,
    -- search every floor, including when the saved visit had a marker.
    p.floor, p.floorOnly, p.west, p.north = fi or p.floor, true, nil, nil
    if recovery then s.search = recovery.New(s.id, fi, w, n, radius) end
end

local function place(s, fi, w, n, trusted, keepReference)
    resetTrack(s, keepReference)
    local p = s.saved
    p.floor, p.west, p.north, p.floorOnly = fi, w, n, nil
    s.reliable = trusted
end

local function searchStep(s, dw, dn, measured)
    local landing = s.landing
    if landing then
        landing.w, landing.n = landing.w+dw, landing.n+dn
        landing.distance = landing.distance + math.sqrt(dw*dw+dn*dn)
        if not measured then landing.drift = landing.drift + math.sqrt(dw*dw+dn*dn) end
        if landing.distance > 60 or landing.drift > 3 then
            s.landing = nil
        elseif floors.Walkable(s.id, landing.fi, landing.w, landing.n) then
            place(s, landing.fi, landing.w, landing.n, true, true)
            return true
        end
    end
    if not s.search then return end
    local w, n, fi = recovery.Step(s.search, dw, dn, measured)
    if w then
        place(s, fi, w, n, measured, true)
        return true
    end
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
        if p.floorOnly and room and (not s.search or room ~= s.search.fi) then
            locate(s, room, true)
        elseif room and room ~= p.floor and not floors.Walkable(s.id, room, p.west, p.north)
           and not (p.west and transitions.Current(s.id, p.west, p.north, room)) then
            locate(s, room)
        end
    end
end

local function estimate(s, distance, facing)
    if distance <= 0 then return end
    s.reliable = false
    if not facing then s.blocked = true; return end
    local p = s.saved
    local dw, dn = math.sin(facing)*distance, math.cos(facing)*distance
    if p.floorOnly then return searchStep(s, dw, dn, false) end
    if s.search and searchStep(s, dw, dn, false) then return end
    local w, n = p.west + dw, p.north + dn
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

-- spell_target_position, AzerothCore 7c830e60. Map, plan, west, north.
-- Only an observed cast on this player can identify a destination.
local landings = {
    [41566] = {564, 5, 200.3, 702.22},
    [41570] = {564, 7, 305.982, 603.42},
    [64014] = {603, 1, -92.602, -706.122},
    [64024] = {603, 3, -23.963, 2086.28},
    [64025] = {603, 4, 2569.11, 2518.22},
    [64028] = {603, 1, -12.324, 553.233},
    [64029] = {603, 5, -24.884, 1859.72},
    [64030] = {603, 2, -24.246, 1498.09},
    [64031] = {603, 1, -11.463, 926.292},
    [64032] = {603, 1, -35.38, 131.248},
    [65042] = {603, 5, -11.46, 1854.8},
    [70781] = {631, 1, 2211.47, -17.0711},
    [70856] = {631, 1, 2211.47, -503.593},
    [70857] = {631, 2, 2211.47, -615.146},
    [70858] = {631, 3, 2211.29, -549.073},
    [70859] = {631, 4, 2769.32, 4199.48},
    [70860] = {631, 8, -2124.49, 529.302},
    [70861] = {631, 7, 2565.75, 4356.58},
}

local function leaveOrigin(s)
    -- A map update can arrive after the spell event. Do not immediately
    -- overwrite the destination with a cached native source position.
    if s.live then s.oldW, s.oldN = s.saved.west, s.saved.north end
    s.live = false
end

local function expectedMove(s, w, n)
    if s.saved.west and not s.suspect and not s.offMap then
        return {dx=w-s.saved.west, dy=s.saved.north-n, expires=s.age+.5}
    end
end

function position.Teleport(spell)
    local s, to = active, landings[spell]
    if not s or s.dead or not to or s.id ~= to[1] then return end
    leaveOrigin(s)
    local fi, w, n = to[2], to[3], to[4]
    local expected = expectedMove(s, w, n)
    if floors.Walkable(s.id, fi, w, n) then
        place(s, fi, w, n, true)
    else
        -- Black Temple's pads lie beyond the cropped floor plans.
        -- Carry the reference invisibly until it reaches surveyed ground.
        locate(s, fi)
        s.landing = {fi=fi, w=w, n=n, distance=0, drift=0}
    end
    s.expected = expected
    return true
end

local function acceptJump(s, dx, dy)
    local p, j = s.saved, s.jump
    local distance = math.sqrt(dx*dx+dy*dy)
    if distance < 1 or distance > j.range+2 or not p.west or s.offMap then return end
    if j.kind == "blink" or j.kind == "back" then
        if not j.facing then return end
        local forward = dx*math.sin(j.facing)-dy*math.cos(j.facing)
        if (j.kind == "back" and -forward or forward) < .7*distance then return end
    end
    local w, n = p.west+dx, p.north-dy
    if not floors.Walkable(s.id, p.floor, w, n) then return end
    place(s, p.floor, w, n, s.reliable, true)
    s.measured = true
    return true
end

local function uncertainJump(s, keepReference)
    local p, j = s.saved, s.jump
    -- A bounded move can restrict the search around a known origin.
    -- A summon or unexplained displacement has no such bound.
    if j and j.range and p.west and not s.offMap then
        locate(s, floors.Room(s.id, s.zone, s.mini), keepReference, p.west, p.north, j.range+5)
    else
        locate(s, floors.Room(s.id, s.zone, s.mini), keepReference)
    end
end

function position.Jump(kind, range, w, n, fi)
    local s = active
    if not s or s.dead then return end
    leaveOrigin(s)
    if kind == "summon" then
        locate(s)
    elseif kind == "circle" and fi and floors.Walkable(s.id, fi, w, n) then
        local expected = expectedMove(s, w, n)
        place(s, fi, w, n, true)
        s.expected = expected
    else
        s.expected = nil
        s.jump = {kind=kind, range=range, facing=face(), age=0, dx=0, dy=0}
        local last = s.suspect
        if last then
            if not acceptJump(s, last.dx, last.dy) then uncertainJump(s, true) end
        elseif not s.x then
            uncertainJump(s)
        end
    end
end

function position.Landmark(fi, w, n, radius)
    local s = active
    if not s or s.dead or not s.search or (s.search.fi and s.search.fi ~= fi) then return end
    if not s.search.fi then locate(s, fi, true) end
    recovery.Narrow(s.search, w, n, radius)
end

local function died(s)
    if s.dead then return end
    if AzerothRouteIndoorMotion then AzerothRouteIndoorMotion.Died() end
    s.live, s.oldW, s.oldN = false, nil, nil
    locate(s)
    s.dead, s.zone = true, nil
    restore(guard)
end

-- A valid map projection can still overlap several plans. Without a
-- measured approach, a saved floor is not a tie breaker. Wait for a
-- room, a unique footprint, or a match from the trail.
local function coldPlan(id, w, n, plans)
    if type(plans) == "number" then
        if floors.Walkable(id, plans, w, n) then return plans end
        return
    end
    local room = floors.Room(id, GetSubZoneText and GetSubZoneText(), GetMinimapZoneText and GetMinimapZoneText())
    if room and floors.Walkable(id, room, w, n) then return room end
    local found
    for i=1, plans and #plans or #AzerothRouteInteriors[id].floors do
        local fi = plans and plans[i] or i
        if floors.Walkable(id, fi, w, n) then
            if found then return end
            found = fi
        end
    end
    return found
end

local function sample(s, dt)
    if UnitIsDeadOrGhost and UnitIsDeadOrGhost("player") then
        return died(s)
    end
    s.dead = false
    local p, facing = s.saved, face()
    local w, n, nativeFloor = s.native()
    local speed = GetUnitSpeed and GetUnitSpeed("player") or 0
    if not finite(speed) or speed < 0 then speed = 0 end
    local travel = speed * math.min(dt, .25)
    local limit = math.max(1, (math.max(speed, s.speed) + 3) * dt * 1.6)
    s.speedChanged = s.speed > 0 and math.abs(s.speed-speed) > .1
    s.speed = speed
    local dx, dy, valid, length
    local pending = s.pending or 0
    if s.canRead then dx, dy, valid, length = displacement(s, facing, travel + pending, limit + pending) end

    local live = finite(w) and finite(n)
    if live and s.oldW then
        if w == s.oldW and n == s.oldN then
            live, nativeFloor = false, nil
        else
            s.oldW, s.oldN = nil, nil
        end
    end
    if live and (p.floorOnly or s.jump or s.suspect or s.offMap) then
        nativeFloor = coldPlan(s.id, w, n, nativeFloor)
        live = nativeFloor ~= nil
    end
    if s.live and not live then s.zone = nil end
    s.live = live
    -- A known teleport can be reported before the minimap catches up.
    -- Consume the source-to-pad offset once, only if it agrees with the
    -- observed spell. The destination already accounts for this move.
    local expected = s.expected
    if expected and (live or s.age > expected.expires) then
        s.expected = nil
    elseif expected and length and length > limit+pending
       and (dx-expected.dx)^2 + (dy-expected.dy)^2 <= 5^2 then
        s.expected, dx, dy, length, travel = nil, nil, nil, nil, 0
    end
    if not live then
        if s.jump then
            local j = s.jump
            j.age = j.age + dt
            if not dx then
                -- A change of reference during a spell breaks the link
                -- between the pre-cast location and later movement.
                uncertainJump(s, true)
            else
                j.dx, j.dy = j.dx+dx, j.dy+dy
                -- A charge or pull may span several ordinary readings.
                if length <= limit+pending and j.age < .45 then return end
                if (j.dx*j.dx+j.dy*j.dy < 4^2 and length <= limit+pending)
                   or not acceptJump(s, j.dx, j.dy) then uncertainJump(s, true) end
            end
            dx, dy, pending = nil, nil, 0
            travel = 0
        elseif s.suspect then
            local old = s.suspect
            s.suspect = nil
            -- One corrupt sample followed by a return to the original
            -- reference is recoverable. A permanent offset is not.
            if dx and (dx+old.dx)^2+(dy+old.dy)^2 <= (old.limit+limit+pending)^2 then
                dx, dy = dx+old.dx, dy+old.dy
            else
                uncertainJump(s, true)
                pending = 0
                if length and length > limit then dx, dy = nil, nil end
            end
        elseif length and length > limit+pending and s.estimatedWindow and length <= limit+s.estimatedWindow then
            -- The reference caught up just after we already counted the
            -- frozen interval. Keep only this tick's estimate.
            dx, dy = nil, nil
        elseif length and length > limit+pending then
            s.suspect = {dx=dx, dy=dy, limit=limit}
            return
        end
    end
    s.estimatedWindow = nil
    if s.live then
        if p.floorOnly or s.jump or s.suspect or s.offMap then resetTrack(s, true) end
        finishPending(s, false)
        p.west, p.north, p.floorOnly = w, n, nil
        s.blocked = nil
        s.reliable, s.drift, s.stale, s.missing = true, 0, 0, 0
    elseif dx and (math.abs(dx) + math.abs(dy) > .001) then
        -- A real displacement also covers strafing and backwards motion.
        finishPending(s, false)
        local matched = s.search and searchStep(s, dx, -dy, true)
        if not p.floorOnly and not matched then
            p.west, p.north = p.west + dx, p.north - dy
        end
        s.blocked = nil
        s.measured, s.reliable = true, not p.floorOnly and s.drift < 4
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
                if s.pending and dx then
                    s.x, s.estimatedWindow = nil, s.pending+travel
                end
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
    if live and nativeFloor and floors.Walkable(s.id, nativeFloor, w, n) then
        if nativeFloor ~= p.floor then transitions.Reset() end
        p.floor = nativeFloor
    else
        updateFloor(s)
    end
    if p.floorOnly then return end
    -- Keep sampling across short gaps and surveyed stairs. Stop routing
    -- from a persistently unmapped estimate or a stuck fallback at a wall.
    -- After sustained drift, merely touching another corridor does not
    -- validate the old origin. Keep its raw offsets for a measured return
    -- to the last good point while matching subsequent turns independently.
    local returned = s.goodW and s.goodFloor == p.floor and s.drift < 4
        and (p.west-s.goodW)^2+(p.north-s.goodN)^2 <= 4^2
    if s.live or (not s.blocked and (not s.search or returned) and
        (transitions.Current(s.id, p.west, p.north) or floors.Walkable(s.id, p.floor, p.west, p.north))) then
        s.offMap = nil
        s.search = nil
        s.goodW, s.goodN, s.goodFloor = p.west, p.north, p.floor
    else
        s.offMap = (s.offMap or 0) + dt
        if s.offMap >= .5 then
            if recovery and not s.search then
                s.search = recovery.New(s.id, floors.Room(s.id, s.zone, s.mini))
            end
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
        died(s)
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
    if AzerothRouteIndoorMotion then AzerothRouteIndoorMotion.Stop() end
    active = nil
    transitions.Start(nil)
    floors.Clear()
    restore(guard)
    driver:SetScript("OnUpdate", nil)
    for _, event in ipairs(events) do driver:UnregisterEvent(event) end
end

function position.Start(id, run, native, reason)
    position.Stop()
    if not floors.Supported(id) then return end
    transitions.Start(id)
    local p = run.indoor
    if reason == "entry" or type(p) ~= "table" or not AzerothRouteInteriors[id].floors[p.floor]
       or (not p.floorOnly and (not finite(p.west) or not finite(p.north))) then
        local origin = run.origin
        local fi = origin and origin.floor or 1
        local f = AzerothRouteInteriors[id].floors[fi]
        local x, y = origin and origin.x or f.entry[1], origin and origin.y or f.entry[2]
        p = {west = f.west - x*f.size, north = f.north - y*f.size, floor = fi,
             sent = type(p) == "table" and p.sent or nil}
        -- The Karazhan service door arrives at the Broken Stair.
        if id == 532 and ((GetSubZoneText and GetSubZoneText() == "The Broken Stair")
            or (GetMinimapZoneText and GetMinimapZoneText() == "The Broken Stair")) then
            p.west, p.north = -1996.85, -11040.1
        end
        run.indoor = p
    end
    active = {id = id, native = native, saved = p, age = 0, elapsed = 0, stale = 0, missing = 0,
              drift = 0, speed = 0, canRead = Minimap and Minimap.GetPingPosition and Minimap.GetZoom and GetCVar}
    if reason == "unknown" or reason == "summon" or p.floorOnly then locate(active) end
    if AzerothRouteIndoorMotion then AzerothRouteIndoorMotion.Start(id) end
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
    local f = AzerothRouteInteriors[s.id].floors[origin.floor]
    place(s, origin.floor, f.west-origin.x*f.size, f.north-origin.y*f.size, false)
end

function position.Get()
    if not active or active.dead then return end
    local p = active.saved
    return p.west, p.north, p.floor, active.reliable
end

-- A raw offset can still be useful to the sampler after the displayed
-- position has become unsafe to route from.
function position.Locating()
    local s = active
    return s ~= nil and not s.dead and (s.saved.floorOnly == true or s.jump ~= nil
        or s.suspect ~= nil or (s.offMap or 0) >= .5)
end

function position.ForRoute()
    if position.Locating() then return nil, nil, active.saved.floor end
    return position.Get()
end

function position.Trusted()
    if active and active.reliable and not active.offMap then return position.ForRoute() end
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
    if not s or s.dead or s.reliable or position.Locating() or s.offMap then return end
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
