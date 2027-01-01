-- Local movement hints for the English 3.3.5a client. A spell's range
-- bounds a plausible displacement. Never advance a marker by that range.
local motion = {}
AzerothRouteIndoorMotion = motion
local position = AzerothRouteIndoorPosition
local frame = CreateFrame("Frame")
local tracking, circle, requestedUntil, arrivalUntil
local moves = {
    Blink = {"blink", 20},
    Disengage = {"back", 20},
    Charge = {"target", 30}, -- includes Glyph of Charge
    Intercept = {"target", 30},
    Intervene = {"target", 30},
    Shadowstep = {"target", 30},
    ["Feral Charge - Bear"] = {"target", 30},
    ["Feral Charge - Cat"] = {"target", 30},
}

-- Build 12340 sends unit, English spell name and rank here, without an
-- unambiguous spell ID. Restrict these hints to the player's own casts.
local function succeeded(unit, name)
    if not tracking or unit ~= "player" then return end
    local move = moves[name]
    if move then
        position.Jump(move[1], move[2])
    elseif name == "Demonic Circle: Summon" then
        -- Replacing an old circle while lost must invalidate it too.
        circle = nil
        local w, n, fi = position.Trusted()
        if w and n and fi and GetTime then
            circle = {west=w, north=n, floor=fi, expires=GetTime()+360}
        end
    elseif name == "Demonic Circle: Teleport" then
        if circle and GetTime() < circle.expires then
            position.Jump("circle", 40, circle.west, circle.north, circle.floor)
        else
            circle = nil
            position.Jump("circle", 40)
        end
    end
end

-- Reuse the instance combat listener for spells which may be cast by an
-- NPC. A nearby party member's teleport cannot move this player.
function motion.CombatLog(event, source, dest, spell)
    if not tracking or not spell or not UnitGUID then return end
    if event ~= "SPELL_CAST_SUCCESS" and not (event == "SPELL_AURA_REMOVED" and spell == 48018) then return end
    local player = UnitGUID("player")
    if not player then return end
    if event == "SPELL_AURA_REMOVED" then
        if dest == player then circle = nil end
    elseif spell == 49560 then -- Death Grip's triggered pull, not the initial cast
        if dest == player and source and source ~= player then position.Jump("forced", 30) end
    elseif dest == player or (source == player and (not dest or dest == "" or dest == "0x0000000000000000")) then
        position.Teleport(spell)
    end
end

-- Observe the stock summon prompt while outside as well. A request alone
-- never changes tracking, and nothing here accepts or cancels a summon.
local function accepted()
    local expires = requestedUntil
    requestedUntil = nil
    if not expires or GetTime() >= expires then return end
    arrivalUntil = GetTime() + 30
    -- Same-instance summons may not trigger a loading screen or zone event.
    if tracking then position.Jump("summon") end
end

local function cancelled()
    requestedUntil = nil
end

frame:SetScript("OnEvent", function(_, event, ...)
    if event == "UNIT_SPELLCAST_SUCCEEDED" then
        succeeded(...)
    elseif event == "CONFIRM_SUMMON" then
        local remaining = GetSummonConfirmTimeLeft()
        requestedUntil = remaining and remaining > 0 and GetTime() + remaining or nil
        arrivalUntil = nil
    elseif event == "CANCEL_SUMMON" then
        cancelled()
    end
end)
if hooksecurefunc and ConfirmSummon and GetSummonConfirmTimeLeft and GetTime then
    hooksecurefunc("ConfirmSummon", accepted)
    if CancelSummon then hooksecurefunc("CancelSummon", cancelled) end
    frame:RegisterEvent("CONFIRM_SUMMON")
    frame:RegisterEvent("CANCEL_SUMMON")
end

-- Consume on the next area change, including arrivals at an outdoor stone.
function motion.ConsumeArrival()
    local expires = arrivalUntil
    arrivalUntil = nil
    return expires ~= nil and GetTime() < expires
end

function motion.Died()
    circle, requestedUntil, arrivalUntil = nil, nil, nil
end

function motion.Start(id)
    tracking, circle = id, nil
    frame:RegisterEvent("UNIT_SPELLCAST_SUCCEEDED")
end

function motion.Stop()
    tracking, circle = nil, nil
    frame:UnregisterEvent("UNIT_SPELLCAST_SUCCEEDED")
end
