-- Shared by the map pins and navigation window. Read unit data only on hover.
local info = {}
AzerothRouteBossInfo = info
local stats = AzerothRouteBossStats
local units = {"target", "focus", "mouseover", "boss1", "boss2", "boss3", "boss4"}

local function findUnit(map, npc)
    if not UnitGUID then return end
    for _, unit in ipairs(units) do
        local id = AzerothRouteDungeonRuns.CreatureID(UnitGUID(unit))
        if id and (map.variants[id] or id) == npc then return unit end
    end
end

local function amount(n)
    if n < 1000 then return tostring(n) end
    local unit, scale = "k", 1000
    if n >= 999950 then unit, scale = "m", 1000000 end
    return ("%.1f"):format(math.floor(n * 10 / scale + .5) / 10):gsub("%.0$", "") .. unit
end

local function values(tip, row, unit)
    -- Some servers return a percentage for unseen units. Never substitute
    -- a normalized maximum of 100 for a boss's actual pool.
    local hp = unit and UnitHealthMax and UnitHealthMax(unit)
    if hp and hp <= 100 then hp = nil end
    local mana
    local power = unit and UnitPowerType and UnitPowerType(unit)
    local hasMana = (power == nil or power == 0) and row[2] > 0
    if power == 0 then
        mana = UnitPowerMax and UnitPowerMax(unit, 0) or (UnitManaMax and UnitManaMax(unit))
        if mana and mana <= 100 then mana = nil end
    end
    if row[4] then tip:AddLine(row[4], 1, .86, .58, true) end
    local line = "|cff80ed98Health  " .. amount(hp or row[1]) .. "|r"
    if mana or hasMana then
        line = line .. "    |cff81caffMana  " .. amount(mana or row[2]) .. "|r"
    end
    tip:AddLine(line, 1, 1, 1, true)
end

-- A child of the tooltip follows the cursor and never catches map clicks.
-- Recycle one frame per tooltip and release its model when the tip changes.
local portraits = {}
local function clear(tip)
    local box = portraits[tip]
    if not box or not box.inUse then return end
    box.inUse = false
    box.icon:Hide()
    box.icon:SetTexture(nil)
    if box.model then
        box.model:SetScript("OnUpdate", nil)
        box.model:ClearModel()
        box.model:Hide()
    end
    box:Hide()
    box:SetAlpha(1)
end

local function createPortrait(tip)
    local box = CreateFrame("Frame", nil, tip)
    portraits[tip] = box
    box:SetWidth(42)
    box:SetHeight(42)
    box:EnableMouse(false)
    box:SetBackdrop({bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 10,
        insets = {left = 2, right = 2, top = 2, bottom = 2}})
    box:SetBackdropColor(.06, .05, .04, .96)
    box:SetBackdropBorderColor(.9, .72, .4, 1)
    box.icon = box:CreateTexture(nil, "ARTWORK")
    box.icon:SetPoint("TOPLEFT", box, "TOPLEFT", 3, -3)
    box.icon:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", -3, 3)
    tip:HookScript("OnHide", clear)
    tip:HookScript("OnTooltipCleared", clear)
    return box
end

local function validModel(model)
    local path = model:GetModel()
    return type(path) == "string" and path ~= "" and not path:lower():find("questionmark", 1, true)
end

local function portrait(tip, npc, unit, variant)
    local box = portraits[tip] or createPortrait(tip)
    box.inUse = true
    box:ClearAllPoints()
    if (tip:GetLeft() or 0) >= 46 then
        box:SetPoint("TOPRIGHT", tip, "TOPLEFT", -2, 0)
    else
        box:SetPoint("TOPLEFT", tip, "TOPRIGHT", 2, 0)
    end
    if unit and SetPortraitTexture then
        SetPortraitTexture(box.icon, unit)
        box.icon:Show()
        box:Show()
        return
    end
    -- Jergosh uses a custom-skinned Orc character model. SetCreature can
    -- return a valid mesh with completely white skin for this display.
    if npc == 11518 then
        box.icon:SetTexture("Interface\\AddOns\\AzerothRoutes\\Jergosh")
        box.icon:Show()
        box:Show()
        return
    end
    -- Both callers populate the tooltip before showing it. Let the model's
    -- first visible frame start the request, then set its face camera on a
    -- later frame. SetCreature can do nothing on a 3.3.5a cache miss.
    if not box.model then
        box.model = CreateFrame("PlayerModel", nil, box)
        box.model:EnableMouse(false)
        box.model:SetPoint("TOPLEFT", box, "TOPLEFT", 3, -3)
        box.model:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", -3, 3)
    end
    local model = box.model
    box:SetAlpha(0)
    box:Show()
    model:Show()
    local age, attempts = 0, 0
    local function update(self, elapsed)
        if self:GetScript("OnUpdate") ~= update then return end
        if attempts > 0 and validModel(self) then
            self:SetScript("OnUpdate", nil)
            if pcall(self.SetCamera, self, 0) then box:SetAlpha(1) else clear(tip) end
            return
        end
        age = age + elapsed
        if attempts == 0 or (attempts == 1 and age >= .35) then
            attempts, age = attempts + 1, 0
            -- Clear while visible too. Never accept a previous boss left
            -- on the shared frame when the next creature is unavailable.
            box:SetAlpha(1)
            self:ClearModel()
            local id = attempts == 2 and variant or npc
            if validModel(self) or not pcall(self.SetCreature, self, id) then clear(tip); return end
            box:SetAlpha(0)
        elseif age >= .75 then clear(tip) end
    end
    model:SetScript("OnUpdate", update)
end

function info.Add(tip, guide, boss)
    clear(tip)
    local face, liveUnit, variant
    for _, npc in ipairs(boss[5]) do
        local row = stats[npc]
        if row then
            local heroic = guide:Difficulty(boss) == 2 and row[3]
            if heroic then row = stats[heroic] end
            local unit = findUnit(guide.map, npc)
            if not face or (unit and not liveUnit) then face, liveUnit, variant = npc, unit, heroic end
            values(tip, row, unit)
        end
    end
    if face then portrait(tip, face, liveUnit, variant) end
end
