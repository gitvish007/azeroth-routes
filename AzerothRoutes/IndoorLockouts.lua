-- Evidence for the current visit only. Never accept a lockout, advance an
-- achievement or move the player to the location of a reported kill.
local guide = AzerothRouteInstances
local frame, kind, capacity
local events = {
    "INSTANCE_LOCK_START", "UPDATE_INSTANCE_INFO", "PLAYER_TARGET_CHANGED",
    "PLAYER_FOCUS_CHANGED", "UPDATE_MOUSEOVER_UNIT", "PLAYER_REGEN_ENABLED", "UNIT_FLAGS", "UNIT_HEALTH",
}

local function yes(value) return value == true or value == 1 end

local function readEncounters(count, read, index)
    if type(count) ~= "number" or count < 1 or count > 64 then return end
    local killed = {}
    for i = 1, count do
        local ok, name, _, dead
        if index then ok, name, _, dead = pcall(read, index, i)
        else ok, name, _, dead = pcall(read, i) end
        if ok and yes(dead) and type(name) == "string" and name ~= "" then
            killed[#killed+1] = name
        end
    end
    if #killed > 0 then guide:ImportDefeats(killed) end
end

-- Build 12340 can list individual encounters in an active lock warning.
-- An expired instance offered for extension isn't a confirmed current run.
local function pendingLock()
    if not GetInstanceLockTimeRemaining or not GetInstanceLockTimeRemainingEncounter then return end
    local ok, seconds, previous, count = pcall(GetInstanceLockTimeRemaining)
    if ok and type(seconds) == "number" and seconds > 0 then
        if not yes(previous) then readEncounters(count, GetInstanceLockTimeRemainingEncounter) end
        return true
    end
end

-- Only some clients backport named encounters on saved instances. The
-- second return is a lockout ID, not a map ID. Never infer order from a
-- count, or choose between two possible saves for the same difficulty.
local function savedLock()
    if not GetSavedInstanceEncounterInfo or not GetNumSavedInstances or not GetSavedInstanceInfo then return end
    local ok, total = pcall(GetNumSavedInstances)
    if not ok or type(total) ~= "number" or total > 256 then return end
    local index, count
    for i = 1, total do
        local success, name, _, reset, difficulty, locked, _, _, raid, size, _, bosses =
            pcall(GetSavedInstanceInfo, i)
        if success and type(name) == "string" and guide:MatchesInstance(name)
           and difficulty == guide:Difficulty() and yes(locked) and type(reset) == "number" and reset > 0
           and (kind == "raid" and yes(raid) or kind == "party" and (raid == false or raid == 0))
           and (not capacity or not size or capacity == size) then
            if index then return end
            index, count = i, bosses
        end
    end
    if index then readEncounters(count, GetSavedInstanceEncounterInfo, index) end
end

local function checkUnits()
    guide:CheckCorpse("target")
    guide:CheckCorpse("focus")
    guide:CheckCorpse("mouseover")
end

local function onEvent(_, event, unit)
    if event == "INSTANCE_LOCK_START" then pendingLock()
    elseif event == "UPDATE_INSTANCE_INFO" then
        if not pendingLock() then savedLock() end
    elseif event == "PLAYER_TARGET_CHANGED" then guide:CheckCorpse("target")
    elseif event == "PLAYER_FOCUS_CHANGED" then guide:CheckCorpse("focus")
    elseif event == "UPDATE_MOUSEOVER_UNIT" then guide:CheckCorpse("mouseover")
    elseif event == "PLAYER_REGEN_ENABLED" then checkUnits()
    elseif unit == "target" or unit == "focus" or unit == "mouseover" then guide:CheckCorpse(unit) end
end

function guide:StartLockouts(instanceType, size)
    kind, capacity = instanceType, size
    if not frame then
        frame = CreateFrame("Frame")
        frame:SetScript("OnEvent", onEvent)
    end
    for _, event in ipairs(events) do frame:RegisterEvent(event) end
    -- RequestRaidInfo is asynchronous. An old cached save can still be
    -- visible until UPDATE_INSTANCE_INFO and defeats are never rolled back.
    local requested = RequestRaidInfo and pcall(RequestRaidInfo)
    if not pendingLock() and not requested then savedLock() end
    checkUnits()
end

function guide:StopLockouts()
    for _, event in ipairs(events) do frame:UnregisterEvent(event) end
    kind, capacity = nil, nil
end
