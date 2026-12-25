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
dofile(root .. "IndoorPosition.lua")
dofile(root .. "IndoorPaths.lua")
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
    for i = 1, 100 do x = x + .7 / 300; tick() end
    at(w, n)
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
