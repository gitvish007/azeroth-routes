-- The packed NPC index also tells us which pins support right-click.
local loot, data = {}, AzerothRouteLootData
AzerothRouteLoot = loot
local width, pageSize, stride = 388, 8, 50
local chrome, pager = 94, 32
local window, title, count, message, pageText, hovered, tip, dragging
local rows, modes, controls = {}, {}, {}
local items, page, pages, difficulty, npcs, heroicOnly, tryingOn

function loot:HasLoot(encounter)
    for _, npc in ipairs(encounter[5]) do
        if data.bosses[npc] then return true end
    end
    return false
end

-- Shared encounters are already merged and sorted in the generator.
-- Expand just the selected difficulty without consulting the item cache.
function AzerothRouteLoadLootData(npcs, mode)
    local list = {rates = {}}
    local key = #npcs > 1 and table.concat(npcs, " ") or npcs[1]
    local packed = (#npcs > 1 and data.groups or data.bosses)[key]
    if not packed then return list end
    local pattern = mode == "heroic" and "|(.*)$" or "^([^|]*)"
    -- The generator sorts rates alongside item IDs for each loot source.
    -- The same item may have different odds on another boss or difficulty.
    local rates = data.rates[key]:match(pattern):gmatch("%S+")
    for token in packed:match(pattern):gmatch("%d+") do
        local id = tonumber(token)
        list[#list+1] = id
        list.rates[id] = rates()
    end
    return list
end

-- Decode metadata only for visible rows, with no persistent item cache.
-- A block contains IDs in the same hundred, so this is a bounded lookup.
function loot:ItemInfo(id)
    local block = data.items[math.floor(id / 100)]
    if not block then return end
    local _, offset = block:find("@" .. id .. "|", 1, true)
    if not offset then return end
    local name, quality, slot, icon, level, required, chest =
        block:match("([^|]+)|(%d+)|([^|]+)|([^|]*)|(%d+)|(%d+)|([^\n]*)", offset + 1)
    return name, tonumber(quality), slot, icon ~= "" and ("Interface\\Icons\\" .. icon) or nil,
        tonumber(level), tonumber(required), chest ~= "" and chest or nil
end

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
    local fallback, rarity, category, image, ilvl, minimum, source = loot:ItemInfo(id)
    local slot = equip and _G[equip]
    local detail = slot or category or subtype or kind or ""
    if slot and subtype and subtype ~= "" and subtype ~= slot and subtype ~= MISCELLANEOUS then
        detail = slot .. "  " .. subtype
    end
    row.item, row.link = id, link
    row.name = name or fallback or ("Item " .. id)
    row.quality, row.detail = quality or rarity or 1, detail
    row.level, row.required = level or ilvl, required or minimum
    row.source = source
    row.title:SetText(row.name)
    local r, g, b = GetItemQualityColor(row.quality)
    row.title:SetTextColor(r, g, b)
    row.border:SetTexture(r, g, b, .9)
    row.info:SetText(detail)
    row.rank:SetText(row.level and row.level > 1 and ("iLvl " .. row.level) or "")
    row.icon:SetTexture(icon or image or GetItemIcon(id) or "Interface\\Icons\\INV_Misc_QuestionMark")
end

local function clearRow(row)
    if row.item then
        row.item, row.link, row.name, row.quality, row.detail = nil, nil, nil, nil, nil
        row.level, row.required, row.source = nil, nil, nil
        row.title:SetText("")
        row.info:SetText("")
        row.rank:SetText("")
        row.icon:SetTexture(nil)
    end
    row:Hide()
end

local function hideItem()
    if not hovered then return end
    window:SetScript("OnUpdate", nil)
    if tip:IsOwned(hovered) then tip:Hide(); tip:ClearLines() end
    hovered = nil
end

local function showRate(token)
    local chance, flags = token:match("^(.-)([cvq]*)$")
    tip:AddLine("Estimated drop rate  " .. chance, .45, .91, 1)
    if flags:find("c") then
        tip:AddLine("Per eligible chest", .8, .86, .92)
    elseif flags:find("v") then
        tip:AddLine("Per eligible loot source", .8, .86, .92)
    end
    if flags:find("q") then tip:AddLine("Requires quest eligibility.", .8, .86, .92) end
end

local function itemTip(row, retry)
    local anchor = window:GetCenter() < UIParent:GetWidth()/2 and "ANCHOR_RIGHT" or "ANCHOR_LEFT"
    tip:SetOwner(row, anchor)
    tip:ClearLines()
    if row.link then
        tip:SetHyperlink(row.link)
    else
        if not retry then
            -- A single query for this item. Never query the catalog on load.
            pcall(tip.SetHyperlink, tip, "item:" .. row.item .. ":0:0:0:0:0:0:0")
            tip:SetOwner(row, anchor)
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
    showRate(items.rates[row.item])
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
    window:SetHeight(chrome + stride * math.max(1, math.min(#items, pageSize)) + (pages > 1 and pager or 0))
    count:SetText(#items .. (#items == 1 and " item" or " items"))
    message:SetText(#items > 0 and "" or heroicOnly and difficulty == "normal"
        and "This boss appears only on Heroic." or "No loot listed for this difficulty.")
    for i, row in ipairs(rows) do
        local id = items[(page - 1) * pageSize + i]
        if id then
            populate(row, id)
            row:Show()
        else
            clearRow(row)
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
    difficulty, items, page = mode, AzerothRouteLoadLootData(npcs, mode), 1
    for name, b in pairs(modes) do
        if mode == name then b:LockHighlight() else b:UnlockHighlight() end
    end
    draw()
end

-- The screen anchor survives changing parents and resizing the list.
local function place(x, y)
    window:ClearAllPoints()
    window:SetPoint("TOPLEFT", UIParent, "TOPLEFT", x, -y)
end

local function clickItem(row)
    if not row.link then return end
    tryingOn = IsModifiedClick("DRESSUP") and IsDressableItem(row.link)
    -- Stock 3.3.5 refuses to open side panels over a fullscreen map.
    -- In windowed mode let Blizzard arrange the two panels itself.
    if tryingOn and WorldMapFrame:IsShown() and not UIParent:IsShown()
        and CanOpenPanels() and not UnitIsDead("player") then
        HideUIPanel(WorldMapFrame)
    end
    HandleModifiedItemClick(row.link)
    if not tryingOn then return end
    tryingOn = nil
    if WorldMapFrame:IsShown()
        or window:GetParent() ~= WorldMapFrame or not window:IsShown() then return end
    if not DressUpFrame:IsShown() then loot:Close(); return end

    -- The dressing room replaced the map. Move the same rows and tooltip
    -- to the visible UI so the page and selected difficulty stay intact.
    hideItem()
    window:SetParent(UIParent)
    tip:SetParent(UIParent)
    loot:Layout()
    local scale = DressUpFrame:GetEffectiveScale() / UIParent:GetEffectiveScale()
    local left, right = DressUpFrame:GetLeft(), DressUpFrame:GetRight()
    local x1, x2, top = window:GetLeft(), window:GetRight(), window:GetTop()
    if left and right and x1 and x2 and top and x1 < right * scale and x2 > left * scale then
        local x = right * scale + 12
        if x + width > UIParent:GetWidth() then x = left * scale - width - 12 end
        place(x, UIParent:GetHeight() - top)
    end
end

local function createRow(i)
    local row = CreateFrame("Button", nil, window)
    row:SetPoint("TOPLEFT", window, "TOPLEFT", 12, -82 - (i-1)*stride)
    row:SetWidth(width-24)
    row:SetHeight(stride-2)
    local bg = row:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(row)
    bg:SetTexture(.72, .60, .46, i%2 == 1 and .09 or .035)
    row.border = row:CreateTexture(nil, "BORDER")
    row.border:SetPoint("TOPLEFT", row, "TOPLEFT", 4, -3)
    row.border:SetWidth(42)
    row.border:SetHeight(42)
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetPoint("TOPLEFT", row, "TOPLEFT", 5, -4)
    row.icon:SetWidth(40)
    row.icon:SetHeight(40)
    row.icon:SetTexCoord(.06, .94, .06, .94)
    row.title = label(row, "GameFontHighlight", 56, 6, width-86, 17)
    row.info = label(row, "GameFontHighlightSmall", 56, 26, width-149, 16)
    row.info:SetTextColor(.88, .84, .73)
    row.rank = label(row, "GameFontNormalSmall", width-92, 26, 61, 16, "RIGHT")
    row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
    row:SetScript("OnEnter", inspect)
    row:SetScript("OnLeave", function(self) if self == hovered then hideItem() end end)
    row:SetScript("OnClick", clickItem)
    row:EnableMouseWheel(true)
    row:SetScript("OnMouseWheel", wheel)
    rows[i] = row
end

local function stopDrag()
    if not dragging then return end
    dragging = nil
    window:StopMovingOrSizing()
    window:SetUserPlaced(false)
    local left, top = window:GetLeft(), window:GetTop()
    if left and top then place(left, UIParent:GetHeight() - top) end
end

local function build(panel, pin)
    -- Fullscreen maps hide UIParent in 3.3.5. Inherit visibility from the
    -- outer map, but anchor to the screen so the window can move anywhere.
    window = CreateFrame("Frame", "AzerothRoutesLootWindow", WorldMapFrame)
    window:Hide()
    window:SetWidth(width)
    window:SetMovable(true)
    window:SetClampedToScreen(true)
    window:EnableMouse(true)
    window:EnableMouseWheel(true)
    window:SetScript("OnMouseWheel", wheel)
    window:SetScript("OnHide", function() stopDrag(); hideItem() end)
    -- Switching to the outdoor map keeps this frame open. Dismissing
    -- the map entirely releases the list unless a try-on needs it.
    WorldMapFrame:HookScript("OnHide", function()
        if not tryingOn and not WorldMapFrame.blockWorldMapUpdate and window:GetParent() == WorldMapFrame then
            loot:Close()
        end
    end)
    if DressUpFrame then
        DressUpFrame:HookScript("OnHide", function()
            if window:GetParent() == UIParent then loot:Close() end
        end)
    end
    -- Prefer space outside the windowed map. When maximized, start opposite
    -- the selected skull. Subsequent selections preserve the user's anchor.
    local screen = UIParent:GetWidth()
    local scale = (panel:GetEffectiveScale() or 1) / (UIParent:GetEffectiveScale() or 1)
    local left = (panel:GetLeft() or 0)*scale - width - 12
    local right = (panel:GetRight() or screen)*scale + 12
    local x = pin.x >= 495 and 18 or screen-width-18
    if left >= 0 and (pin.x >= 495 or right + width > screen) then x = left
    elseif right + width <= screen then x = right end
    local fullHeight = chrome + pageSize*stride + pager
    place(x, math.max(16, (UIParent:GetHeight() - fullHeight)/2))

    -- The stock map clears its own tooltip when zooming or changing zones.
    -- A private item tooltip survives these changes without covering inputs.
    tip = CreateFrame("GameTooltip", "AzerothRoutesLootTooltip", WorldMapFrame, "GameTooltipTemplate")
    tip:EnableMouse(false)
    tip:SetClampedToScreen(true)
    tip:Hide()
    window:SetBackdrop({bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 14,
        insets = {left = 3, right = 3, top = 3, bottom = 3}})
    window:SetBackdropColor(.055, .045, .042, .98)
    window:SetBackdropBorderColor(.92, .72, .39, 1)
    local header = CreateFrame("Button", nil, window)
    header:SetPoint("TOPLEFT", window, "TOPLEFT", 6, -5)
    header:SetWidth(width-44)
    header:SetHeight(40)
    header:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
    header:RegisterForDrag("LeftButton")
    header:SetScript("OnDragStart", function()
        dragging = true
        window:StartMoving()
    end)
    header:SetScript("OnDragStop", stopDrag)
    title = label(header, "GameFontNormalLarge", 10, 0, width-56, 40)
    count = label(window, "GameFontHighlight", 16, 50, 123, 23)
    message = label(window, "GameFontHighlight", 14, 82, width-28, stride, "CENTER")
    local close = CreateFrame("Button", nil, window, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", window, "TOPRIGHT", -3, -3)
    close:SetScript("OnClick", function() loot:Close() end)
    controls[1], controls[2] = close, header
    modes.normal = button(width-193, 50, 87, "Normal", function() selectMode("normal") end)
    modes.heroic = button(width-101, 50, 87, "Heroic", function() selectMode("heroic") end)
    for i = 1, pageSize do createRow(i) end
    pageText = window:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    pageText:SetPoint("BOTTOM", window, "BOTTOM", 0, 16)
    window.prev = button(12, -33, 36, "<", function() move(-1) end, true)
    window.next = button(width-48, -33, 36, ">", function() move(1) end, true)
end

function loot:Layout()
    if not window or not window:IsShown() then return end
    local level = (WORLDMAP_POI_FRAMELEVEL or 100) + 10
    local scale = (UIParent:GetEffectiveScale() or 1) / (window:GetParent():GetEffectiveScale() or 1)
    window:SetScale(scale)
    tip:SetScale(scale)
    window:SetFrameStrata("FULLSCREEN_DIALOG")
    window:SetFrameLevel(level)
    for _, row in ipairs(rows) do row:SetFrameLevel(level + 1) end
    for _, control in ipairs(controls) do control:SetFrameLevel(level + 1) end
    tip:SetFrameStrata("TOOLTIP")
    tip:SetFrameLevel(level + 2)
end

function loot:Open(panel, guide, encounter, pin)
    if not self:HasLoot(encounter) then return false end
    if not window then build(panel, pin) end
    -- The loot window can outlive an instance preview. Keep only the
    -- IDs needed by the difficulty buttons, not its encounter record.
    npcs, heroicOnly = encounter[5], encounter.heroic
    title:SetText(encounter[1])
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
    selectMode(dual and guide:Difficulty(encounter) == 2 and "heroic" or "normal")
    window:Show()
    self:Layout()
    return true
end

function loot:Close()
    if not npcs then return end
    hideItem()
    window:Hide()
    if window:GetParent() == UIParent then
        window:SetParent(WorldMapFrame)
        tip:SetParent(WorldMapFrame)
    end
    for _, row in ipairs(rows) do clearRow(row) end
    title:SetText("")
    npcs, heroicOnly, items = nil, nil, nil
end
