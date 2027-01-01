-- Movement signals passed to the shared sampler, using build 12340 events.
local root = arg[1] or "AzerothRoutes/"
local frame, hooks, now, remaining = nil, {}, 100, 120
function CreateFrame()
    frame = {
        events = {},
        RegisterEvent = function(self, key) self.events[key] = true end,
        UnregisterEvent = function(self, key) self.events[key] = nil end,
        SetScript = function(self, key, fn) self[key] = fn end
    }
    return frame
end
local function fire(event, ...)
    if frame.events[event] then frame:OnEvent(event, ...) end
end
function GetTime() return now end
function GetSummonConfirmTimeLeft() return remaining end
function ConfirmSummon() error("must not accept a summon") end
function CancelSummon() error("must not decline a summon") end
function hooksecurefunc(key, callback)
    assert((key == "CancelSummon" or key == "ConfirmSummon") and not hooks[key])
    hooks[key] = callback
end
local me, other = "0x0000000000000001", "0x0000000000000002"
function UnitGUID(unit) if unit == "player" then return me end end
local jumps, spells, last, w, n, fi = 0, 0
AzerothRouteIndoorPosition = {
    Jump = function(...) jumps, last = jumps+1, {...} end,
    Trusted = function() return w, n, fi end,
    Teleport = function(id) assert(id == 41566 or id == 41570); spells = spells+1 end,
}
dofile(root.."IndoorMotion.lua")
local motion = AzerothRouteIndoorMotion
local function cast(name) fire("UNIT_SPELLCAST_SUCCEEDED", "player", name, "Rank 1", 127) end
local function accepted()
    fire("CONFIRM_SUMMON")
    hooks.ConfirmSummon()
end

-- Request, cancellation by the player or the server, and natural expiry.
fire("CONFIRM_SUMMON")
assert(not motion.ConsumeArrival())
hooks.CancelSummon()
hooks.ConfirmSummon()
assert(not motion.ConsumeArrival())
fire("CONFIRM_SUMMON")
fire("CANCEL_SUMMON")
hooks.ConfirmSummon()
assert(not motion.ConsumeArrival())
fire("CONFIRM_SUMMON")
now = now + remaining
hooks.ConfirmSummon()
assert(not motion.ConsumeArrival())
accepted()
now = now + 31
assert(not motion.ConsumeArrival())
-- Capture a fresh arrival even when the guide was off before zoning.
accepted()
motion.Stop()
assert(motion.ConsumeArrival() and not motion.ConsumeArrival())
cast("Blink")
assert(jumps == 0)

motion.Start(564)
fire("CONFIRM_SUMMON")
hooks.CancelSummon()
assert(jumps == 0)
accepted()
assert(jumps == 1 and last[1] == "summon" and not last[2] and not last[3])
hooks.ConfirmSummon()
assert(jumps == 1 and motion.ConsumeArrival() and not motion.ConsumeArrival())

-- Rank and cast line are not spell IDs. Never infer the landing from a
-- shared teleport name, an unintended recipient or a failed attempt.
cast("Teleport")
local success = "SPELL_CAST_SUCCESS"
motion.CombatLog("SPELL_CAST_FAILED", me, me, 41566)
motion.CombatLog(success, me, other, 41566)
motion.CombatLog(success, other, other, 41566)
motion.CombatLog(success, other, nil, 41570)
assert(spells == 0)
motion.CombatLog(success, me, nil, 41566)
motion.CombatLog(success, me, "0x0000000000000000", 41566)
motion.CombatLog(success, other, me, 41570)
assert(spells == 3)
motion.CombatLog(success, me, other, 49560)
motion.CombatLog("SPELL_MISSED", other, me, 49560)
assert(jumps == 1)
motion.CombatLog(success, other, me, 49560)
assert(jumps == 2 and last[1] == "forced" and last[2] == 30)

-- Only the local player's successful displacement is a movement hint.
fire("UNIT_SPELLCAST_SUCCEEDED", "raid2", "Blink")
fire("UNIT_SPELLCAST_SUCCEEDED", "pet", "Charge")
fire("UNIT_SPELLCAST_FAILED", "player", "Shadowstep")
fire("UNIT_SPELLCAST_INTERRUPTED", "player", "Demonic Circle: Teleport")
cast("Aspect of the Cheetah")
cast("Aspect of the Pack")
cast("Nitro Boosts")
cast("Sprint")
assert(jumps == 2)
local function check(name, kind, radius)
    local before = jumps
    cast(name)
    assert(jumps == before+1 and last[1] == kind and last[2] == radius, name)
end
check("Blink", "blink", 20)
check("Disengage", "back", 20)
for _, name in ipairs({"Charge", "Intercept", "Intervene", "Feral Charge - Bear",
                       "Feral Charge - Cat", "Shadowstep"}) do
    check(name, "target", 30)
end

local place = "Demonic Circle: Summon"
local function teleport(west, north, floor)
    check("Demonic Circle: Teleport", "circle", 40)
    assert(last[3] == west and last[4] == north and last[5] == floor)
end
teleport()
w, n, fi = -41, 840, 3
cast(place)
now = now+359
teleport(w,n,fi)
now = now+1
teleport()
cast(place)
w, n, fi = -34, 860, 4
cast(place)
fire("UNIT_SPELLCAST_SUCCEEDED", "party2", place)
motion.CombatLog("SPELL_AURA_REMOVED", other, other, 48018)
teleport(w,n,fi)
motion.CombatLog("SPELL_AURA_REMOVED", me, me, 48018)
teleport()
cast(place)
motion.Died()
teleport()
cast(place)
motion.Stop()
motion.CombatLog(success, me, me, 41566)
assert(spells == 3 and not frame.events.UNIT_SPELLCAST_SUCCEEDED)
motion.Start(389)
teleport()
cast(place)
w, n, fi = nil, nil, nil
cast(place)
teleport()

-- An incomplete client API must leave other movement hints working.
GetTime, hooksecurefunc, UnitGUID = nil, nil, nil
dofile(root.."IndoorMotion.lua")
motion = AzerothRouteIndoorMotion
motion.Start(389)
assert(not frame.events.CONFIRM_SUMMON and not motion.ConsumeArrival())
motion.CombatLog(success, me, me, 41570)
assert(spells == 3)
check("Blink", "blink", 20)
print("Passed summon, class movement, circle lifetime and teleport event checks.")
