-- Draw the instance guide inside the regular map. Coordinates are fractions
-- of the original north-up plan. Art and navigation use the same projection.
local view = {}
AzerothRouteInstanceMap = view
local guide, routing = AzerothRouteInstances, AzerothRouteIndoorRouting
-- Outdoor previews share the artwork and pin pool only. The live guide
-- owns position, boss selection, and all progress for an actual visit.
local preview
local panel, switch, plan, terrain, title, menu, heading, objective, status
local mainFloor, player, followButton, manualFloor, reset
local floorMeasure, sizedMap, returnX
local pins, dots = {}, {}
local width, height = 990, 580
local left, top, side, scene
local bounds, plans, nativeHint, atlasOnly
local scaleBar, entrance, returnButton
local hovered, lastDistance, hoverAge
local entranceTexture = "Interface\\AddOns\\AzerothRoutes\\Entrance"

-- WorldMapButton's art fills 1002 x 668. Convert the original plan back
-- to west/north yards before projecting into the visible Blizzard tile set.
local function project(x, y, floor)
    if bounds then
        return (bounds[1]-floor.west+x*floor.size)*width/bounds[3],
               (bounds[2]-floor.north+y*floor.size)*height/bounds[4]
    end
    return left + x * side, top + y * side
end

local function unproject(px, py, floor)
    if bounds then
        return (floor.west-bounds[1]+px*bounds[3]/width)/floor.size,
               (floor.north-bounds[2]+py*bounds[4]/height)/floor.size
    end
    return (px - left) / side, (py - top) / side
end

local unmapped = {}
local function nativeFloor(context)
    local map = context.map
    if not map.native or (GetMapInfo() or ""):lower() ~= map.file:lower() then return end
    local level = guide.NativeLevel()
    local floors = guide.NativePlans(context.id, level)
    if floors and map.bounds[level] then return map.bounds[level], floors end
    -- Frostmourne and other encounter-only floors have stock art but
    -- no route plan. Never project another floor's pins onto these tiles.
    return unmapped
end

local function visibleFloor(fi)
    if not bounds then return fi == (preview or guide).floor end
    if type(plans) == "number" then return fi == plans end
    for _, index in ipairs(plans) do if fi == index then return true end end
    return false
end

local gold, ivory, cyan = {1, .8, .26}, {.96, .94, .85}, {.38, .94, 1}
local lastFloor, lastX, lastY, lastInRange, lastDraw, sinceUpdate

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

local function line(parent, x, y, w, h, color)
    local t = parent:CreateTexture(nil, "OVERLAY")
    t:SetTexture(unpack(color))
    t:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
    t:SetWidth(w)
    t:SetHeight(h)
    return t
end

local function buildDetails()
    local brass = {.93, .76, .48, .93}
    line(panel, 6, 42, width, 1, {.83, .61, .32, .7})
    line(panel, 6, 623, width, 1, {.83, .61, .32, .7})
    scaleBar = box(plan, 130, 42, 12, height-54)
    scaleBar:EnableMouse(false)
    fill(scaleBar, "BACKGROUND", .045, .032, .03, .68)
    scaleBar.label = text(scaleBar, 0, 0, 130, 23, "GameFontHighlightSmall", ivory, "CENTER")
    scaleBar.rule = line(scaleBar, 0, 28, 80, 2, brass)
    scaleBar.left = line(scaleBar, 0, 24, 2, 9, brass)
    scaleBar.right = line(scaleBar, 0, 24, 2, 9, brass)
    line(scaleBar, 64, 26, 2, 7, brass)
end

local function at(obj, parent, x, y)
    obj:ClearAllPoints()
    obj:SetPoint("CENTER", parent, "TOPLEFT", x, -y)
end

local function details(art, floor, fi)
    if not bounds and art[5] then
        local unit = side / floor.size
        local yards = 1
        for _, step in ipairs({2, 5, 10, 20, 25, 50, 75, 100, 150, 200, 250, 500}) do
            if step * unit > 108 then break end
            yards = step
        end
        local half = yards * unit / 2
        scaleBar.label:SetText(yards .. " yd")
        scaleBar.rule:SetWidth(2*half)
        at(scaleBar.rule, scaleBar, 65, 29)
        at(scaleBar.left, scaleBar, 65-half, 29)
        at(scaleBar.right, scaleBar, 65+half, 29)
        scaleBar:Show()
    else scaleBar:Hide() end
    local x, y
    -- Reuse the arch for the active exit. An outdoor preview always
    -- shows the original entry, even while another instance is active.
    local exit = not preview and guide.exit
    entrance.exit = exit and exit.floor == fi and exit or nil
    if entrance.exit then
        if exit.anchor then
            x, y = project(exit.x, exit.y, floor)
            -- Some return tunnels end just beyond the cropped atlas art.
            x, y = math.max(18, math.min(x, width-18)), math.max(18, math.min(y, height-18))
        end
    elseif floor.entry then x, y = project(floor.entry[1], floor.entry[2], floor) end
    if x and (not bounds or (x >= 18 and y >= 18 and x <= width-18 and y <= height-18)) then
        at(entrance, plan, x, y)
        entrance.x, entrance.y = x, y
        entrance.floor = fi
        if not preview and guide:Entrance() and guide.targetFloor == fi then entrance.selected:Show()
        else entrance.selected:Hide() end
        entrance:Show()
    else entrance:Hide() end
    returnButton.floor = guide:ExitFloor()
    if not bounds and not floor.entry and not exit and returnButton.floor then returnButton:Show() else returnButton:Hide() end
end

local function hideTip()
    hovered = nil
    (WorldMapTooltip or GameTooltip):Hide()
end

local function hover(self)
    local tip = WorldMapTooltip or GameTooltip
    hovered, hoverAge = self, 0
    local yards = not preview and guide:Distance(self.floor, self.index)
    lastDistance = yards
    tip:SetOwner(self, "ANCHOR_CURSOR")
    tip:ClearLines()
    if not self.boss then
        local name = self.exit and self.exit.name or "Entrance"
        tip:AddLine(yards and (name .. " " .. yards .. "yd") or name, 1, .86, .48)
        if self.exit then tip:AddLine(self.exit.hint, .75, .85, .93, true) end
    else
        if yards then
            tip:AddDoubleLine(self.boss[1], yards .. "yd", 1, .83, .36, .5, .94, 1)
        else
            tip:AddLine(self.boss[1], 1, .83, .36, true)
        end
        if self.boss.summon then tip:AddLine(self.boss.summon, .88, .65, 1, true) end
        if self.credit then tip:AddLine("Required for achievement credit", 1, .37, .31) end
        if preview and self.boss.heroic then tip:AddLine("Heroic only", 1, .83, .36) end
        AzerothRouteBossInfo.Add(tip, preview or guide, self.boss)
        if not preview and not guide:Done(self.boss) then tip:AddLine("Left-click to route.", .75, .85, .93) end
        if self.hasLoot then tip:AddLine("Right-click for loot.", .75, .85, .93)
        else tip:AddLine("Right-click disabled (no matching loot).", 1, .33, .28, true) end
    end
    tip:Show()
end

-- Keep a moving player's range current without rebuilding the portrait.
local function updateHover(elapsed)
    if not hovered then return end
    hoverAge = hoverAge + elapsed
    if hoverAge < .25 then return end
    hoverAge = 0
    local tip = WorldMapTooltip or GameTooltip
    local yards = guide:Distance(hovered.floor, hovered.index)
    if yards == lastDistance then return end
    if not tip:IsOwned(hovered) then hovered = nil; return end
    local name = tip:GetName()
    local field = name and _G[name .. (hovered.boss and "TextRight1" or "TextLeft1")]
    if field and lastDistance and yards then
        local label = hovered.exit and hovered.exit.name or "Entrance"
        field:SetText((hovered.boss and "" or label .. " ") .. yards .. "yd")
        lastDistance = yards
    else hover(hovered) end
end

local function closeLoot() AzerothRouteLoot:Close() end

function view:RefreshDifficulty()
    if hovered and hovered.boss and (WorldMapTooltip or GameTooltip):IsOwned(hovered) then hover(hovered) end
end

local function followSelection()
    -- Selecting a boss on a browsed floor should reveal the start of
    -- the walk. Looking at loot alone never changes the client's map.
    if bounds and not visibleFloor(guide.floor) and SetMapToCurrentZone then
        SetMapToCurrentZone()
        view:MapChanged(GetMapInfo())
    end
end

local function choose(self, button)
    if button == "RightButton" then
        if not self.hasLoot then return end
        hideTip()
        AzerothRouteLoot:Open(panel, preview or guide, self.boss, self)
    elseif button == "LeftButton" and not preview then
        hideTip()
        closeLoot()
        if guide:Done(self.boss) then return end
        manualFloor = nil
        guide:Target(self.floor, self.index)
        followSelection()
    end
end

local function goBack(self)
    if preview then return end
    hideTip()
    closeLoot()
    manualFloor = nil
    if not self.exit then guide:TargetEntrance(self.floor) end
    followSelection()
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

local function showBoss(n, index, boss, context, fi, px, py)
    local pin = pins[n]
    if not pin then
        pin = box(plan, 30, 30, 0, 0, "Button")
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
    local done = not preview and guide:Done(boss)
    pin.boss, pin.index, pin.floor = boss, index, fi
    -- Pins are recycled between floors. Only register right clicks for
    -- encounters with a matching reward in at least one difficulty.
    pin.hasLoot = AzerothRouteLoot:HasLoot(boss)
    if pin.hasLoot then pin:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    else pin:RegisterForClicks("LeftButtonUp") end
    pin.credit = AzerothRouteDungeonRuns.IsCreditBoss(context.id, boss)
    local size = done and 36 or pin.credit and 31 or 28
    pin.icon:SetWidth(size)
    pin.icon:SetHeight(size)
    pin.shadow:SetWidth(size + 5)
    pin.shadow:SetHeight(size + 5)
    SetRaidTargetIconTexture(pin.shadow, done and 7 or 8)
    symbol(pin.icon, done, pin.credit)
    if boss == context.boss then pin.selected:Show() else pin.selected:Hide() end
    if boss.summon and not done then
        if not pin.quest then
            pin.quest = text(pin, 17, -9, 18, 21, "GameFontNormalLarge", gold, "CENTER")
            pin.quest:SetText("!")
        end
        pin.quest:Show()
    elseif pin.quest then pin.quest:Hide() end
    -- Separate crowded hit areas while keeping the true encounter location
    -- in the graph. The final dots connect to the displayed icon.
    local x, y = px, py
    for step = 1, 64 do
        local free = x >= 16 and y >= 16 and x <= width - 16 and y <= height - 16
        if entrance:IsShown() then
            if math.abs(x-entrance.x) < 34 and math.abs(y-entrance.y) < 34 then free = false end
        end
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
    if x < 0 or x > width or y < 0 or y > height then return n end
    n = n + 1
    local d = dots[n]
    if not d then
        d = plan:CreateTexture(nil, "ARTWORK")
        d:SetWidth(8)
        d:SetHeight(8)
        d:SetTexture("Interface\\AddOns\\AzerothRoutes\\Trail")
        dots[n] = d
    end
    if kind then d:SetVertexColor(1, .75, .14, 1) else d:SetVertexColor(.22, 1, 1, 1) end
    d:ClearAllPoints()
    d:SetPoint("CENTER", plan, "TOPLEFT", x, -y)
    d:Show()
    return n
end

-- A later transfer can be several plans away. Describe the crossing
-- the player actually reaches on this plan, in the direction of travel.
local function crossingHint(id, from, to)
    if id == 578 then return "Fly your drake to the next ring." end
    if id == 601 then
        return from == 3 and "One-way drop. Use the dungeon exit." or "Drop down into the Brood Pit."
    end
    if id == 649 then
        return from == 2 and "Use the exit portal after the fight." or "Wait for the arena floor to collapse."
    end
    if id == 603 then
        if from == 4 or to == 4 then return "Ride the tram." end
        return "Use the Ulduar teleporter."
    end
    if id == 533 then return "Use the portal to change wings." end
    if id == 631 then
        if from == 2 and to == 3 then return "Board your faction's gunship." end
        if from == 3 or to == 8 or from == 8 or to == 3 then return "Use the teleporter." end
    end
    return "Take the lift between floors."
end

local function drawRoute(fi, x, y, inRange)
    lastFloor, lastX, lastY, lastInRange, lastDraw = fi, x, y, inRange, 0
    local destination = guide.exit
    local path = x and y and guide.targetFloor and (not destination or destination.anchor) and routing.Path(guide.id, fi, x, y,
        guide.targetFloor, guide.targetIndex, AzerothRouteIndoorPosition.Trail(), inRange, destination)
    local used, exit, exitKind, localGap = 0
    for _, leg in ipairs(path or {}) do
        if visibleFloor(leg.floor) then
            local floor = guide.map.floors[leg.floor]
            if not exit then
                if leg.kind == "gap" or leg.exitKind == "gap" then localGap = true end
                exit, exitKind = leg.exit, leg.exitKind
            end
            if leg == path[#path] and targetPin then
                leg[#leg+1], leg[#leg+2] = unproject(targetPin.x, targetPin.y, floor)
            end
            local gap = 0
            for i = 3, #leg, 2 do
                local ax, ay = project(leg[i-2], leg[i-1], floor)
                local bx, by = project(leg[i], leg[i+1], floor)
                local dx, dy = bx - ax, by - ay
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
    local status = bounds and nativeHint.text or status
    if destination and not destination.anchor then status:SetText(destination.hint)
    elseif fi and not x then status:SetText(guide:CorrectionHint())
    elseif destination and fi == guide.targetFloor and not visibleFloor(fi) then
        status:SetText(destination.name .. " on " .. guide:FloorLabel(fi))
    elseif fi and not visibleFloor(fi) then status:SetText("Player on " .. guide:FloorLabel(fi))
    elseif not guide.targetFloor then status:SetText("No required bosses left on this route.")
    elseif path and path.stairs == 2 then status:SetText("Climb the stairs to the Grand Ballroom")
    elseif path and path.stairs == 1 then status:SetText("Go down the stairs to the Gatehouse")
    elseif path and path.level == "Check level" then status:SetText(routing.levelWarning)
    elseif path and path.level and exitKind == "transfer" then
        status:SetText(path.level .. ". " .. crossingHint(guide.id, guide.floor, exit))
    elseif path and path.level then status:SetText(path.level .. ". Follow the cyan dots.")
    elseif path and path.nearby then status:SetText("Amber dots point toward the nearby boss.")
    elseif exitKind == "transfer" then status:SetText(crossingHint(guide.id, guide.floor, exit))
    elseif path and path.gap and (localGap or not guide.map.wrath) then status:SetText("Amber dots cross an unmapped gap.")
    elseif path and path.transfer and not guide.map.wrath then status:SetText("Take the lift between floors.")
    elseif exit then
        local current, nextFloor = guide.map.floors[guide.floor], guide.map.floors[exit]
        if current.stairsUp == exit then status:SetText("Take the stairs up to " .. nextFloor.name)
        elseif nextFloor.stairsUp == guide.floor then status:SetText("Take the stairs down to " .. nextFloor.name)
        else status:SetText("Continue to " .. nextFloor.name) end
    elseif guide.floor ~= guide.targetFloor then status:SetText("Target on " .. guide.map.floors[guide.targetFloor].name)
    elseif destination then status:SetText(destination.hint)
    elseif not path then status:SetText("Waiting for player position")
    elseif guide:Entrance() then status:SetText("Click a skull to resume boss navigation.")
    else status:SetText("Left-click to route. Right-click for loot.") end
end

-- Measure once per instance with an unconstrained copy of the menu font.
-- The stock dropdown reserves 25 pixels for the arrow and 50 outside
-- the middle section. Switching floors should never move the dropdown.
local function sizeMenu(context)
    if sizedMap == context.id then return end
    sizedMap = context.id
    local menuWidth = 116
    for _, floor in ipairs(context.map.floors) do
        floorMeasure:SetText(floor.name)
        -- Allow for differences between measured and displayed widths
        -- on the compact world map, especially for long floor names.
        local textWidth = floorMeasure:GetStringWidth() or 0
        menuWidth = math.max(menuWidth, math.ceil(textWidth * 1.2) + 32)
    end
    UIDropDownMenu_SetWidth(menu, menuWidth)
    returnX = panel:GetWidth() + 5 - (menuWidth + 50) - 8 - returnButton:GetWidth()
    returnButton:SetPoint("TOPLEFT", panel, "TOPLEFT", returnX, -10)
end

local function floorMenu()
    if not preview and not guide:Active() then return end
    local context = preview or guide
    for fi, floor in ipairs(context.map.floors) do
        local item = UIDropDownMenu_CreateInfo()
        item.text, item.checked = floor.name, fi == context.floor
        item.func = function()
            if context ~= (preview or guide) then return end
            if preview then
                preview.floor = fi
                view:Refresh()
            else guide:Browse(fi) end
        end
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
    if not preview and not guide:Active() then
        -- Loot can outlive the preview when browsing the outdoor map.
        AzerothRouteLoot:Layout()
        return
    end
    local scale = math.min(WorldMapButton:GetWidth() / 1002, WorldMapButton:GetHeight() / 668)
    if scale > 0 and scale ~= panel:GetScale() then panel:SetScale(scale) end
    setLevel(panel, (WORLDMAP_POI_FRAMELEVEL or 100) + 5)
    local content = panel:GetFrameLevel() + 1
    setLevel(plan, content)
    setLevel(entrance, content + 1)
    setLevel(scaleBar, content + 1)
    setLevel(menu, content)
    setLevel(AzerothRoutesFloorMenuButton, content + 1)
    setLevel(followButton, content)
    setLevel(returnButton, content)
    setLevel(reset, content)
    setLevel(nativeHint, content)
    for _, pin in ipairs(pins) do
        setLevel(pin, content + (pin.boss == guide.boss and 2 or 1))
    end
    setLevel(player, content + 3)
    setLevel(switch, content + 4)
    AzerothRouteLoot:Layout()
end

-- A cropped floor can cut through a walkable landing. Keep the arrow
-- inside the plan there, but don't pin a lost position to an edge.
local arrowSize = 34
local function playerPoint(fi, x, y)
    if fi ~= guide.floor or not x or not y then return end
    local px, py = project(x, y)
    if px < 0 or px > width or py < 0 or py > height then
        local f = guide.map.floors[fi]
        local w,n = f.west - x*f.size, f.north - y*f.size
        if not AzerothRouteIndoorFloors.Walkable(guide.id,fi,w,n)
           and not AzerothRouteIndoorTravel.Current(guide.id,w,n) then return end
    end
    local r = arrowSize / 2
    return math.max(r, math.min(width-r, px)), math.max(r, math.min(height-r, py))
end

-- Keep the player above boss pins without intercepting clicks. The atlas is
-- north-up even if the player's minimap rotates. The sprite sheet runs clockwise.
local function drawPlayer(fi, x, y, facing)
    -- The stock map already maintains its own arrow and group markers.
    if bounds then
        if player then player:Hide() end
        return
    end
    local px, py = playerPoint(fi, x, y)
    if not px or not facing then
        if player then player:Hide() end
        return
    end
    if not player then
        player = CreateFrame("Frame", nil, plan)
        player:SetWidth(arrowSize)
        player:SetHeight(arrowSize)
        player:SetFrameLevel(plan:GetFrameLevel() + 3)
        player:EnableMouse(false)
        player.arrow = player:CreateTexture(nil, "OVERLAY")
        player.arrow:SetAllPoints(player)
        player.arrow:SetTexture("Interface\\AddOns\\AzerothRoutes\\Pointer")
    end
    py = -py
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
    if not guide:Active() then return end
    updateHover(sinceUpdate)
    sinceUpdate = 0
    local fi, x, y, facing = guide:PlayerPosition()
    if fi and (manualFloor == fi or (not manualFloor and fi ~= guide.floor)) then view:Refresh(); return end
    drawPlayer(fi, x, y, facing)
    local changed = fi ~= lastFloor or (x == nil) ~= (lastX == nil)
    if changed or (fi and lastDraw >= .15) then
        -- Targeting a nearby boss can change the cue while standing still.
        local inRange = guide:TargetInRange(fi, x, y)
        if changed or inRange ~= lastInRange
           or (x and ((x-lastX)^2 + (y-lastY)^2)*side^2 >= .45^2) then
            drawRoute(fi, x, y, inRange)
        else lastDraw = 0 end
    end
end

function view:ManualFloor(fi)
    manualFloor = fi
end

function view:Previewing()
    return preview ~= nil
end

-- WoW keeps the buttons alive. Drop their encounter references when the
-- preview or visit ends, including pins left over from a larger floor.
local function releasePins()
    targetPin = nil
    if hovered then hideTip() end
    for _, pin in ipairs(pins) do
        pin:Hide()
        pin.boss = nil
    end
    if preview then
        AzerothRouteReleaseEncounters(preview.map)
        preview = nil
    end
end

local function endPreview(restoreMap)
    local redraw, restore = preview.redraw, preview.restore
    AzerothRouteLoot:ResetFilters(panel)
    switch:Hide()
    panel:Hide()
    releasePins()
    if restoreMap and restore then restore() end
    redraw()
end

local function showWorldMap()
    if preview then
        endPreview(true)
    else
        AzerothRouteLoot:ResetFilters(panel)
        panel:Hide()
        switch:SetText("Instance map")
    end
end

local function previousFloor()
    local fi = (preview or guide).floor
    if not fi then return end
    if fi == 1 then
        showWorldMap()
        return
    end
    -- Only change the view. Browsing via guide:Browse would also change
    -- the active route when stepping across a wing boundary.
    if preview then preview.floor = fi - 1 else manualFloor = fi - 1 end
    view:Refresh()
end

-- In 3.3.5a a size toggle hides the map *before* setting the update block.
-- Wait until the stock handler has restored the saved zone and floor.
local deferred
local function finishMapChange(self)
    self:SetScript("OnUpdate", nil)
    if not WorldMapFrame:IsShown() then
        if preview then endPreview() end
    elseif panel:IsShown() then
        view:MapChanged(GetMapInfo())
        view:Refresh()
    end
end

local function afterMapChange()
    if not deferred then deferred = CreateFrame("Frame") end
    deferred:SetScript("OnUpdate", finishMapChange)
end

local function build()
    panel = CreateFrame("Frame", "AzerothRoutesInstancePanel", WorldMapButton)
    panel:SetWidth(1002)
    panel:SetHeight(668)
    panel:SetPoint("CENTER", WorldMapButton, "CENTER", 0, 0)
    panel:EnableMouse(true)
    panel:SetScript("OnMouseUp", function(_, button)
        if button == "RightButton" then previousFloor() end
    end)
    panel:Hide()
    fill(panel, "BACKGROUND", .08, .066, .06, 1)
    title = text(panel, 18, 3, 302, 38, "GameFontNormalLarge", gold)
    plan = box(panel, width, height, 6, 43, "Button")
    scene = panel:CreateTexture(nil, "BORDER")
    scene:SetAllPoints(plan)
    scene:SetVertexColor(.76, .76, .76, 1)
    buildDetails()
    entrance = box(plan, 36, 36, 0, 0, "Button")
    local portal = entrance:CreateTexture(nil, "ARTWORK")
    portal:SetAllPoints(entrance)
    portal:SetTexture(entranceTexture)
    entrance.selected = glow(entrance, "OVERLAY", .2, .9, 1)
    glow(entrance, "HIGHLIGHT", 1, .87, .51)
    returnButton = box(panel, 82, 23, 620, 10, "Button", "UIPanelButtonTemplate")
    returnButton:SetText("Entrance")
    for _, button in ipairs({entrance, returnButton}) do
        button.index = 0
        button:RegisterForClicks("LeftButtonUp")
        button:SetScript("OnClick", goBack)
        button:SetScript("OnEnter", hover)
        button:SetScript("OnLeave", hideTip)
    end
    terrain = panel:CreateTexture(nil, "ARTWORK")
    terrain:SetAllPoints(plan)
    plan:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    plan:SetScript("OnClick", function(self, button)
        if button == "RightButton" then previousFloor(); return end
        if preview or not guide:CanCheckpoint() then return end
        local x, y = GetCursorPosition()
        local scale = self:GetEffectiveScale()
        guide:Checkpoint(unproject(x / scale - self:GetLeft(), self:GetTop() - y / scale))
    end)

    menu = CreateFrame("Frame", "AzerothRoutesFloorMenu", panel, "UIDropDownMenuTemplate")
    -- The stock template adds padding on either side of its visible border.
    menu:SetPoint("TOPRIGHT", panel, "TOPRIGHT", 5, -6)
    floorMeasure = menu:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    local font = AzerothRoutesFloorMenuText and AzerothRoutesFloorMenuText:GetFontObject()
    if font then floorMeasure:SetFontObject(font) end
    floorMeasure:Hide()
    mainFloor = text(panel, 842, 4, 145, 34, "GameFontNormal", gold, "CENTER")
    mainFloor:SetText("Main Floor")
    UIDropDownMenu_Initialize(menu, floorMenu)
    followButton = box(panel, 109, 23, 244, 10, "Button", "UIPanelButtonTemplate")
    followButton:SetText("Follow player")
    followButton:SetScript("OnClick", function() view:Open() end)
    objective = text(panel, 312, 2, 378, 38, "GameFontNormalLarge", cyan, "CENTER")
    objective:ClearAllPoints()
    objective:SetPoint("CENTER", panel, "TOP", 0, -21)

    heading = text(panel, 146, 625, 112, 38, "GameFontHighlightSmall", ivory)
    symbol(icon(panel, "OVERLAY", 266, 644, 21), false, true)
    text(panel, 280, 625, 104, 38, "GameFontHighlightSmall", ivory):SetText("Achievement")
    symbol(icon(panel, "OVERLAY", 382, 644, 22), true, false)
    text(panel, 397, 625, 75, 38, "GameFontHighlightSmall", ivory):SetText("Defeated")
    local gate = panel:CreateTexture(nil, "OVERLAY")
    gate:SetTexture(entranceTexture)
    gate:SetWidth(25)
    gate:SetHeight(25)
    gate:SetPoint("CENTER", panel, "TOPLEFT", 475, -644)
    text(panel, 491, 625, 75, 38, "GameFontHighlightSmall", ivory):SetText("Entrance")
    -- Leave room for two lines between the entrance legend and Reset run.
    status = text(panel, 568, 625, 293, 38, "GameFontHighlight", cyan, "CENTER")
    status:SetFont(STANDARD_TEXT_FONT, 14)
    reset = box(panel, 112, 24, 870, 632, "Button", "UIPanelButtonTemplate")
    reset:SetText("Reset run")
    reset:SetScript("OnClick", function()
        if preview or not guide:CanReset() then return end
        closeLoot()
        manualFloor = nil
        guide:Reset()
    end)
    -- Only the frame's own regions make up the atlas background, title
    -- and legend. Child buttons and route dots remain independently usable.
    atlasOnly = {panel:GetRegions()}
    switch = CreateFrame("Button", nil, WorldMapButton, "UIPanelButtonTemplate")
    switch:SetWidth(118)
    switch:SetHeight(24)
    switch:SetPoint("BOTTOMLEFT", WorldMapButton, "BOTTOMLEFT", 18, 12)
    switch:SetScript("OnClick", function()
        if panel:IsShown() then showWorldMap(); return end
        view:Open()
    end)
    panel:SetScript("OnHide", function()
        if hovered then hideTip() end
        plan:SetScript("OnUpdate", nil)
        if player then player:Hide() end
        scene:SetTexture(nil)
        terrain:SetTexture(nil)
        routing.Clear()
    end)
    WorldMapFrame:HookScript("OnHide", function()
        if preview and not WorldMapFrame.blockWorldMapUpdate then
            if WorldMapFrame_ToggleWindowSize then afterMapChange() else endPreview() end
        end
    end)
    WorldMapFrame:HookScript("OnShow", function()
        if WorldMapFrame.blockWorldMapUpdate then
            layout()
            if panel:IsShown() then afterMapChange() end
        else
            if preview then endPreview() end
            closeLoot()
            if guide:Active() then view:Open() end
        end
    end)
    WorldMapButton:HookScript("OnSizeChanged", layout)
    if hooksecurefunc and WorldMapFrame_ResetFrameLevels then
        hooksecurefunc("WorldMapFrame_ResetFrameLevels", layout)
    end
end

-- The player can preview a map while indoor guidance is disabled.
local function previewDifficulty(context, boss)
    local live = guide:LiveDifficulty(context.map.name)
    if live then return live end
    return AzerothRouteLoot:PreviewDifficulty(context, boss)
end

function view:Preview(id, fi, redraw, restore)
    local map = AzerothRouteInteriors[id]
    if guide:Active() or not WorldMapFrame:IsShown() or not map or not map.floors[fi] then return end
    if not panel then build() end
    closeLoot()
    preview = {id = id, map = map, floor = fi, redraw = redraw, restore = restore,
               FloorLabel = guide.FloorLabel, Difficulty = previewDifficulty}
    redraw()
    switch:Show()
    switch:SetText("World map")
    panel:Show()
    self:Refresh()
end

-- The same buttons, tooltips and path pool serve both displays. A transparent
-- plan lets the stock map handle its own dropdown, zoom and player arrow.
local function setProjection(context)
    local b, floors
    if not preview or preview.restore then b, floors = nativeFloor(context) end
    if (b == nil) ~= (bounds == nil) then
        panel:EnableMouse(not b)
        plan:EnableMouse(not b)
        for _, region in ipairs(atlasOnly) do
            if b then region:Hide() else region:Show() end
        end
        width, height = b and 1002 or 990, b and 668 or 580
        plan:SetWidth(width)
        plan:SetHeight(height)
        plan:ClearAllPoints()
        plan:SetPoint("TOPLEFT", panel, "TOPLEFT", b and 0 or 6, b and 0 or -43)
        if b then
            scene:SetTexture(nil)
            terrain:SetTexture(nil)
        end
    end
    bounds, plans = b, floors
    if b and not preview then switch:Hide() else switch:Show() end
    if b and b ~= unmapped and not preview then
        if not nativeHint then
            nativeHint = box(panel, 354, 36, 324, 623)
            nativeHint:EnableMouse(false)
            fill(nativeHint, "BACKGROUND", .045, .032, .03, .84)
            nativeHint.text = text(nativeHint, 4, 0, 346, 36, "GameFontHighlight", cyan, "CENTER")
            nativeHint.text:SetFont(STANDARD_TEXT_FONT, 14)
        end
        nativeHint:Show()
    elseif nativeHint then nativeHint:Hide() end
end

-- Never repaint a different zone or leave skulls behind after zooming out.
function view:MapChanged(file)
    if not panel or not WorldMapFrame:IsShown() or WorldMapFrame.blockWorldMapUpdate
       or (preview and not preview.restore) then return end
    local context = preview or guide
    if not context.map or not context.map.native then return end
    if (file or ""):lower() ~= context.map.file:lower() then
        if preview then endPreview()
        elseif bounds and panel:IsShown() then
            AzerothRouteLoot:ResetFilters(panel)
            panel:Hide()
        end
    elseif not panel:IsShown() or nativeFloor(context) ~= bounds then
        -- Zooming back in restores the overlay without a second map button.
        panel:Show()
        self:Refresh()
    end
end

local function visiblePins(context)
    local n, total, done, counted = 0, 0, 0
    targetPin = nil
    -- A single native floor can show several wings, notably Icecrown 5.
    for fi, floor in ipairs(context.map.floors) do
        if visibleFloor(fi) then
            for i, encounter in ipairs(floor.bosses) do
                local px, py = project(encounter[3], encounter[4], floor)
                if (not bounds or (px >= 0 and py >= 0 and px <= width and py <= height))
                   and (preview or guide:Available(encounter)) then
                    n = n + 1
                    if not bounds and not preview and not encounter.questOnly then
                        local group = encounter.alternatives
                        if not group then total = total + 1
                        elseif not counted or not counted[group] then
                            counted = counted or {}
                            counted[group] = true
                            total = total + (group.count or 1)
                        end
                        if guide:Done(encounter) then done = done + 1 end
                    end
                    local pin = showBoss(n, i, encounter, context, fi, px, py)
                    if encounter == context.boss then targetPin = pin end
                end
            end
        end
    end
    for i = n + 1, #pins do pins[i]:Hide() end
    return done, total
end

function view:Refresh()
    if not panel or not panel:IsShown() or not WorldMapFrame:IsShown() then return end
    local context = preview or guide
    local fi, x, y, facing
    if not preview then
        if not guide:Active() then return end
        fi, x, y, facing = guide:PlayerPosition()
        -- Browsing only overrides follow while looking at another
        -- floor. Reaching or choosing the live floor ends the override.
        if manualFloor == fi then manualFloor = nil end
        local viewed = manualFloor or fi
        if viewed and guide.map.floors[viewed] then guide.floor = viewed end
    end
    local tip = WorldMapTooltip or GameTooltip
    local previous = hovered and tip:IsOwned(hovered) and hovered
    local previousBoss = previous and previous.boss
    if previous then hideTip() else hovered = nil end
    setProjection(context)
    if bounds == unmapped then
        plan:SetScript("OnUpdate", nil)
        plan:Hide()
        menu:Hide()
        returnButton:Hide()
        followButton:Hide()
        reset:Hide()
        return
    end
    plan:Show()
    local boss = context.boss
    local first = type(plans) == "table" and plans[1] or plans or context.floor
    local floor = context.map.floors[first]
    local art = AzerothRouteFloorArt[context.id][first]
    left, top, side = art[1], art[2], art[3]
    if not bounds then
        scene:SetTexture("Interface\\AddOns\\AzerothRoutes\\Scene" .. art[4])
        terrain:SetTexture(("Interface\\AddOns\\AzerothRoutes\\Interiors\\%d-%d.tga"):format(context.id, first))
    end
    details(art, floor, first)
    if bounds then
        mainFloor:Hide()
        menu:Hide()
    elseif #context.map.floors > 1 then
        mainFloor:Hide()
        menu:Show()
        sizeMenu(context)
        UIDropDownMenu_SetText(menu, context:FloorLabel(context.floor))
    else
        menu:Hide()
        mainFloor:Show()
    end
    if not bounds and not preview and manualFloor then followButton:Show() else followButton:Hide() end
    title:SetText(context.map.name)
    title:SetWidth(followButton:IsShown() and 218 or 286)
    local done, total = visiblePins(context)
    if previousBoss and previous:IsShown() and previous.boss == previousBoss then
        -- Progress can change without moving the cursor. A recycled pin
        -- on a different floor must not inherit this boss's portrait.
        hover(previous)
    end
    if preview then
        reset:Hide()
        heading:SetText("Preview")
        objective:SetText("")
        status:SetText("Hover for details. Right-click for loot.")
        if player then player:Hide() end
        for _, d in ipairs(dots) do d:Hide() end
        plan:SetScript("OnUpdate", nil)
        layout()
        return
    end
    if bounds then reset:Hide() else reset:Show() end
    if guide:CanReset() then reset:Enable() else reset:Disable() end
    heading:SetText(("%d / %d defeated"):format(done, total))
    local target = guide.exit and guide.exit.name or guide:Entrance() and "Entrance" or (boss and boss[1])
    local halfWidth = followButton:IsShown() and 140 or 189
    if returnButton:IsShown() then halfWidth = math.min(halfWidth, returnX - panel:GetWidth()/2 - 8) end
    objective:SetWidth(2 * math.max(80, halfWidth))
    objective:SetText(target or "")
    drawPlayer(fi, x, y, facing)
    drawRoute(fi, x, y, guide:TargetInRange(fi, x, y))
    sinceUpdate = 0
    plan:SetScript("OnUpdate", updatePlayer)
    layout()
end

function view:Open()
    if not guide:Active() then return end
    manualFloor = nil
    if not WorldMapFrame:IsShown() then ShowUIPanel(WorldMapFrame); return end
    -- A teleport or a map opened from the route browser can leave another
    -- zone selected. Keep the player's chosen floor if this is already it.
    if guide.map.native and not nativeFloor(guide) and SetMapToCurrentZone then SetMapToCurrentZone() end
    panel:Show()
    switch:SetText("World map")
    self:Refresh()
end

function view:Enter()
    manualFloor = nil
    closeLoot()
    if not panel then build() end
    switch:Hide()
    if WorldMapFrame:IsShown() then self:Open() end
end

function view:Close()
    if not panel then return end
    closeLoot()
    AzerothRouteLoot:ResetFilters(panel)
    switch:Hide()
    panel:Hide()
    releasePins()
    plan:SetScript("OnUpdate", nil)
    if player then player:Hide() end
    scene:SetTexture(nil)
    terrain:SetTexture(nil)
    routing.Clear()
end
