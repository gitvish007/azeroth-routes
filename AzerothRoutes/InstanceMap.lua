-- A child of the regular world map. No key rebind, map selection change or
-- permanent replacement of the client's world map or minimap textures.
local view = {}
AzerothRouteInstanceMap = view
local guide = AzerothRouteInstances
local panel, switch, plan, terrain, title, menu, subtitle, heading, objective, hint, originText, marker
local player, followButton, instructions, manualFloor, focus, reset
local pins, rows, dots = {}, {}, {}
local side = 544
local gold, ivory, mint, muted = {1, .8, .26}, {.96, .94, .85}, {.38, .94, .75}, {.68, .75, .79}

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
    local tip = WorldMapTooltip or GameTooltip
    tip:Hide()
end

local function hover(self)
    local tip = WorldMapTooltip or GameTooltip
    tip:SetOwner(self, "ANCHOR_CURSOR")
    tip:AddLine(self.boss[1], 1, .83, .36, true)
    tip:AddLine(self.boss[2], 1, 1, 1, true)
    if guide:Done(self.boss) then
        tip:AddLine("Defeated this run. Right-click to reopen.", .45, 1, .8, true)
    else
        tip:AddLine("Left-click to target. Right-click to mark defeated.", .75, .85, .93, true)
    end
    tip:Show()
end

local function choose(self, button)
    hideTip()
    if button == "RightButton" then guide:Toggle(guide.floor, self.index)
    else guide:Target(guide.floor, self.index) end
end

local function control(parent, w, h, x, y)
    local b = box(parent, w, h, x, y, "Button")
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    b:SetScript("OnEnter", hover)
    b:SetScript("OnLeave", hideTip)
    b:SetScript("OnClick", choose)
    fill(b, "HIGHLIGHT", 1, .84, .46, .22)
    return b
end

local function showBoss(n, index, boss)
    local pin, row = pins[n], rows[n]
    if not pin then
        pin = control(plan, 24, 24, 0, 0)
        pin.rim = fill(pin, "BACKGROUND", 1, 1, 1, 1)
        fill(pin, "BORDER", .045, .075, .09, 1, 2)
        pin.number = text(pin, 0, 0, 24, 24, "GameFontNormal", gold, "CENTER")
        row = control(panel, 388, 27, 590, 103 + (n - 1) * 29)
        row.tint = fill(row, "BACKGROUND", .15, .18, .2, .5)
        row.number = text(row, 3, 0, 30, 27, "GameFontNormalSmall", muted, "CENTER")
        row.name = text(row, 40, 0, 270, 27)
        row.state = text(row, 310, 0, 70, 27, "GameFontNormalSmall", muted, "RIGHT")
        pins[n], rows[n] = pin, row
    end
    local current, done = boss == guide.boss, guide:Done(boss)
    local color = current and gold or done and mint or boss.optional and muted or ivory
    pin.boss, pin.index, row.boss, row.index = boss, index, boss, index
    pin.number:SetText(index)
    pin.number:SetTextColor(unpack(color))
    pin.rim:SetVertexColor(unpack(color))
    -- Separate nearby pins without moving the underlying encounter coordinates.
    local px, py = boss[3] * side, boss[4] * side
    local x, y = px, py
    for step = 1, 64 do
        local free = x >= 12 and y >= 12 and x <= side - 12 and y <= side - 12
        for other = 1, n - 1 do
            if math.abs(pins[other].x - x) < 25 and math.abs(pins[other].y - y) < 25 then free = false end
        end
        if free then break end
        local radius = math.ceil(step / 8) * 26
        x = px + radius * math.cos(step * math.pi / 4)
        y = py + radius * math.sin(step * math.pi / 4)
    end
    pin.x, pin.y = x, y
    pin:ClearAllPoints()
    pin:SetPoint("CENTER", plan, "TOPLEFT", x, -y)
    row.number:SetText(index)
    row.name:SetText(boss[1])
    row.name:SetTextColor(unpack(color))
    row.state:SetText(current and "Next" or done and "Defeated" or boss.optional and "Optional" or "")
    row.state:SetTextColor(unpack(color))
    if current then row.tint:SetTexture(.55, .36, .08, .48)
    else row.tint:SetTexture(.14, .18, .2, n % 2 == 0 and .55 or .28) end
    row:Show()
    pin:Show()
end

local function drawPath(path)
    local used, gap = 0, 0
    if path then
        for i = 3, #path, 2 do
            local x, y = path[i - 2] * side, path[i - 1] * side
            local dx, dy = path[i] * side - x, path[i + 1] * side - y
            local length = math.sqrt(dx * dx + dy * dy)
            while gap < length do
                used = used + 1
                local dot = dots[used]
                if not dot then
                    dot = plan:CreateTexture(nil, "ARTWORK")
                    dot:SetWidth(5)
                    dot:SetHeight(5)
                    dot:SetTexture(.25, .98, 1, 1)
                    dots[used] = dot
                end
                dot:ClearAllPoints()
                dot:SetPoint("CENTER", plan, "TOPLEFT", x + gap * dx / length, -y - gap * dy / length)
                dot:Show()
                gap = gap + 10
            end
            gap = gap - length
        end
    end
    for i = used + 1, #dots do dots[i]:Hide() end
end

local function floorLabel(i)
    return i .. "   " .. guide.map.floors[i].name
end

local function floorMenu()
    if not guide:Active() then return end
    for fi in ipairs(guide.map.floors) do
        local item = UIDropDownMenu_CreateInfo()
        item.text, item.checked = floorLabel(fi), fi == guide.floor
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
    for i, pin in ipairs(pins) do
        setLevel(rows[i], content)
        setLevel(pin, content + (pin.boss == guide.boss and 2 or 1))
    end
    setLevel(player, content + 3)
    setLevel(switch, content + 4)
end

-- Keep the player above boss pins without intercepting clicks. The atlas is
-- north-up even if the player's minimap rotates. The sprite sheet runs clockwise.
local function drawPlayer(fi, x, y, facing)
    if fi ~= guide.floor or not x or not y or not facing or x < 0 or x > 1 or y < 0 or y > 1 then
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
    if player.x ~= x or player.y ~= y then
        player:ClearAllPoints()
        player:SetPoint("CENTER", plan, "TOPLEFT", x * side, -y * side)
        player.x, player.y = x, y
    end
    local index = math.floor(-facing * 8 / math.pi + .5) % 16
    if player.index ~= index then
        local col, row = index % 8, math.floor(index / 8)
        player.arrow:SetTexCoord(col / 8, (col + 1) / 8, row / 2, (row + 1) / 2)
        player.index = index
    end
    player:Show()
end

-- Position sampling belongs to the guide. Update just the marker between
-- floor changes, without reloading terrain, menu entries, pins or paths.
local sinceUpdate = 0
local function updatePlayer(_, elapsed)
    sinceUpdate = sinceUpdate + elapsed
    if sinceUpdate < .04 then return end
    sinceUpdate = 0
    if not guide:Active() or not guide:Automatic() then return end
    local fi, x, y, facing = guide:PlayerPosition()
    if fi and not manualFloor and fi ~= guide.floor and guide.map.floors[fi] then
        view:Refresh()
    else
        drawPlayer(fi, x, y, facing)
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
    title = text(panel, 24, 12, 490, 36, "GameFontNormalLarge", gold)
    text(panel, 515, 12, 53, 36, "GameFontNormalSmall", muted, "RIGHT"):SetText("NORTH")
    plan = box(panel, side, side, 24, 58, "Button")
    -- Paint the floor directly above the panel's opaque fills. The button
    -- remains a transparent hit area for checkpoints, dots and boss pins.
    terrain = panel:CreateTexture(nil, "ARTWORK")
    terrain:SetAllPoints(plan)
    plan:RegisterForClicks("LeftButtonUp")
    plan:SetScript("OnClick", function(self)
        if guide:Automatic() then return end
        local x, y = GetCursorPosition()
        local scale = self:GetEffectiveScale()
        guide:Checkpoint((x / scale - self:GetLeft()) / side, (self:GetTop() - y / scale) / side)
    end)
    marker = plan:CreateTexture(nil, "OVERLAY")
    marker:SetWidth(14)
    marker:SetHeight(14)
    marker:SetTexture(.2, .95, 1, 1)
    subtitle = text(panel, 594, 12, 380, 36, "GameFontNormal", muted)
    subtitle:SetText("Azeroth Routes   •   Instance guide")
    menu = CreateFrame("Frame", "AzerothRoutesFloorMenu", panel, "UIDropDownMenuTemplate")
    menu:SetPoint("TOPLEFT", panel, "TOPLEFT", 574, -16)
    UIDropDownMenu_SetWidth(menu, 344)
    UIDropDownMenu_Initialize(menu, floorMenu)
    heading = text(panel, 594, 59, 380, 36, "GameFontNormal", gold)
    focus = box(panel, 388, 40, 590, 461, "Button")
    fill(focus, "BACKGROUND", .05, .08, .095, .9)
    fill(focus, "HIGHLIGHT", 1, .84, .46, .12)
    objective = text(focus, 10, 0, 368, 40, "GameFontNormal", gold)
    focus:SetScript("OnClick", function()
        if guide:Automatic() and guide.targetFloor and guide.targetFloor ~= guide.floor then
            guide:Browse(guide.targetFloor)
        else
            guide:Open()
        end
    end)
    hint = text(panel, 600, 505, 365, 61)
    originText = text(panel, 600, 569, 370, 34, "GameFontHighlightSmall", mint)
    followButton = box(panel, 148, 24, 600, 574, "Button", "UIPanelButtonTemplate")
    followButton:SetText("Follow player")
    followButton:SetScript("OnClick", function() view:Open() end)
    reset = box(panel, 112, 24, 866, 623, "Button", "UIPanelButtonTemplate")
    reset:SetText("Reset run")
    reset:SetScript("OnClick", function() guide:Reset() end)
    instructions = text(panel, 147, 614, 707, 40, "GameFontHighlightSmall", ivory, "CENTER")
    switch = CreateFrame("Button", nil, WorldMapButton, "UIPanelButtonTemplate")
    switch:SetWidth(118)
    switch:SetHeight(24)
    switch:SetPoint("BOTTOMLEFT", WorldMapButton, "BOTTOMLEFT", 18, 21)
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
    local automatic = guide:Automatic()
    if automatic then
        local fi, x, y, facing = guide:PlayerPosition()
        local viewed = manualFloor or fi
        if viewed and guide.map.floors[viewed] then guide.floor = viewed end
        drawPlayer(fi, x, y, facing)
    elseif player then
        player:Hide()
    end
    plan:SetScript("OnUpdate", automatic and updatePlayer or nil)
    local floor, boss = guide.map.floors[guide.floor], guide.boss
    title:SetText(guide.map.name)
    terrain:SetTexture(("Interface\\AddOns\\AzerothRoutes\\Interiors\\%d-%d.tga"):format(guide.id, guide.floor))
    if #guide.map.floors > 1 then
        subtitle:Hide()
        menu:Show()
        UIDropDownMenu_SetText(menu, floorLabel(guide.floor))
    else
        subtitle:Show()
        menu:Hide()
    end
    local n, done = 0, 0
    for i, encounter in ipairs(floor.bosses) do
        if guide:Available(encounter) then
            n = n + 1
            if guide:Done(encounter) then done = done + 1 end
            showBoss(n, i, encounter)
        end
    end
    for i = n + 1, #pins do pins[i]:Hide(); rows[i]:Hide() end
    layout()
    heading:SetText(("Bosses on this floor    %d / %d defeated"):format(done, n))
    if boss then
        objective:SetText(("Next   •   Floor %d   /   #%d  %s"):format(guide.targetFloor, guide.targetIndex, boss[1]))
        hint:SetText(boss[2])
    else
        objective:SetText("Boss route complete")
        hint:SetText("Select an optional boss or use Reset run to start again.")
    end
    local origin = guide:Origin()
    local here = origin and origin.floor == guide.floor
    local path = here and boss and guide.targetFloor == guide.floor and boss.from == origin.index and boss.path
    drawPath(path)
    local help = "Left-click a boss to target it. Right-click to mark defeated or reopen."
    if automatic then
        marker:Hide()
        if manualFloor then
            originText:Hide()
            followButton:Show()
        else
            followButton:Hide()
            originText:SetText(path and "The dotted line marks the approach to this boss." or "")
            originText:Show()
        end
        if boss and guide.targetFloor ~= guide.floor then
            help = help .. "\nClick the next boss below the list to view its floor."
        end
        instructions:SetText(help)
        return
    end
    instructions:SetText(help .. "\nClick your location on the map to set a checkpoint.")
    followButton:Hide()
    originText:Show()
    if here then
        marker:ClearAllPoints()
        marker:SetPoint("CENTER", plan, "TOPLEFT", side * origin.x, -side * origin.y)
        if origin.index and origin.index > 0 then marker:Hide() else marker:Show() end
    else
        marker:Hide()
    end
    local label = ""
    if origin then
        local source = origin.index == 0 and "entrance" or origin.index and ("boss #" .. origin.index) or "map click"
        label = ("Checkpoint   •   Floor %d, %s"):format(origin.floor, source)
    end
    originText:SetText(label .. (path and "\nDotted line shows the route from this checkpoint." or ""))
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
end
