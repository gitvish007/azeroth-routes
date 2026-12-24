-- Loaded with the encounter data on the first indoor boss right-click.
local loot, data = {}, AzerothRouteLootData
AzerothRouteLoot = loot
local width, pageSize, stride = 338, 8, 44
local window, title, count, message, pageText, hovered
local rows, modes, controls = {}, {}, {}
local items, page, pages, difficulty, side, boss, commonOnly
local tip = WorldMapTooltip or GameTooltip

local function label(parent, font, x, y, w, h, align)
    local text = parent:CreateFontString(nil, "OVERLAY", font)
    text:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
    text:SetWidth(w)
    text:SetHeight(h)
    text:SetJustifyH(align or "LEFT")
    return text
end

local function button(x, y, w, text, click, bottom)
    local b = CreateFrame("Button", nil, window, "UIPanelButtonTemplate")
    b:SetPoint("TOPLEFT", window, bottom and "BOTTOMLEFT" or "TOPLEFT", x, -y)
    b:SetWidth(w)
    b:SetHeight(23)
    b:SetText(text)
    b:SetScript("OnClick", click)
    controls[#controls+1] = b
    return b
end

-- Use localized client data when available. Keep the packaged name, slot,
-- quality and levels visible on a fresh install with an empty item cache.
local function populate(row, id)
    local name, link, quality, level, required, kind, subtype, _, equip, icon = GetItemInfo(id)
    local fallback = data.items[id] or {}
    local slot = equip and _G[equip]
    local detail = slot or fallback[3] or subtype or kind or ""
    if slot and subtype and subtype ~= "" and subtype ~= slot and subtype ~= MISCELLANEOUS then
        detail = slot .. "  " .. subtype
    end
    row.item, row.link = id, link
    row.name = name or fallback[1] or ("Item " .. id)
    row.quality, row.detail = quality or fallback[2] or 1, detail
    row.level, row.required = level or fallback[5], required or fallback[6]
    row.source = fallback[7]
    row.title:SetText(row.name)
    local r, g, b = GetItemQualityColor(row.quality)
    row.title:SetTextColor(r, g, b)
    row.border:SetTexture(r, g, b, .9)
    row.info:SetText(detail)
    row.rank:SetText(row.level and row.level > 1 and ("iLvl " .. row.level) or "")
    row.icon:SetTexture(icon or fallback[4] or GetItemIcon(id) or "Interface\\Icons\\INV_Misc_QuestionMark")
end

local function hideItem()
    if not hovered then return end
    window:SetScript("OnUpdate", nil)
    if tip:IsOwned(hovered) then tip:Hide() end
    hovered = nil
end

local function itemTip(row, retry)
    tip:SetOwner(row, side == "LEFT" and "ANCHOR_RIGHT" or "ANCHOR_LEFT")
    tip:ClearLines()
    if row.link then
        tip:SetHyperlink(row.link)
    else
        if not retry then
            -- A single query for this item. Never query the catalog on load.
            pcall(tip.SetHyperlink, tip, "item:" .. row.item .. ":0:0:0:0:0:0:0")
            tip:SetOwner(row, side == "LEFT" and "ANCHOR_RIGHT" or "ANCHOR_LEFT")
            tip:ClearLines()
        end
        local r, g, b = GetItemQualityColor(row.quality)
        tip:AddLine(row.name, r, g, b, true)
        if row.detail ~= "" then tip:AddLine(row.detail, 1, 1, 1, true) end
        if row.level and row.level > 1 then tip:AddLine("Item Level " .. row.level, 1, .82, .38) end
        if row.required and row.required > 1 then tip:AddLine("Requires Level " .. row.required, 1, 1, 1) end
        tip:AddLine(retry and "Hover again to retry." or "Loading item details...", .7, .8, .9)
    end
    if row.source then tip:AddLine(row.source, 1, .68, .28, true) end
    tip:Show()
end

local function inspect(row)
    hideItem()
    hovered = row
    itemTip(row)
    if row.link then return end
    -- Stock 3.3.5a lacks a reliable item-cache event. Poll only while the
    -- queried row owns the tooltip and stop even if the server never replies.
    local elapsed, tries = 0, 0
    window:SetScript("OnUpdate", function(self, dt)
        elapsed = elapsed + dt
        if elapsed < .25 then return end
        if not tip:IsOwned(row) then hideItem(); return end
        elapsed, tries = 0, tries + 1
        if GetItemInfo(row.item) then populate(row, row.item) end
        if row.link or tries >= 16 then
            self:SetScript("OnUpdate", nil)
            itemTip(row, true)
        end
    end)
end

local function draw()
    hideItem()
    pages = math.max(1, math.ceil(#items / pageSize))
    window:SetHeight(86 + stride * math.max(1, math.min(#items, pageSize)) + (pages > 1 and 30 or 0))
    local noun = commonOnly and "common drop" or "item"
    count:SetText(#items .. " " .. noun .. (#items == 1 and "" or "s"))
    message:SetText(#items > 0 and "" or boss.heroic and difficulty == "normal"
        and "This boss appears only on Heroic." or "No boss-specific drops recorded.")
    for i, row in ipairs(rows) do
        local id = items[(page - 1) * pageSize + i]
        if id then
            populate(row, id)
            row:Show()
        else
            row.item, row.link = nil, nil
            row:Hide()
        end
    end
    if pages > 1 then
        pageText:SetText(page .. " / " .. pages)
        window.prev:Show()
        window.next:Show()
        if page > 1 then window.prev:Enable() else window.prev:Disable() end
        if page < pages then window.next:Enable() else window.next:Disable() end
    else
        pageText:SetText("")
        window.prev:Hide()
        window.next:Hide()
    end
end

local function move(delta)
    local index = math.min(pages, math.max(1, page + delta))
    if index ~= page then page = index; draw() end
end

local function wheel(_, direction)
    local row = hovered
    move(direction > 0 and -1 or 1)
    if row and not hovered and row.item then inspect(row) end
end

local function selectMode(mode)
    difficulty, items, page, commonOnly = mode, {}, 1, true
    for name, b in pairs(modes) do
        if mode == name then b:LockHighlight() else b:UnlockHighlight() end
    end
    -- Council encounters and shared chests use one skull. Show each reward
    -- only once even if several members of the encounter can drop it.
    local seen = {}
    for _, npc in ipairs(boss[5]) do
        local entry = data.bosses[npc]
        local list = entry and entry[mode]
        if list and #list > 0 and not entry.commonOnly then commonOnly = false end
        for _, id in ipairs(list or {}) do
            if not seen[id] then items[#items+1], seen[id] = id, true end
        end
    end
    if #items == 0 then commonOnly = false end
    draw()
end

local function createRow(i)
    local row = CreateFrame("Button", nil, window)
    row:SetPoint("TOPLEFT", window, "TOPLEFT", 12, -74 - (i-1)*stride)
    row:SetWidth(width-24)
    row:SetHeight(stride-2)
    local bg = row:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(row)
    bg:SetTexture(.72, .60, .46, i%2 == 1 and .09 or .035)
    row.border = row:CreateTexture(nil, "BORDER")
    row.border:SetPoint("TOPLEFT", row, "TOPLEFT", 4, -3)
    row.border:SetWidth(36)
    row.border:SetHeight(36)
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetPoint("TOPLEFT", row, "TOPLEFT", 5, -4)
    row.icon:SetWidth(34)
    row.icon:SetHeight(34)
    row.icon:SetTexCoord(.06, .94, .06, .94)
    row.title = label(row, "GameFontHighlight", 48, 4, width-78, 16)
    row.info = label(row, "GameFontHighlightSmall", 48, 22, width-141, 15)
    row.info:SetTextColor(.88, .84, .73)
    row.rank = label(row, "GameFontNormalSmall", width-92, 22, 61, 15, "RIGHT")
    row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
    row:SetScript("OnEnter", inspect)
    row:SetScript("OnLeave", function(self) if self == hovered then hideItem() end end)
    row:SetScript("OnClick", function(self)
        if self.link then HandleModifiedItemClick(self.link) end
    end)
    row:EnableMouseWheel(true)
    row:SetScript("OnMouseWheel", wheel)
    rows[i] = row
end

local function build(panel)
    window = CreateFrame("Frame", "AzerothRoutesLootWindow", panel)
    window:Hide()
    window:SetWidth(width)
    window:EnableMouse(true)
    window:EnableMouseWheel(true)
    window:SetScript("OnMouseWheel", wheel)
    window:SetScript("OnHide", hideItem)
    window:SetBackdrop({bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 14,
        insets = {left = 3, right = 3, top = 3, bottom = 3}})
    window:SetBackdropColor(.055, .045, .042, .98)
    window:SetBackdropBorderColor(.92, .72, .39, 1)
    title = label(window, "GameFontNormal", 16, 7, width-56, 34)
    count = label(window, "GameFontHighlightSmall", 16, 42, 123, 23)
    message = label(window, "GameFontHighlight", 14, 74, width-28, stride, "CENTER")
    local close = CreateFrame("Button", nil, window, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", window, "TOPRIGHT", -3, -3)
    close:SetScript("OnClick", function() loot:Close() end)
    controls[1] = close
    modes.normal = button(width-193, 42, 87, "Normal", function() selectMode("normal") end)
    modes.heroic = button(width-101, 42, 87, "Heroic", function() selectMode("heroic") end)
    for i = 1, pageSize do createRow(i) end
    pageText = window:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    pageText:SetPoint("BOTTOM", window, "BOTTOM", 0, 16)
    window.prev = button(12, -33, 36, "<", function() move(-1) end, true)
    window.next = button(width-48, -33, 36, ">", function() move(1) end, true)
end

function loot:Layout()
    if not window or not window:IsShown() then return end
    local level = window:GetParent():GetFrameLevel() + 6
    window:SetFrameLevel(level)
    for _, row in ipairs(rows) do row:SetFrameLevel(level + 1) end
    for _, control in ipairs(controls) do control:SetFrameLevel(level + 1) end
end

function loot:Open(panel, guide, encounter, pin)
    if not window then build(panel) end
    boss = encounter
    side = pin.x >= 495 and "LEFT" or "RIGHT"
    window:ClearAllPoints()
    window:SetPoint("TOP"..side, panel, "TOP"..side, side == "LEFT" and 18 or -18, -62)
    title:SetText(boss[1])
    local dual = next(guide.map.variants) ~= nil
    if dual then
        modes.normal:SetText(guide.id == 249 and "10-player" or "Normal")
        modes.heroic:SetText(guide.id == 249 and "25-player" or "Heroic")
        modes.normal:Show()
        modes.heroic:Show()
    else
        modes.normal:Hide()
        modes.heroic:Hide()
    end
    selectMode(dual and guide:Difficulty() == 2 and "heroic" or "normal")
    window:Show()
    self:Layout()
end

function loot:Close()
    if not window then return end
    hideItem()
    window:Hide()
    boss, items = nil, nil
end
