-- Draw the instance guide inside the regular map. Coordinates are fractions
-- of the original north-up plan, even when we trim its top/bottom margins.
local view = {}
AzerothRouteInstanceMap = view
local guide, routing = AzerothRouteInstances, AzerothRouteIndoorRouting
local panel, switch, plan, terrain, title, menu, heading, objective, status
local player, followButton, manualFloor, focus, reset
local pins, dots = {}, {}
local height, side, top = 580, 580, 0
local gold, ivory, muted = {1, .8, .26}, {.96, .94, .85}, {.68, .75, .79}
local lastFloor, lastX, lastY, lastDraw, sinceUpdate

local function box(parent, w, h, x, y, kind, template)
    local frame = CreateFrame(kind or "Frame", nil, parent, template)
    frame:SetWidth(w)
    frame:SetHeight(h)
    frame:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
    return frame
end

local function fill(parent, layer, r, g, b, a, inset)
    local tex = parent:CreateTexture(nil, layer)
    inset = inset or 0
    tex:SetPoint("TOPLEFT", parent, "TOPLEFT", inset, -inset)
    tex:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", -inset, inset)
    tex:SetTexture(r, g, b, a)
    return tex
end

local function text(parent, x, y, w, h, font, color, justify)
    local label = parent:CreateFontString(nil, "OVERLAY", font or "GameFontHighlight")
    label:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
    label:SetWidth(w)
    label:SetHeight(h)
    label:SetJustifyH(justify or "LEFT")
    label:SetTextColor(unpack(color or ivory))
    return label
end

local function hideTip()
    (WorldMapTooltip or GameTooltip):Hide()
end

local function hover(self)
    local tip = WorldMapTooltip or GameTooltip
    tip:SetOwner(self, "ANCHOR_CURSOR")
    tip:ClearLines()
    tip:AddLine(self.boss[1], 1, .83, .36, true)
    if guide:Done(self.boss) then
        tip:AddLine("Defeated this run", .45, 1, .8)
        tip:AddLine("Right-click to reopen.", .8, .84, .88)
    else
        if self.credit then tip:AddLine("Required for achievement credit", 1, .37, .31) end
        tip:AddLine(self.boss[2], 1, 1, 1, true)
        tip:AddLine("Left-click to route. Right-click to mark defeated.", .75, .85, .93, true)
    end
    tip:Show()
end

local function choose(self, button)
    hideTip()
    if button == "RightButton" then guide:Toggle(guide.floor, self.index)
    else guide:Target(guide.floor, self.index) end
end

-- Use the client's skull and cross from its built-in raid marker sheet.
local function icon(parent, layer, x, y, size)
    local tex = parent:CreateTexture(nil, layer)
    tex:SetPoint("CENTER", parent, x and "TOPLEFT" or "CENTER", x or 0, -(y or 0))
    tex:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcons")
    tex:SetWidth(size)
    tex:SetHeight(size)
    return tex
end

local function symbol(texture, defeated, credit)
    SetRaidTargetIconTexture(texture, defeated and 7 or 8)
    if credit and not defeated then texture:SetVertexColor(1, .12, .09, 1)
    else texture:SetVertexColor(1, 1, 1, 1) end
end

local function glow(pin, layer, r, g, b)
    local tex = pin:CreateTexture(nil, layer)
    tex:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
    tex:SetBlendMode("ADD")
    tex:SetVertexColor(r, g, b)
    tex:SetWidth(54)
    tex:SetHeight(54)
    tex:SetPoint("CENTER")
    return tex
end

local function showBoss(n, index, boss)
    local pin = pins[n]
    if not pin then
        pin = box(plan, 30, 30, 0, 0, "Button")
        pin:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        pin:SetScript("OnEnter", hover)
        pin:SetScript("OnLeave", hideTip)
        pin:SetScript("OnClick", choose)
        pin.shadow = icon(pin, "BACKGROUND", nil, nil, 34)
        pin.shadow:SetVertexColor(.04, .05, .06, .95)
        pin.icon = icon(pin, "ARTWORK", nil, nil, 28)
        pin.selected = glow(pin, "OVERLAY", .1, .95, 1)
        glow(pin, "HIGHLIGHT", 1, .87, .51)
        pins[n] = pin
    end
    local done = guide:Done(boss)
    pin.boss, pin.index = boss, index
    pin.credit = AzerothRouteDungeonRuns.IsCreditBoss(guide.id, boss)
    local size = done and 36 or pin.credit and 31 or 28
    pin.icon:SetWidth(size)
    pin.icon:SetHeight(size)
    pin.shadow:SetWidth(size + 5)
    pin.shadow:SetHeight(size + 5)
    SetRaidTargetIconTexture(pin.shadow, done and 7 or 8)
    symbol(pin.icon, done, pin.credit)
    if boss == guide.boss then pin.selected:Show() else pin.selected:Hide() end
    -- Separate crowded hit areas while keeping the true encounter location
    -- in the graph. The final dots connect to the displayed icon.
    local px, py = boss[3] * side, (boss[4] - top) * side
    local x, y = px, py
    for step = 1, 64 do
        local free = x >= 16 and y >= 16 and x <= side - 16 and y <= height - 16
        for other = 1, n - 1 do
            if math.abs(pins[other].x - x) < 31 and math.abs(pins[other].y - y) < 31 then free = false end
        end
        if free then break end
        local radius = math.ceil(step / 8) * 32
        x = px + radius * math.cos(step * math.pi / 4)
        y = py + radius * math.sin(step * math.pi / 4)
    end
    pin.x, pin.y = x, y
    pin:ClearAllPoints()
    pin:SetPoint("CENTER", plan, "TOPLEFT", x, -y)
    pin:Show()
    return pin
end

local targetPin
local function dot(n, x, y, kind)
    if x < 0 or x > side or y < 0 or y > height then return n end
    n = n + 1
    local d = dots[n]
    if not d then
        d = plan:CreateTexture(nil, "ARTWORK")
        d:SetWidth(5)
        d:SetHeight(5)
        dots[n] = d
    end
    if kind then d:SetTexture(1, .69, .12, 1) else d:SetTexture(.22, .96, 1, 1) end
    d:ClearAllPoints()
    d:SetPoint("CENTER", plan, "TOPLEFT", x, -y)
    d:Show()
    return n
end

local function drawRoute(fi, x, y)
    lastFloor, lastX, lastY, lastDraw = fi, x, y, 0
    local path = guide.boss and routing.Path(guide.id, fi, x, y, guide.targetFloor, guide.targetIndex)
    local used, exit = 0
    for _, leg in ipairs(path or {}) do
        if leg.floor == guide.floor then
            if leg.exit then exit = exit or leg.exit end
            if leg == path[#path] and targetPin then
                leg[#leg+1], leg[#leg+2] = targetPin.x / side, top + targetPin.y / side
            end
            local gap = 0
            for i = 3, #leg, 2 do
                local ax, ay = leg[i-2] * side, (leg[i-1] - top) * side
                local dx, dy = leg[i] * side - ax, (leg[i+1] - top) * side - ay
                local length = math.sqrt(dx*dx + dy*dy)
                while gap < length do
                    used = dot(used, ax + gap*dx/length, ay + gap*dy/length, leg.kind)
                    gap = gap + (leg.kind and 15 or 9)
                end
                gap = gap - length
            end
        end
    end
    for i = used + 1, #dots do dots[i]:Hide() end
    if not guide.boss then status:SetText("Right-click an X to reopen a boss.")
    elseif path and path.gap then status:SetText("Amber dots indicate direction across an unmapped gap.")
    elseif path and path.transfer then status:SetText("Take the lift between floors.")
    elseif exit then status:SetText("Continue to " .. guide.map.floors[exit].name)
    elseif guide.floor ~= guide.targetFloor then status:SetText("Target on " .. guide.map.floors[guide.targetFloor].name)
    elseif not path then status:SetText("Waiting for player position")
    else status:SetText("Click a skull to route. Right-click to mark defeated.") end
end

local function floorMenu()
    if not guide:Active() then return end
    for fi, floor in ipairs(guide.map.floors) do
        local item = UIDropDownMenu_CreateInfo()
        item.text, item.checked = floor.name, fi == guide.floor
        item.func = function() guide:Browse(fi) end
        UIDropDownMenu_AddButton(item)
    end
end

-- The 3.3.5a world map resets its button to level 90 and POIs to 100.
-- Keep controls close to the POIs. At very high levels child frames can
-- end up underneath their own opaque panel, especially in windowed mode.
local function setLevel(frame, level)
    if frame and frame:GetFrameLevel() ~= level then frame:SetFrameLevel(level) end
end

local function layout()
    if not guide:Active() then return end
    local scale = math.min(WorldMapButton:GetWidth() / 1002, WorldMapButton:GetHeight() / 668)
    if scale > 0 and scale ~= panel:GetScale() then panel:SetScale(scale) end
    setLevel(panel, (WORLDMAP_POI_FRAMELEVEL or 100) + 5)
    local content = panel:GetFrameLevel() + 1
    setLevel(plan, content)
    setLevel(menu, content)
    setLevel(AzerothRoutesFloorMenuButton, content + 1)
    setLevel(focus, content)
    setLevel(followButton, content)
    setLevel(reset, content)
    for _, pin in ipairs(pins) do
        setLevel(pin, content + (pin.boss == guide.boss and 2 or 1))
    end
    setLevel(player, content + 3)
    setLevel(switch, content + 4)
end

-- Keep the player above boss pins without intercepting clicks. The atlas is
-- north-up even if the player's minimap rotates. The sprite sheet runs clockwise.
local function drawPlayer(fi, x, y, facing)
    if fi ~= guide.floor or not x or not y or not facing or x < 0 or x > 1 or y < top or y > top + height / side then
        if player then player:Hide() end
        return
    end
    if not player then
        player = CreateFrame("Frame", nil, plan)
        player:SetWidth(34)
        player:SetHeight(34)
        player:SetFrameLevel(plan:GetFrameLevel() + 3)
        player:EnableMouse(false)
        player.arrow = player:CreateTexture(nil, "OVERLAY")
        player.arrow:SetAllPoints(player)
        player.arrow:SetTexture("Interface\\AddOns\\AzerothRoutes\\Pointer")
    end
    local px, py = x * side, (top - y) * side
    if player.x ~= px or player.y ~= py then
        player:ClearAllPoints()
        player:SetPoint("CENTER", plan, "TOPLEFT", px, py)
        player.x, player.y = px, py
    end
    local index = math.floor(-facing * 8 / math.pi + .5) % 16
    if player.index ~= index then
        local col, row = index % 8, math.floor(index / 8)
        player.arrow:SetTexCoord(col / 8, (col + 1) / 8, row / 2, (row + 1) / 2)
        player.index = index
    end
    player:Show()
end

-- Reuse dots. Recalculate only after movement, a changed target or a floor
-- switch. Turning in place updates the arrow without rebuilding a path.
local function updatePlayer(_, elapsed)
    sinceUpdate, lastDraw = sinceUpdate + elapsed, lastDraw + elapsed
    if sinceUpdate < .05 then return end
    sinceUpdate = 0
    if not guide:Active() then return end
    local fi, x, y, facing = guide:PlayerPosition()
    if fi and not manualFloor and fi ~= guide.floor then view:Refresh(); return end
    drawPlayer(fi, x, y, facing)
    if fi ~= lastFloor or (fi and lastDraw >= .15 and ((x-lastX)^2 + (y-lastY)^2)*side^2 >= .45^2) then
        drawRoute(fi, x, y)
    end
end

function view:ManualFloor(fi)
    manualFloor = fi
end

local function build()
    panel = CreateFrame("Frame", "AzerothRoutesInstancePanel", WorldMapButton)
    panel:SetWidth(1002)
    panel:SetHeight(668)
    panel:SetPoint("CENTER", WorldMapButton, "CENTER", 0, 0)
    panel:EnableMouse(true)
    panel:Hide()
    fill(panel, "BACKGROUND", .04, .064, .08, 1)
    fill(panel, "BORDER", .075, .115, .135, 1, 3)
    title = text(panel, 18, 3, 302, 38, "GameFontNormalLarge", gold)
    plan = box(panel, side, height, 0, 0, "Button")
    terrain = panel:CreateTexture(nil, "ARTWORK")
    terrain:SetAllPoints(plan)
    plan:RegisterForClicks("LeftButtonUp")
    plan:SetScript("OnClick", function(self)
        if guide:Automatic() then return end
        local x, y = GetCursorPosition()
        local scale = self:GetEffectiveScale()
        guide:Checkpoint((x / scale - self:GetLeft()) / side, top + (self:GetTop() - y / scale) / side)
    end)

    menu = CreateFrame("Frame", "AzerothRoutesFloorMenu", panel, "UIDropDownMenuTemplate")
    menu:SetPoint("TOPRIGHT", panel, "TOPRIGHT", 0, -6)
    UIDropDownMenu_SetWidth(menu, 220)
    UIDropDownMenu_Initialize(menu, floorMenu)
    followButton = box(panel, 109, 23, 640, 10, "Button", "UIPanelButtonTemplate")
    followButton:SetText("Follow player")
    followButton:SetScript("OnClick", function() view:Open() end)
    focus = box(panel, 310, 32, 324, 5, "Button")
    fill(focus, "HIGHLIGHT", 1, .84, .46, .12)
    objective = text(focus, 0, 0, 310, 32, "GameFontNormal", {.38, .94, 1}, "CENTER")
    focus:SetScript("OnClick", function()
        if guide.targetFloor and guide.targetFloor ~= guide.floor then guide:Browse(guide.targetFloor)
        else view:Open() end
    end)

    heading = text(panel, 146, 625, 112, 38, "GameFontHighlightSmall", ivory)
    symbol(icon(panel, "OVERLAY", 266, 644, 21), false, true)
    text(panel, 280, 625, 104, 38, "GameFontHighlightSmall", ivory):SetText("Achievement")
    symbol(icon(panel, "OVERLAY", 382, 644, 22), true, false)
    text(panel, 397, 625, 75, 38, "GameFontHighlightSmall", ivory):SetText("Defeated")
    status = text(panel, 466, 625, 390, 38, "GameFontHighlightSmall", muted, "CENTER")
    reset = box(panel, 112, 24, 870, 632, "Button", "UIPanelButtonTemplate")
    reset:SetText("Reset run")
    reset:SetScript("OnClick", function() guide:Reset() end)
    switch = CreateFrame("Button", nil, WorldMapButton, "UIPanelButtonTemplate")
    switch:SetWidth(118)
    switch:SetHeight(24)
    switch:SetPoint("BOTTOMLEFT", WorldMapButton, "BOTTOMLEFT", 18, 12)
    switch:SetScript("OnClick", function()
        if panel:IsShown() then
            panel:Hide()
            switch:SetText("Instance map")
        else
            view:Open()
        end
    end)
    panel:SetScript("OnHide", function()
        plan:SetScript("OnUpdate", nil)
        if player then player:Hide() end
        terrain:SetTexture(nil)
        routing.Clear()
    end)
    WorldMapFrame:HookScript("OnShow", function()
        if guide:Active() then view:Open() end
    end)
    WorldMapButton:HookScript("OnSizeChanged", layout)
    if hooksecurefunc and WorldMapFrame_ResetFrameLevels then
        hooksecurefunc("WorldMapFrame_ResetFrameLevels", layout)
    end
end

function view:Refresh()
    if not panel or not panel:IsShown() or not WorldMapFrame:IsShown() or not guide:Active() then return end
    local fi, x, y, facing = guide:PlayerPosition()
    local viewed = manualFloor or fi
    if viewed and guide.map.floors[viewed] then guide.floor = viewed end
    local floor, boss = guide.map.floors[guide.floor], guide.boss
    title:SetText(guide.map.name)
    local low, high = AzerothRouteIndoorFloors.VerticalBounds(guide.id, guide.floor)
    side = math.min(990, height / (high - low))
    top = math.max(0, math.min(1 - height / side, (low + high - height / side) / 2))
    plan:ClearAllPoints()
    plan:SetWidth(side)
    plan:SetPoint("TOP", panel, "TOP", 0, -43)
    terrain:SetTexture(("Interface\\AddOns\\AzerothRoutes\\Interiors\\%d-%d.tga"):format(guide.id, guide.floor))
    terrain:SetTexCoord(0, 1, top, top + height / side)
    if #guide.map.floors > 1 then
        menu:Show()
        UIDropDownMenu_SetText(menu, floor.name)
    else
        menu:Hide()
    end
    if manualFloor then followButton:Show() else followButton:Hide() end
    local n, done = 0, 0
    targetPin = nil
    for i, encounter in ipairs(floor.bosses) do
        if guide:Available(encounter) then
            n = n + 1
            if guide:Done(encounter) then done = done + 1 end
            local pin = showBoss(n, i, encounter)
            if encounter == boss then targetPin = pin end
        end
    end
    for i = n + 1, #pins do pins[i]:Hide() end
    heading:SetText(("%d / %d defeated"):format(done, n))
    objective:SetText(boss and ("Target   •   " .. boss[1]) or "Boss route complete")
    drawPlayer(fi, x, y, facing)
    drawRoute(fi, x, y)
    sinceUpdate = 0
    plan:SetScript("OnUpdate", updatePlayer)
    layout()
end

function view:Open()
    if not guide:Active() then return end
    manualFloor = nil
    if not WorldMapFrame:IsShown() then ShowUIPanel(WorldMapFrame); return end
    panel:Show()
    switch:SetText("World map")
    self:Refresh()
end

function view:Enter()
    manualFloor = nil
    if not panel then build() end
    switch:Show()
    if WorldMapFrame:IsShown() then self:Open() end
end

function view:Close()
    if not panel then return end
    switch:Hide()
    panel:Hide()
    plan:SetScript("OnUpdate", nil)
    if player then player:Hide() end
    terrain:SetTexture(nil)
    routing.Clear()
end
