-- Simulate the 3.3.5a minimap, its normal audible event handler, and
-- automatic positioning with and without rotation. No client required.
local root = arg[1] or "AzerothRoutes/"
local sampler, pings, sounds, zoomEvents
local x, y, facing, speed, nativeWest, nativeNorth, dead, mode, blocked, targeting
local zone, zoom, vars
local function frame()
    return {
        scripts = {}, events = {},
        RegisterEvent = function(self, e) self.events[e] = true end,
        UnregisterEvent = function(self, e) self.events[e] = nil end,
        SetScript = function(self, k, v) self.scripts[k] = v end,
        GetScript = function(self, k) return self.scripts[k] end,
    }
end
function CreateFrame() sampler = frame(); return sampler end
function UnitIsDeadOrGhost() return dead end
function GetCVar(k) return vars[k] end
function SetCVar() error("unexpected settings change") end
function PlaySound() sounds = sounds + 1 end
function GetPlayerFacing() return facing end
function GetUnitSpeed() return speed end
function GetMinimapZoneText() return zone end
function UnitIsUnit(unit) return unit == "raid3" end
function SpellIsTargeting() return targeting end
function InCombatLockdown() return blocked end
local function native() return nativeWest, nativeNorth end
local function audible(_, event)
    if event == "MINIMAP_PING" then PlaySound("MapPing") else zoomEvents = zoomEvents + 1 end
end
local function tick(count, dt)
    for _ = 1, count or 1 do sampler.scripts.OnUpdate(sampler, dt or .1) end
end
local function event(e, ...)
    assert(sampler.events[e])
    sampler.scripts.OnEvent(sampler, e, ...)
end
local function ping(who, u, v)
    x, y = u, v
    event("MINIMAP_PING", who, u, v)
    MinimapPing.scripts.OnEvent(MinimapPing, "MINIMAP_PING", who, u, v)
end
Minimap = {}
function Minimap:GetZoom() return zoom end
function Minimap:GetPingPosition() return x, y end
function Minimap:SetZoom() error("tracking changed minimap zoom") end
function Minimap:PingLocation(u, v)
    assert(self == Minimap and u == 0 and v == 0)
    pings = pings + 1
    if mode == "error" then error("ping unavailable") end
    if mode ~= "async" then ping("player", u, v) end
end

dofile(root .. "InteriorData.lua")
dofile(root .. "IndoorTerrain.lua")
dofile(root .. "IndoorFloors.lua")
dofile(root .. "TransitionData.lua")
dofile(root .. "IndoorTravel.lua")
dofile(root .. "IndoorPaths.lua")
dofile(root .. "IndoorRecovery.lua")
dofile(root .. "IndoorPosition.lua")
dofile(root .. "IndoorRouting.lua")
local pos = AzerothRouteIndoorPosition
local function reset()
    pos.Stop()
    pings, sounds, zoomEvents = 0, 0, 0
    x, y, speed, facing, zoom = .12, .08, 0, 0, 0
    nativeWest, nativeNorth, zone, mode = nil, nil, "", nil
    blocked, targeting, dead = false, false, false
    vars = {minimapInsideZoom="0", minimapZoom="2", rotateMinimap="0"}
    MinimapPing = frame()
    MinimapPing:SetScript("OnEvent", audible)
end
local function at(w, n, fi)
    local west, north, floor = pos.Get()
    assert(math.abs(w-west) < .001 and math.abs(n-north) < .001,
        ("Expected %g, %g. Got %g, %g."):format(w, n, west, north))
    if fi then assert(fi == floor) end
end

-- Replay one short walk at every first entrance, without native X/Y.
-- A single missing sample also invalidates the next relative baseline.
-- Two identical readings followed by a catch-up are a different case.
do
    dofile(root.."FloorArt.lua")
    dofile(root.."WrathData.lua")
    local count = 0
    for id, map in pairs(AzerothRouteInteriors) do
        local f = map.floors[1]
        local w, n = f.west-f.entry[1]*f.size, f.north-f.entry[2]*f.size
        local angle
        for i = 0, 15 do
            local a, clear = i*math.pi/8, true
            for _, d in ipairs({.7, 1.4, 2.31, 3.22}) do
                if not AzerothRouteIndoorFloors.Walkable(id,1,w+d*math.sin(a),n+d*math.cos(a)) then clear = false end
            end
            if clear then angle = a; break end
        end
        assert(angle, map.name)
        for _, kind in ipairs({"continuous", "missing", "delayed", "replaced"}) do
            reset()
            facing = angle
            pos.Start(id, {}, native)
            local u, v = math.sin(angle), math.cos(angle)
            for i, d in ipairs({.7, 1.4, 2.31, 3.22}) do
                speed = i <= 2 and 7 or 9.1
                if i == 2 and kind == "missing" then x,y = nil,nil
                elseif i == 2 and kind == "replaced" then x,y = -.3,.4
                elseif kind ~= "delayed" or i == 1 or i == 4 then x,y = .12+d*u/300, .08-d*v/300 end
                tick()
            end
            at(w+3.22*u, n+3.22*v, 1)
            assert(pos.ForRoute() and pings == 0, map.name)
        end
        -- Same zoom indices. Speed updates one tick before minimap motion
        -- when switching Aspects, mounting, boosting and returning to run.
        reset()
        vars.minimapZoom, facing = "0", angle
        local run, distance = {}, 0
        pos.Start(id, run, native, "entry")
        for _, v in ipairs({7,7,9.1,9.1,9.1,14,14,21,21,7,7}) do
            distance = distance + (speed > 0 and speed or v)*.1
            speed = v
            x,y = .12+distance*math.sin(angle)/300, .08-distance*math.cos(angle)/300
            tick()
            at(w+distance*math.sin(angle), n+distance*math.cos(angle))
        end
        -- Large discontinuity, followed by ordinary walking. A single
        -- good delta cannot validate the old translation.
        pos.Start(id, run, native, "entry")
        speed, x = 0, x+.2
        tick()
        assert(pos.Locating() and not pos.ForRoute() and not pos.Trusted())
        speed, x = 7, x+.7/300
        tick()
        assert(pos.Locating() and not pos.ForRoute() and not pos.Trail())
        for _, reason in ipairs({"summon","unknown"}) do
            run.indoor = {floor=1, west=w, north=n}
            speed = 0
            pos.Start(id, run, function() return nativeWest,nativeNorth,1 end, reason)
            tick(5)
            assert(pos.Locating() and not pos.Get() and not pos.ForRoute(), map.name)
            nativeWest,nativeNorth = w,n
            tick()
            at(w,n,1)
            assert(pos.Trusted() and not pos.Locating())
            pos.Jump("summon")
            tick()
            assert(pos.Locating(), "cached source after accepting a summon")
            nativeWest,nativeNorth = w+.7*math.sin(angle),n+.7*math.cos(angle)
            tick()
            at(nativeWest,nativeNorth,1)
            nativeWest,nativeNorth = nil,nil
        end
        count = count+1
    end
    assert(count == 74)
    print("Passed speed changes, interruptions, unknown starts and summon recovery in all 74 instances.")
end

-- Live X/Y without a floor is ambiguous at the entrance to Shadowfang.
-- A unique floor label can subsequently distinguish the same point.
do
    reset()
    local f = AzerothRouteInteriors[33].floors[1]
    nativeWest,nativeNorth = f.west-f.entry[1]*f.size, f.north-f.entry[2]*f.size
    pos.Start(33, {}, native, "unknown")
    assert(pos.Locating() and not pos.ForRoute())
    zone = f.name
    tick()
    at(nativeWest,nativeNorth,1)
end

-- Run the sampler and matcher together. The second trial loses the
-- origin through sustained drift, without a new visit or a room event.
for _, drifted in ipairs({false, true}) do
    reset()
    local f = AzerothRouteInteriors[389].floors[1]
    local route = AzerothRouteIndoorRouting.Path(389, 1, f.entry[1], f.entry[2], 1, 2)
    local w, n = f.west-f.entry[1]*f.size, f.north-f.entry[2]*f.size
    pos.Start(389, {}, native, drifted and "entry" or "unknown")
    if drifted then
        speed = 7
        for i=1,100 do x = x-.7/300; tick() end
        assert(pos.Locating() and not pos.ForRoute())
    end
    for _, leg in ipairs(route) do
        for i = 3, #leg, 2 do
            local dw, dn = f.west-leg[i]*f.size-w, f.north-leg[i+1]*f.size-n
            local length = math.sqrt(dw*dw+dn*dn)
            local steps = math.ceil(length/.7)
            for j = 1, steps do
                facing, speed = math.atan2(dw,dn), length/(steps*.1)
                w, n = w+dw/steps, n+dn/steps
                x, y = x+dw/steps/300, y-dn/steps/300
                tick()
                local u,v = pos.ForRoute()
                if u then assert((w-u)^2+(n-v)^2 < 4^2, "wrong corridor in Ragefire") end
            end
        end
    end
    assert(pos.ForRoute() and pings == 0, "no automatic position on the way to Taragaman")
end

-- The two teleporter pads are outside the surveyed floor masks. The
-- first measured walk north should restore guidance without a click.
for _, dest in ipairs({{41566,5,200.3,702.22,22}, {41570,7,305.982,603.42,12}}) do
    reset()
    zone = "Karabor Sewers"
    pos.Start(564, {}, native, "entry")
    local sourceW, sourceN = pos.Get()
    local spell, fi, w, n, distance = unpack(dest)
    assert(not pos.Teleport(70781) and pos.Teleport(spell))
    assert(pos.Locating() and not pos.ForRoute() and select(3,pos.Get()) == fi)
    zone = AzerothRouteInteriors[564].floors[fi].name
    tick()
    if fi == 5 then
        -- Movement reaches the minimap a tick after SPELL_CAST_SUCCESS.
        x, y = x+(w-sourceW)/300, y-(n-sourceN)/300
        tick()
    end
    speed = 5
    for i=1,distance*2 do y = y-.5/300; tick() end
    at(w, n+distance, fi)
    assert(pos.ForRoute())
end

for id, spells in pairs({
    [603] = {[64014]=1,[64024]=3,[64025]=4,[64028]=1,[64029]=5,[64030]=2,[64031]=1,[64032]=1,[65042]=5},
    [631] = {[70781]=1,[70856]=1,[70857]=2,[70858]=3,[70859]=4,[70860]=8,[70861]=7},
}) do
    reset()
    pos.Start(id, {}, native, "unknown")
    for spell, plan in pairs(spells) do
        assert(pos.Teleport(spell))
        tick()
        local w,n,fi = pos.Trusted()
        assert(fi == plan and AzerothRouteIndoorFloors.Walkable(id, fi, w,n), spell)
    end
end

-- A shortened Blink is still a real displacement. Accept either order
-- of spell and movement, reject unobserved or implausible destinations.
for _, kind in ipairs({"blink","back","target","forced","circle"}) do
    for _, late in ipairs({true,false}) do
        reset()
        pos.Start(389, {}, native, "entry")
        local w,n = pos.Get()
        local d = kind == "back" and -8 or 8
        if not late then pos.Jump(kind, 20) end
        assert(late or not pos.ForRoute())
        y = y-d/300
        tick()
        if late then pos.Jump(kind,20) end
        at(w,n+d,1)
        assert(pos.ForRoute())
        pos.Jump("circle",40,w,n,1)
        tick()
        at(w,n,1)
        assert(pos.Trusted())
        pos.Jump(kind,20)
        tick(6)
        assert(pos.Locating() and not pos.ForRoute())
    end
end
for _, d in ipairs({-8, 20, 30}) do
    reset()
    pos.Start(389, {}, native, "entry")
    pos.Jump("blink",20)
    y = y-d/300
    tick(3)
    assert(not pos.ForRoute(), "wrong direction, off terrain or beyond range")
end

-- A charge can arrive in several readings that fit the current speed.
do
    reset()
    pos.Start(389, {}, native, "entry")
    local w,n = pos.Get()
    pos.Jump("target",30)
    speed = 16
    for i=1,5 do y = y-1.6/300; tick() end
    at(w,n+8,1)
    assert(pos.ForRoute())
    event("PLAYER_DEAD")
    assert(not pos.Get() and not pos.Trusted())
    speed = 0
    tick()
    assert(pos.Locating())
    nativeWest,nativeNorth = w,n+8
    tick()
    assert(pos.Trusted())
end

-- One missing reading every two seconds used to accumulate a 30-yard
-- error on the walk to Taragaman. Check the return trip as well.
do
    reset()
    x, y = 0, 0
    local f = AzerothRouteInteriors[389].floors[1]
    local routing = AzerothRouteIndoorRouting
    pos.Start(389, {}, native)
    local startW, startN = pos.Get()
    local w, n, step = startW, startN, 0
    for _, target in ipairs({2, 0}) do
        routing.Clear()
        local route = routing.Path(389, 1, (f.west-w)/f.size, (f.north-n)/f.size, 1, target)
        for _, leg in ipairs(route) do
            for i = 3, #leg, 2 do
                local dw, dn = f.west-leg[i]*f.size-w, f.north-leg[i+1]*f.size-n
                local length = math.sqrt(dw*dw+dn*dn)
                local count = math.ceil(length/.7)
                for j = 1, count do
                    facing, speed = math.atan2(dw,dn), length/(count*.1)
                    w, n, step = w+dw/count, n+dn/count, step+1
                    x, y = (w-startW)/300, (startN-n)/300
                    if step%20 == 0 then x,y = nil,nil end
                    tick()
                    at(w,n,1)
                    assert(pos.ForRoute())
                end
            end
        end
    end
    at(startW,startN,1)
    assert(step > 2000 and pings == 0)
end

-- A frozen reference can vanish or resume after the delay window. Keep
-- the old headings exactly once, including a turn before it was lost.
for _, lost in ipairs({true,false}) do
    reset()
    pos.Start(389, {}, native)
    local w,n = pos.Get()
    speed, x, facing = 7, x-.7/300, -math.pi/2
    tick()
    tick()
    facing = 0
    tick()
    if lost then
        x,y = nil,nil
        tick()
        at(w-1.4,n+1.4)
    else
        tick(2)
        at(w-1.4,n+2.1)
        x,y = x-.7/300,y-2.8/300
        tick()
        at(w-1.4,n+2.8)
    end
end

-- A speed-only estimate can get stuck at the edge of the terrain, even
-- though the last accepted point itself is still walkable.
do
    reset()
    x,y = nil,nil
    pos.Start(389, {}, native)
    speed, facing = 7, -math.pi/2
    tick(100)
    speed = 0
    tick()
    assert(pos.Get() and not pos.ForRoute())
    nativeWest,nativeNorth = pos.Get()
    tick()
    assert(pos.ForRoute() and not pos.CanCorrect(1))
end

-- A room label can arrive before the last stale native sample disappears.
-- Keep the room across reload, reject a distant kill, recover on a live fix.
do
    reset()
    local run = {}
    zone = "Karabor Sewers"
    pos.Start(564, run, native)
    nativeWest, nativeNorth = pos.Get()
    zone = "The Temple Summit "
    tick()
    at(nativeWest, nativeNorth, 1)
    nativeWest, nativeNorth = nil,nil
    tick()
    assert(not pos.ForRoute() and select(3,pos.Get()) == 8)
    pos.Start(564, run, native)
    assert(not pos.ForRoute() and not pos.CanCorrect(1) and pos.CanCorrect(8))
    local f = AzerothRouteInteriors[564].floors[8]
    assert(not pos.Encounter(8, f.bosses[1]) and not pos.Trail())
    nativeWest,nativeNorth = f.west-.6792*f.size, f.north-.4373*f.size
    tick()
    at(nativeWest,nativeNorth,8)
    assert(pos.ForRoute() and not pos.CanCorrect(8))
end

-- Open the map after stepping across the projection boundary of a ledge.
-- With no previous map frame the retained approach should still keep us
-- on the 18-yard route instead of jumping to the 432-yard route.
do
    reset()
    local routing, f = AzerothRouteIndoorRouting, AzerothRouteInteriors[389].floors[1]
    local function stand(x, y)
        nativeWest, nativeNorth = f.west - f.size*x, f.north - f.size*y
    end
    local run = {}
    stand(.60828, .47163)
    pos.Start(389, run, native)
    tick(20)
    assert(#pos.Trail() == 1 and not run.indoor.trail)
    local bx, by = .60869, .46989
    stand(bx, by)
    tick()
    for i = 1, 2 do
        routing.Clear()
        assert(routing.Distance(389, 1, bx, by, 1, 1) > 400)
        assert(routing.Path(389, 1, bx, by, 1, 1, pos.Trail()))
        assert(routing.Distance(389, 1, bx, by, 1, 1) < 19)
    end
    for i = 1, 30 do nativeNorth = nativeNorth + 1.1; tick() end
    assert(#pos.Trail() == 10)
    nativeNorth = nativeNorth + 30
    tick()
    assert(#pos.Trail() == 1)
    event("PLAYER_DEAD")
    assert(not pos.Trail())
    routing.Clear()
    pos.Stop()
    assert(not pos.Trail())
end

-- All three pilots track from an arbitrary existing ping. This includes
-- strafing and walking backwards. A pause or zoom change cannot move us.
for _,id in ipairs({389, 543, 532}) do
    reset()
    pos.Start(id, {}, native)
    local w, n = pos.Get()
    tick(30)
    speed = 7
    for i = 1, 100 do x = x - .7 / 300; tick() end
    at(w-70, n)
    if id == 389 then assert(not pos.ForRoute() and not pos.Trail()) end
    for i = 1, 100 do x = x + .7 / 300; tick() end
    at(w, n)
    assert(pos.ForRoute())
    y = y + .7 / 300
    tick()
    at(w, n-.7)
    speed = 0
    vars.minimapInsideZoom, zoom = "4", 4
    x, y = x * 300/80, y * 300/80
    event("MINIMAP_UPDATE_ZOOM")
    tick()
    at(w, n-.7)
    ping("party1", -.35, .1)
    tick()
    at(w, n-.7)
    speed = 7
    x = x + .7/80
    tick()
    at(w+.7, n-.7)
    assert(sounds == 1 and pings == 0)
end

-- A fixed world reference may be returned in view space, or in north-up
-- space even on a rotating client. Turns in place must not cause orbiting.
for _,fixed in ipairs({false, true}) do
    reset()
    vars.rotateMinimap = "1"
    local function offset(east, north)
        local angle = fixed and 0 or facing
        x = (math.cos(angle)*east + math.sin(angle)*north)/300
        y = (math.cos(angle)*north - math.sin(angle)*east)/300
    end
    offset(5, 2)
    pos.Start(389, {}, native)
    local w, n = pos.Get()
    for i = 1, 32 do
        facing = math.pi * i / 64
        offset(5, 2)
        tick()
        at(w, n)
    end
    speed = 7
    for i = 1, 20 do
        offset(5 + .7*i, 2)
        tick()
    end
    at(w+14, n)
    assert(vars.rotateMinimap == "1" and pings == 0)
end

-- Replay the first Ragefire approach on a rotating minimap. The entrance
-- reference goes well beyond the visible rim before the last turn.
do
    reset()
    vars.rotateMinimap, x, y = "1", 0, 0
    pos.Start(389, {}, native)
    local floor = AzerothRouteInteriors[389].floors[1]
    local startW, startN = pos.Get()
    local west, north = startW, startN
    local path = AzerothRouteIndoorRouting.Path(389, 1, floor.entry[1], floor.entry[2], 1, 1)[1]
    for i = 3, #path, 2 do
        local dw = floor.west - floor.size * path[i] - west
        local dn = floor.north - floor.size * path[i+1] - north
        local length = math.sqrt(dw*dw + dn*dn)
        local count = math.ceil(length / .7)
        facing, speed = math.atan2(dw, dn), length / (.1 * count)
        for step = 1, count do
            west, north = west + dw/count, north + dn/count
            local east, up = west-startW, startN-north
            x = (math.cos(facing)*east + math.sin(facing)*up)/300
            y = (math.cos(facing)*up - math.sin(facing)*east)/300
            tick()
            at(west, north, 1)
        end
    end
    assert(pings == 0 and sounds == 0)
end

-- With equal zoom settings, distance per tick identifies the outdoor scale.
reset()
vars.minimapZoom = "0"
pos.Start(543, {}, native)
local w, n = pos.Get()
speed = 7
for i = 1, 10 do y = y - .7 / (1400 / 3); tick() end
at(w, n+7)
assert(pings == 0)

-- No movement is not itself evidence that the client needs a ping.
-- A frozen offset with sustained movement should trigger exactly one.
reset()
x, y = 0, 0
local run = {}
pos.Start(389, run, native)
tick(60)
assert(pings == 0)
speed = 7
tick(2)
assert(pings == 0)
tick(4)
assert(pings == 1 and sounds == 0 and MinimapPing.scripts.OnEvent == audible)
local a, b = pos.Get()
x = x - .7/300
tick()
at(a-.7,b)
ping("player", 0, 0)
assert(sounds == 1, "normal player ping must remain audible")
tick(30)
pos.Start(389, run, native)
tick(30)
assert(pings == 1, "never retry within the same saved run")

-- A loading pause cannot trigger the ping. A centre event establishes
-- the baseline immediately, even if the stock frame receives it first.
reset()
x, y, mode = nil, nil, "async"
local visit = {}
pos.Start(389, visit, native)
tick(1, 8)
assert(pings == 0)
tick(8)
assert(pings == 1)
MinimapPing.scripts.OnEvent(MinimapPing, "MINIMAP_PING", "player", 0, 0)
event("MINIMAP_PING", "player", 0, 0)
local startW, startN = pos.Get()
speed, x, y = 7, 0, .7/300
tick()
at(startW, startN-.7)
assert(sounds == 0 and MinimapPing.scripts.OnEvent == audible)
-- Save and reload in place, then leave and start a genuinely new run.
pos.Stop()
x, y, speed, mode = nil, nil, 0, nil
pos.Start(389, visit, native)
tick(30)
at(startW, startN-.7)
assert(pings == 1)
pos.Stop()
pos.Start(389, {}, native)
tick(30)
assert(pings == 2 and sounds == 0)

-- When delivery is asynchronous, keep other minimap events, teammate
-- pings and off-centre player pings untouched. Only silence our own anchor.
reset()
x, y, mode = nil, nil, "async"
pos.Start(543, {}, native)
tick(12)
assert(pings == 1 and sounds == 0)
MinimapPing.scripts.OnEvent(MinimapPing, "MINIMAP_UPDATE_ZOOM")
ping("party1", 0, 0)
ping("player", -.02, .04)
ping("raid3", 0, 0)
assert(sounds == 2 and zoomEvents == 1 and MinimapPing.scripts.OnEvent == audible)
tick()
local e, f = pos.Get()
ping("party2", .25, -.12)
tick()
at(e, f)
assert(sounds == 3 and pings == 1)

for _,scenario in ipairs({"error","timeout","leave","replaced","death"}) do
    reset()
    x, y, mode = nil, nil, scenario == "error" and "error" or "async"
    pos.Start(532, {}, native)
    tick(12)
    assert(pings == 1)
    local expected = audible
    if scenario == "timeout" then tick(20)
    elseif scenario == "leave" then pos.Stop()
    elseif scenario == "death" then event("PLAYER_DEAD"); assert(not pos.Get())
    elseif scenario == "replaced" then
        expected = function() end
        MinimapPing:SetScript("OnEvent", expected)
        tick(20)
    end
    assert(MinimapPing.scripts.OnEvent == expected, scenario)
    pos.Stop()
    assert(not pos.Get() and not sampler.scripts.OnUpdate and not next(sampler.events))
end

-- Never emit a ping when the client can't guard local sound or the call
-- would interfere with targeting, combat, or death.
reset()
x, y, targeting = nil, nil, true
pos.Start(389, {}, native)
tick(20)
targeting, blocked = false, true
tick(20)
blocked, dead = false, true
tick(20)
dead = false
MinimapPing = nil
tick(20)
assert(pings == 0)
reset()
x, y = nil, nil
MinimapPing:SetScript("OnEvent", nil)
pos.Start(389, {}, native)
tick(20)
assert(pings == 0)

-- Live map data wins. Do not ping or apply a boss correction when
-- precise coordinates are available. WMO labels distinguish stacked floors.
reset()
x, y, speed = nil, nil, 7
nativeWest, nativeNorth, zone = -1911, -11168, "The Menagerie"
pos.Start(532, {}, native)
tick(20)
at(nativeWest, nativeNorth, 5)
zone = "Guardian's Library"
tick()
at(nativeWest, nativeNorth, 7)
pos.Encounter(1, AzerothRouteInteriors[532].floors[1].bosses[1])
at(nativeWest, nativeNorth, 7)
assert(pings == 0)
-- In a group the stock client may give us only an estimate and a
-- minimap room. Honor a new room even when the player has stopped.
reset()
do
    local saved = {indoor = {west = -1980.56, north = -10981.68, floor = 1}}
    zone = "The Gatehouse"
    pos.Start(532, saved, native)
    at(-1980.56, -10981.68, 1)
    zone = "The Grand Ballroom"
    tick()
    at(-1980.56, -10981.68, 2)
    assert(pos.Trail().floor == 2 and #pos.Trail() == 1)
    x, y, speed = nil, nil, 7
    tick()
    at(-1980.56, -10980.98, 2)
end
-- Exercise the position sampler, rendered path and arrow together on a
-- passage which runs off the edge of both cropped plans. Pick one of
-- the two parallel Sethekk approaches and follow it in both directions.
do
    local dir = arg[0]:match("^(.*[/\\])") or ""
    local read = dofile(dir.."support/calibrate.lua")
    local trace = read(dir)[556]["4:5"]
    local routing, travel = AzerothRouteIndoorRouting, AzerothRouteIndoorTravel
    local plans = AzerothRouteInteriors[556].floors
    local function place(w,n)
        nativeWest,nativeNorth = w,n
        tick()
        local west,north,fi = pos.Get()
        return fi,(plans[fi].west-west)/plans[fi].size,(plans[fi].north-north)/plans[fi].size
    end
    local function sample(from,to,step,source,target,index)
        local old, measured = nil,0
        reset()
        nativeWest,nativeNorth = trace[from],trace[from+1]
        pos.Start(556,{indoor={floor=source,west=nativeWest,north=nativeNorth}},native)
        routing.Clear()
        for i=from+step,to,step do
            local w,n=trace[i-step],trace[i-step+1]
            local u,v = trace[i]-w,trace[i+1]-n
            local count = math.ceil(math.sqrt(u*u+v*v)/1.5)
            for j=1,count do
                local x,y = w+j*u/count,n+j*v/count
                local fi,px,py = place(x,y)
                if x>150 and x<210 then
                    assert(fi==source and travel.Current(556,x,y), "lost the passage")
                    if measured==10 then routing.Clear() end -- open the map midway
                    local path = routing.Path(556,fi,px,py,target,index,pos.Trail())
                    assert(path.crossing==target and not path.gap and not path.transfer)
                    local yards,_,east,south = routing.Distance(556,fi,px,py,target,index)
                    assert(yards and east and (target==2 and east<0 or target==1 and east>0))
                    assert(not old or yards<=old+.1,"reversed walking distance on a straight flight")
                    local nextX = path[1][3]
                    assert(nextX and (nextX-px)*east > 0,"dots and tracker disagree")
                    old,measured = yards,measured+1
                    routing.Distance(556,fi,px,py,source,1)
                    assert(routing.Distance(556,fi,px,py,target,index)==yards,"hover changed the crossing")
                end
            end
        end
        assert(measured>25 and select(3,pos.Get())==target,"missing Sethekk landing")
    end
    sample(4,#trace-2,3,1,2,2)
    sample(#trace-2,4,-3,2,1,0)

    -- Turn back before reaching the landing. Standing halfway along an
    -- overlap after a teleport cannot reacquire a trace without an approach.
    reset()
    nativeWest,nativeNorth=trace[4],trace[5]
    pos.Start(556,{},native)
    for i=4,16,3 do place(trace[i],trace[i+1]) end
    for w=145,190 do place(w,39) end
    assert(travel.Current(556,190,39))
    for w=190,145,-1 do place(w,39) end
    for i=16,4,-3 do place(trace[i],trace[i+1]) end
    assert(select(3,pos.Get())==1 and not travel.Current(556,trace[4],trace[5]))
    place(190,39)
    assert(not travel.Current(556,190,39))
    pos.Stop()
end

-- An early room change on a measured staircase is not a teleport.
do
    local dir = arg[0]:match("^(.*[/\\])") or ""
    local traces = dofile(dir.."support/calibrate.lua")(dir)[564]
    local nodes = AzerothRouteLoadIndoorPaths(564).nodes
    local floors = AzerothRouteInteriors[564].floors
    for key, t in pairs(traces) do
        for _, step in ipairs({3,-3}) do
            reset()
            local a,b,first,last = t[2],t[3],4,#t-2
            if step<0 then a,b,first,last = b,a,last,first end
            local from, to = nodes[3*a-2], nodes[3*b-2]
            zone = floors[from].name
            pos.Start(564, {indoor={floor=from,west=t[first],north=t[first+1]}}, native)
            for k=first+step,last,step do
                local u,v = t[k]-t[k-step],t[k+1]-t[k-step+1]
                local distance = math.sqrt(u*u+v*v)
                local count = math.ceil(distance/.7)
                for j=1,count do
                    speed,facing = distance/(count*.1),math.atan2(u,v)
                    x,y = x+u/(300*count),y-v/(300*count)
                    if (k-first-step+j*step/count)/(last-first) >= .9 then zone = floors[to].name end
                    tick()
                    assert(pos.ForRoute(), "Lost stair "..key.." from "..from)
                end
            end
            assert(select(3,pos.Get()) == to, "Missed landing "..key.." from "..from)
            at(t[last],t[last+1])
        end
    end
end

-- With no native or minimap position, supply only a heading and speed
-- for each 100 ms tick. The sampler must keep moving across cropped
-- terrain in either direction without receiving the destination floor.
do
    local dir = arg[0]:match("^(.*[/\\])") or ""
    local read = dofile(dir.."support/calibrate.lua")
    local total = 0
    for id,traces in pairs(read(dir)) do
        local nodes = AzerothRouteLoadIndoorPaths(id).nodes
        for _,t in pairs(traces) do
            for _,step in ipairs({3,-3}) do
                local a,b,first,last = t[2],t[3],4,#t-2
                if step<0 then a,b,first,last = b,a,last,first end
                reset()
                x,y = nil,nil
                local start = {west=t[first],north=t[first+1],floor=nodes[3*a-2]}
                pos.Start(id,{indoor=start},native)
                for k=first+step,last,step do
                    local u,v = t[k]-t[k-step],t[k+1]-t[k-step+1]
                    local distance = math.sqrt(u*u+v*v)
                    if distance>0 then
                        local count = math.ceil(distance/.7)
                        speed,facing = distance/(count*.1),math.atan2(u,v)
                        tick(count)
                    end
                end
                local w,n,fi = pos.Get()
                assert(fi==nodes[3*b-2] and (w-t[last])^2+(n-t[last+1])^2<.01,
                    ("Lost estimated position in map %d from %d to %d"):format(id,a,b))
                total = total+1
            end
        end
    end
    assert(total==248)
end

-- Other maps also get a moving estimate and never send a ping.
reset()
pos.Start(34, {}, native)
local w, n = pos.Get()
x, speed = x - .7/300, 7
tick()
at(w-.7, n, 1)
x, y = nil, nil
tick(30)
assert(pings == 0)
for _,group in ipairs({"party","raid"}) do
    reset()
    function GetNumPartyMembers() return group == "party" and 4 or 0 end
    function GetNumRaidMembers() return group == "raid" and 20 or 0 end
    x, y = nil, nil
    pos.Start(389, {}, native)
    tick(30)
    assert(pos.Get() and pings == 0 and sounds == 0)
end
pos.Start(99999, {}, native)
assert(not pos.Get() and not sampler.scripts.OnUpdate and not next(sampler.events))
print("Passed passive and rotated positioning, native coordinates and silent one-ping fallback.")
