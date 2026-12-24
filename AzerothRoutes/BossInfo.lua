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
    box:Hide()
    box:SetAlpha(1)
    box.icon:Hide()
    box.icon:SetTexture(nil)
    if box.model then
        box.model:SetScript("OnUpdate", nil)
        box.model:Hide()
        box.model:ClearModel()
    end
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

local function portrait(tip, npc, unit)
    local box = portraits[tip] or createPortrait(tip)
    clear(tip)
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
    -- SetCreature depends on the 3.3.5a client's cache. Wait briefly for
    -- a real model and omit the frame if the client returns a placeholder.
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
    if not pcall(model.SetCreature, model, npc) then clear(tip); return end
    local age = 0
    model:SetScript("OnUpdate", function(self, elapsed)
        age = age + elapsed
        local path = self:GetModel()
        if type(path) == "string" and path ~= "" and not path:lower():find("questionmark", 1, true) then
            self:SetScript("OnUpdate", nil)
            if pcall(self.SetCamera, self, 0) then box:SetAlpha(1) else clear(tip) end
        elseif age >= .5 then
            clear(tip)
        end
    end)
end

function info.Add(tip, guide, boss)
    local face, liveUnit
    for _, npc in ipairs(boss[5]) do
        local row = stats[npc]
        if row then
            if guide:Difficulty() == 2 and row[3] then row = stats[row[3]] end
            local unit = findUnit(guide.map, npc)
            if not face or (unit and not liveUnit) then face, liveUnit = npc, unit end
            values(tip, row, unit)
        end
    end
    if face then portrait(tip, face, liveUnit) end
end
