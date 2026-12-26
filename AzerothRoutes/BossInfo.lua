-- Shared by the map pins and navigation window. Read unit data only on hover.
local info = {}
AzerothRouteBossInfo = info
local stats = AzerothRouteBossStats
local units = {"target", "focus", "mouseover", "boss1", "boss2", "boss3", "boss4"}

-- Read only the hovered encounter. The tooltip never retains a row.
function info.Lookup(npc)
    local block = stats[math.floor(npc / 1000)]
    if not block then return end
    local _, start = block:find("@" .. npc .. "|", 1, true)
    if not start then return end
    local hp, mp, second, third, fourth, name, mesh, icon =
        block:match("(%d+)|(%d+)|(%d*),?(%d*),?(%d*)|([^|]*)|([^|]*)|([^\n]*)", start + 1)
    return {tonumber(hp), tonumber(mp), tonumber(second), name ~= "" and name or nil,
            heroic10 = tonumber(third), heroic25 = tonumber(fourth),
            mesh = mesh ~= "" and mesh or nil, icon = icon ~= "" and icon or nil}
end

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

local function values(tip, row, unit, label)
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
    local suffix = label and (" (" .. label .. ")") or ""
    local line = "|cff80ed98Health  " .. amount(hp or row[1]) .. suffix .. "|r"
    if mana or hasMana then
        line = line .. "    |cff81caffMana  " .. amount(mana or row[2]) .. "|r"
    end
    tip:AddLine(line, 1, 1, 1, true)
end

-- Each tooltip gets one reusable, mouse-transparent portrait. Keep a
-- separate layer over the model while the client loads the creature.
local portraits = {}
local function stopModel(box)
    box.request = nil
    box:SetScript("OnUpdate", nil)
    if box.model then
        box.model:ClearModel()
        box.model:Hide()
    end
end

local function clear(tip)
    local box = portraits[tip]
    if not box or not box.inUse then return end
    box.inUse = false
    stopModel(box)
    box.icon:SetTexture(nil)
    box:Hide()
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
    box.cover = CreateFrame("Frame", nil, box)
    box.cover:EnableMouse(false)
    box.cover:SetPoint("TOPLEFT", box, "TOPLEFT", 3, -3)
    box.cover:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", -3, 3)
    box.icon = box.cover:CreateTexture(nil, "ARTWORK")
    box.icon:SetAllPoints()
    tip:HookScript("OnHide", clear)
    tip:HookScript("OnTooltipCleared", clear)
    return box
end

local function requestModel(box, npc, variant, mesh)
    if not box.model then
        box.model = CreateFrame("PlayerModel", nil, box)
        box.model:EnableMouse(false)
        box.model:SetAllPoints(box.cover)
        box.cover:SetFrameLevel(box.model:GetFrameLevel() + 1)
    end
    -- The tooltip can still be hidden during AddLine. Let the first
    -- visible frame request the creature, with both layers at full alpha.
    local model, age, attempts = box.model, 0, 0
    model:Show()
    local function update(self, elapsed)
        if self.request ~= update then return end
        if attempts > 0 then
            -- ClearModel can leave a previous path behind. Only uncover
            -- a matching mesh, on a later frame after the camera is ready.
            local path = model:GetModel()
            if type(path) == "string" and path:lower():match("([^\\/]+)%.%w+$") == mesh then
                if pcall(model.SetCamera, model, 0) then
                    self.request = nil
                    self:SetScript("OnUpdate", nil)
                    self.cover:Hide()
                else stopModel(self) end
                return
            end
        end
        age = age + elapsed
        if attempts == 0 or (attempts == 1 and age >= .35) then
            attempts, age = attempts + 1, 0
            model:ClearModel()
            local id = attempts == 2 and variant or npc
            if not pcall(model.SetCreature, model, id) then stopModel(self) end
        elseif age >= .75 then stopModel(self) end
    end
    box.request = update
    box:SetScript("OnUpdate", update)
end

local function portrait(tip, npc, unit, variant, row)
    local box = portraits[tip] or createPortrait(tip)
    box.inUse = true
    box:ClearAllPoints()
    if (tip:GetLeft() or 0) >= 46 then
        box:SetPoint("TOPRIGHT", tip, "TOPLEFT", -2, 0)
    else
        box:SetPoint("TOPLEFT", tip, "TOPRIGHT", 2, 0)
    end
    box:Show()
    box.cover:Show()
    -- Gunship health belongs to an invisible unit. Keep the airship icon.
    if row.mesh == "invisiblestalkernoname" then
        box.icon:SetTexture("Interface\\Icons\\" .. row.icon)
        return
    end
    if unit and SetPortraitTexture then
        SetPortraitTexture(box.icon, unit)
        return
    end
    -- Jergosh's custom Orc mesh can render with completely white skin.
    if row.icon == "Jergosh" then
        box.icon:SetTexture("Interface\\AddOns\\AzerothRoutes\\Jergosh")
        return
    end
    box.icon:SetTexture("Interface\\Icons\\" .. row.icon)
    requestModel(box, npc, variant, row.mesh)
end

function info.Add(tip, guide, boss)
    clear(tip)
    if boss.optional and not boss.questOnly then
        local message = guide.id == 532 and "Optional. You can skip this boss for raid progression."
            or "Optional. You can skip this boss and continue."
        tip:AddLine(message, .84, .76, 1, true)
    end
    if boss.access then tip:AddLine(boss[2], 1, .84, .44, true) end
    local face, liveUnit, variant, reference
    local mode, label = guide:Difficulty(boss)
    for _, npc in ipairs(boss[5]) do
        local row = info.Lookup(npc)
        if row then
            -- Mode 2 is Heroic in dungeons and 25 Normal in raids. Some
            -- raid encounters share one template per size across modes.
            local alternate = mode == 2 and row[3] or mode == 3 and row.heroic10
                or mode == 4 and (row.heroic25 or row[3])
            local unit
            if not label then unit = findUnit(guide.map, npc) end
            if not face or (unit and not liveUnit) then
                face, liveUnit, variant, reference = npc, unit, alternate, row
            end
            values(tip, alternate and info.Lookup(alternate) or row, unit, label)
        end
    end
    if face then portrait(tip, face, liveUnit, variant, reference) end
end
