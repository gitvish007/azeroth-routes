-- Never accept a lockout, advance an achievement or move the player to
-- the location of a reported kill. Only the server can identify a save.
local guide = AzerothRouteInstances
local frame, kind, capacity
local events = {
    "INSTANCE_LOCK_START", "INSTANCE_LOCK_STOP", "RAID_INSTANCE_WELCOME", "UPDATE_INSTANCE_INFO", "CHAT_MSG_SYSTEM",
    "PLAYER_TARGET_CHANGED",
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
    if not GetInstanceLockTimeRemaining then return end
    local ok, seconds, previous, count = pcall(GetInstanceLockTimeRemaining)
    if ok and type(seconds) == "number" and seconds > 0 then
        guide:BindLockout(nil)
        if not yes(previous) and GetInstanceLockTimeRemainingEncounter then
            readEncounters(count, GetInstanceLockTimeRemainingEncounter)
        end
        return true
    end
end

-- The ordinary 3.3.5 list identifies a save using the low and high halves
-- of its GUID. Keep them separate to avoid losing digits in a Lua double.
-- Only some clients also return names and individual encounter status.
local function savedLock()
    if not GetNumSavedInstances or not GetSavedInstanceInfo then return end
    local ok, total = pcall(GetNumSavedInstances)
    if not ok or type(total) ~= "number" or total > 256 then return end
    local index, count, key, remaining
    for i = 1, total do
        local success, name, low, reset, difficulty, locked, extended, high, raid, size, _, bosses =
            pcall(GetSavedInstanceInfo, i)
        if not success then return end
        if type(name) == "string" and guide:MatchesInstance(name)
           and difficulty == guide:LockoutDifficulty() and (yes(locked) or yes(extended))
           and type(reset) == "number" and reset > 0
           and (kind == "raid" and yes(raid) or kind == "party" and (raid == false or raid == 0))
           and (not capacity or not size or capacity == size) then
            if index then guide:BindLockout(nil); return end
            index, count, remaining = i, bosses, reset
            if time and type(low) == "number" and low > 0 and type(high) == "number" then
                key = table.concat({guide.id, kind, difficulty, size or capacity or 0, high, low}, ":")
            end
        end
    end
    guide:BindLockout(key, remaining)
    if index and GetSavedInstanceEncounterInfo then readEncounters(count, GetSavedInstanceEncounterInfo, index) end
end

local function checkUnits()
    guide:CheckCorpse("target")
    guide:CheckCorpse("focus")
    guide:CheckCorpse("mouseover")
end

function guide:RequestLockout()
    -- Wait for UPDATE_INSTANCE_INFO. Cached rows may predate a reset.
    local requested = RequestRaidInfo and pcall(RequestRaidInfo)
    if not pendingLock() and not requested then savedLock() end
end

local function onEvent(_, event, unit, sender)
    if event == "CHAT_MSG_MONSTER_YELL" then
        -- Some realms credit the encounter without casting 68184. Tirion
        -- gives this speech only after the entire opposing team has fallen.
        if guide.id == 649 and sender == "Highlord Tirion Fordring"
           and type(unit) == "string" and unit:find("A shallow and tragic victory", 1, true) == 1 then
            guide:ImportDefeats({"Faction Champions"})
        end
    elseif event == "INSTANCE_LOCK_START" then pendingLock()
    elseif event == "INSTANCE_LOCK_STOP" or (event == "RAID_INSTANCE_WELCOME" and guide:MatchesInstance(unit))
       or (event == "CHAT_MSG_SYSTEM" and INSTANCE_SAVED and unit == INSTANCE_SAVED) then
        guide:RequestLockout()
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
    if self.id == 649 then frame:RegisterEvent("CHAT_MSG_MONSTER_YELL") end
    self:RequestLockout()
    checkUnits()
end

function guide:StopLockouts()
    if self.id == 649 then frame:UnregisterEvent("CHAT_MSG_MONSTER_YELL") end
    for _, event in ipairs(events) do frame:UnregisterEvent(event) end
    kind, capacity = nil, nil
end
