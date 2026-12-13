-- Live guidance uses the player-position API only when its selected map has known bounds.
-- It never switches the world map to obtain a position.
AzerothRoutePointer = {}
local pointer = AzerothRoutePointer
local frame, heading, detail, arrow, settings, openTarget
local routeKey, target, status, lastDetail
local elapsedSinceUpdate = 0
local continentNames = {Kalimdor = "Kalimdor", Azeroth = "Eastern Kingdoms"}
local pi = math.pi

local function regionAt(map, x, y)
    -- Overlapping bounds can belong to separated terrain (e.g. Ghostlands and
    -- the Plaguelands). Suppress a continent-map arrow if the result is ambiguous.
    local region
    for _, zone in pairs(map.zones) do
        if x >= zone[1] and x <= zone[1] + zone[3]
           and y >= zone[2] and y <= zone[2] + zone[4] then
            if region and region ~= zone[5] then return nil end
            region = zone[5]
        end
    end
    return region
end

local function directionToStop()
    if not GetPlayerMapPosition or not GetPlayerFacing or IsInInstance() then return end
    if UnitOnTaxi and UnitOnTaxi("player") then return end
    local map = AzerothRoutePointerMaps[routeKey]
    local file = GetMapInfo()
    if not file then return end
    local source = map.zones[file]
    if file ~= routeKey and not source then return end
    local x, y = GetPlayerMapPosition("player")
    if not x or not y or (x == 0 and y == 0) or x < 0 or x > 1 or y < 0 or y > 1 then return end
    local region
    if source then
        x, y = source[1] + x * source[3], source[2] + y * source[4]
        region = source[5]
    else
        x, y = x * 100, y * 100
        region = regionAt(map, x, y)
    end
    local destination = map.zones[target[2]]
    if not destination or not region or region ~= destination[5] then return end
    local east = (target[7] - x) * map.width / 100
    local south = (target[8] - y) * map.height / 100
    local yards = math.sqrt(east * east + south * south)
    local facing = GetPlayerFacing()
    if yards < 10 or not facing then return nil, yards end
    -- Client facing increases counterclockwise from north; frames rotate clockwise.
    local clockwise = math.atan2(east, -south) + facing
    local index = math.floor(clockwise * 8 / pi + 0.5) % 16
    return index, yards
end

local function renderDirection()
    if not target then arrow:Hide(); return end
    local index, yards = directionToStop()
    if index then
        local col, row = index % 8, math.floor(index / 8)
        arrow:SetTexCoord(col / 8, (col + 1) / 8, row / 2, (row + 1) / 2)
        arrow:Show()
    else
        arrow:Hide()
    end
    local zone = AzerothRouteData[routeKey].zones[target[2]][1]
    local text = ("%s  %.1f, %.1f"):format(zone, target[5], target[6])
    if yards then text = text .. ("   %d yd"):format(math.floor(yards + 0.5)) end
    if text ~= lastDetail then detail:SetText(text); lastDetail = text end
end

local function savePosition()
    frame:StopMovingOrSizing()
    local x, y = frame:GetCenter()
    local ux, uy = UIParent:GetCenter()
    if x and y and ux and uy then
        settings.pointerPosition = {(x - ux) / UIParent:GetWidth(), (y - uy) / UIParent:GetHeight()}
    end
end

function pointer:Initialize(savedSettings, onClick)
    if frame then return end
    settings, openTarget = savedSettings, onClick
    frame = CreateFrame("Button", nil, UIParent)
    frame:SetWidth(294); frame:SetHeight(48)
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:RegisterForClicks("LeftButtonUp")
    local position = settings.pointerPosition
    if type(position) == "table" and type(position[1]) == "number" and type(position[2]) == "number" then
        frame:SetPoint("CENTER", UIParent, "CENTER", position[1] * UIParent:GetWidth(), position[2] * UIParent:GetHeight())
    else
        frame:SetPoint("TOP", UIParent, "TOP", 0, -90)
    end
    local background = frame:CreateTexture(nil, "BACKGROUND")
    background:SetAllPoints(frame)
    background:SetTexture(0.06, 0.05, 0.04, 0.78)
    arrow = frame:CreateTexture(nil, "ARTWORK")
    arrow:SetWidth(30); arrow:SetHeight(30)
    arrow:SetPoint("LEFT", frame, "LEFT", 5, 0)
    arrow:SetTexture("Interface\\AddOns\\AzerothRoutes\\Pointer")
    heading = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    heading:SetPoint("TOPLEFT", frame, "TOPLEFT", 39, -5)
    heading:SetWidth(249)
    heading:SetJustifyH("LEFT"); heading:SetHeight(17)
    detail = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    detail:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 39, 6)
    detail:SetWidth(249)
    detail:SetJustifyH("LEFT"); detail:SetHeight(14)
    frame:SetScript("OnDragStart", function(self) self.dragging = true; self:StartMoving() end)
    frame:SetScript("OnDragStop", function(self) savePosition() end)
    frame:SetScript("OnMouseDown", function(self) self.dragging = false end)
    frame:SetScript("OnClick", function(self) if not self.dragging and openTarget then openTarget() end end)
    frame:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        if target then
            GameTooltip:AddLine(("#%d  %s"):format(target[1], target[3]), 1, 0.84, 0.44, true)
            if target[13] ~= "" then GameTooltip:AddLine(target[13], 1, 1, 1, true) end
            if status == "redo" then GameTooltip:AddLine("After the repeat, right-click the numbered map pin to mark it done.", 1, 0.87, 0.58, true) end
            GameTooltip:AddLine("Arrow and yards show the direct bearing to the waypoint.", 0.86, 0.84, 0.76, true)
        end
        GameTooltip:AddLine("Click to open the route. Drag to move.", 0.86, 0.84, 0.76, true)
        GameTooltip:Show()
    end)
    frame:SetScript("OnLeave", function() GameTooltip:Hide() end)
    frame:SetScript("OnUpdate", function(_, elapsed)
        elapsedSinceUpdate = elapsedSinceUpdate + elapsed
        if elapsedSinceUpdate >= 0.2 then elapsedSinceUpdate = 0; renderDirection() end
    end)
    frame:Hide()
end

function pointer:Update(key, number, newStatus, enabled)
    if not frame then return end
    if not enabled or not AzerothRouteData[key] then
        frame:Hide(); routeKey, target, status = nil, nil, nil
        return
    end
    local newTarget = number and AzerothRouteData[key].stops[number]
    if key ~= routeKey or newTarget ~= target or newStatus ~= status then
        routeKey, target, status = key, newTarget, newStatus
        lastDetail = nil
        if target then
            local verb = status == "unknown" and "Verify" or status == "redo" and "Redo" or "Next"
            heading:SetText(("%s #%d  %s"):format(verb, target[1], target[3]))
            renderDirection()
        elseif status == "complete" then
            heading:SetText(continentNames[key] .. " route complete")
            detail:SetText("All tracked route objectives are complete.")
            arrow:Hide()
        else
            heading:SetText(continentNames[key]); detail:SetText("Checking achievement progress…"); arrow:Hide()
        end
    end
    frame:Show()
end
