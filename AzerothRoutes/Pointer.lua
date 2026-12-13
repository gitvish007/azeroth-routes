-- WoW 3.3.5a returns player coordinates in the currently selected map.
AzerothRoutePointer = {}
local pointer = AzerothRoutePointer
local frame, heading, detail, arrow, settings, openTarget
local routeKey, target, status, lastDetail, activeFilter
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

local cachedKey, cachedZone, cachedBounds
local function physicalZoneBounds(key, zone)
    if not zone or zone == "" then return end
    if key == cachedKey and zone == cachedZone then return cachedBounds end
    local map = AzerothRoutePointerMaps[key]
    cachedKey, cachedZone, cachedBounds = key, zone, nil
    for file, area in pairs(AzerothRouteData[key].zones) do
        if area[1] == zone then cachedBounds = map.zones[file]; return cachedBounds end
    end
    -- Also match capitals without a numbered stop, such as Thunder Bluff.
    local compact = zone:gsub("[%s']", ""):lower()
    for file, bounds in pairs(map.zones) do
        if file:lower() == compact then cachedBounds = bounds; return bounds end
    end
end

-- Read player coordinates through the selected zone/city or continent transform.
local function mapPosition(key)
    if not GetPlayerMapPosition then return end
    local map = AzerothRoutePointerMaps[key]
    local file = GetMapInfo()
    local bounds = map.zones[file]
    if not bounds and file ~= key then return end
    local x, y = GetPlayerMapPosition("player")
    if not x or not y or (x == 0 and y == 0) or x < 0 or x > 1 or y < 0 or y > 1 then return end
    if bounds then
        x, y = bounds[1] + x * bounds[3], bounds[2] + y * bounds[4]
    else
        x, y = x * 100, y * 100
    end
    local physical = physicalZoneBounds(key, GetRealZoneText and GetRealZoneText())
    if physical and physical ~= bounds then
        -- A browsed map can overlap a different landmass in continent artwork.
        -- Accept projected coordinates only on the character's actual terrain.
        if (bounds and physical[5] ~= bounds[5])
           or x < physical[1] or x > physical[1] + physical[3]
           or y < physical[2] or y > physical[2] + physical[4] then return end
    end
    return x, y, (physical and physical[5]) or (bounds and bounds[5]) or regionAt(map, x, y)
end

function pointer:Includes(kind, filter)
    if filter == "dungeons" then return kind == "portal" or kind == "alternate" end
    if filter == "exploration" then return kind == "explore" end
    return true
end

-- SetMapToCurrentZone changes the global map, so only repair the selection when
-- it is hidden. Keep the last fix if the player browses a different map.
local positionKey, positionZone, positionSource, positionX, positionY, positionRegion
local probeKey, probeZone, probeFile

local instanceNames = {
    ["temple of atal'hakkar"] = "sunken temple",
    ["stormwind stockade"] = "stockade",
    ["escape from durnholde keep"] = "old hillsbrad foothills",
    ["escape from durnholde"] = "old hillsbrad foothills",
    ["opening of the dark portal"] = "black morass",
}

local function normalizeInstance(name)
    return (name:gsub("’", "'"):lower():gsub("^the ", ""))
end

-- Most dungeon maps do not share outdoor coordinates. Rank the next objective
-- from the entrance, including when a character logs in inside an instance.
local function instanceEntrance(key, name)
    if not name or name == "" then return end
    local route, map = AzerothRouteData[key], AzerothRoutePointerMaps[key]
    name = normalizeInstance(name)
    name = instanceNames[name] or name
    local best, bestDistance
    for _, stop in ipairs(route.stops) do
        if stop[4] == "portal" then
            local base = normalizeInstance(stop[3]:match("^(.-) · ") or stop[3])
            if name == base or (name == "dire maul" and base:match("^dire maul ")) then
                local distance = 0
                if positionKey == key and positionX then
                    local east = (stop[7] - positionX) * map.width
                    local south = (stop[8] - positionY) * map.height
                    distance = east * east + south * south
                end
                if not best or distance < bestDistance then best, bestDistance = stop, distance end
            end
        end
    end
    return best
end

function pointer:SamplePosition(key, mayChangeMap)
    if not key or not AzerothRoutePointerMaps[key] then
        positionKey, positionZone, positionSource, positionX = nil, nil, nil, nil
        probeKey = nil
        return
    end
    local zone = GetRealZoneText and GetRealZoneText() or ""
    local x, y, region, source
    if IsInInstance() then
        local name = GetInstanceInfo and GetInstanceInfo() or zone
        if key == positionKey and name == positionZone and positionSource == "instance" then return end
        local stop = instanceEntrance(key, name)
        if stop then
            x, y, region = stop[7], stop[8], AzerothRoutePointerMaps[key].zones[stop[2]][5]
            source = "instance"
        end
        zone = name
    else
        x, y, region = mapPosition(key)
        if not x and mayChangeMap and GetPlayerMapPosition and SetMapToCurrentZone then
            local file = GetMapInfo()
            if probeKey ~= key or probeFile ~= file or probeZone ~= zone then
                SetMapToCurrentZone()
                probeKey, probeFile, probeZone = key, GetMapInfo(), zone
                x, y, region = mapPosition(key)
            end
        end
        if x then
            source = "live"
            probeKey = nil
        elseif positionKey == key and positionZone == zone and (positionSource == "live" or positionSource == "last") then
            positionSource = "last"
            return
        elseif GetPlayerMapPosition then
            local bounds = physicalZoneBounds(key, zone)
            if bounds then
                x, y, region = bounds[1] + bounds[3] / 2, bounds[2] + bounds[4] / 2, bounds[5]
                source = "zone"
            end
        end
    end
    positionKey, positionZone, positionSource = key, zone, source
    positionX, positionY, positionRegion = x, y, region
end

function pointer:Nearest(key, filter)
    local route = AzerothRouteData[key]
    if not route then return nil, "order" end
    local map = AzerothRoutePointerMaps[key]
    local located = positionKey == key and positionX ~= nil
    local best, bestTransfer, bestDistance
    for n = 1, route.numbered do
        local stop = route.stops[n]
        if stop[4] ~= "start" and self:Includes(stop[4], filter) and AzerothRouteProgress.Status(key, n) ~= "done" then
            if not located then return n, "order" end
            -- Islands and phased map regions can be close on the continent art
            -- but require a boat or portal. Exhaust reachable terrain first.
            local region = map.zones[stop[2]][5]
            local transfer = positionRegion and positionRegion ~= region and 1 or 0
            local east = (stop[7] - positionX) * map.width
            local south = (stop[8] - positionY) * map.height
            local distance = east * east + south * south
            if not best or transfer < bestTransfer or (transfer == bestTransfer and distance < bestDistance) then
                best, bestTransfer, bestDistance = n, transfer, distance
            end
        end
    end
    return best, located and positionSource or "order"
end

local function directionToStop()
    if not GetPlayerFacing or IsInInstance() then return end
    if UnitOnTaxi and UnitOnTaxi("player") then return end
    local map = AzerothRoutePointerMaps[routeKey]
    local x, y, region = mapPosition(routeKey)
    if not x then return end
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
            if status == "redo" then
                local hint = target[4] == "portal" and "Defeat the required dungeon boss or bosses to finish this repeat."
                    or "Mark this exploration repeat done in Interface Options or on the map pin."
                GameTooltip:AddLine(hint, 1, 0.87, 0.58, true)
            end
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

function pointer:Update(key, number, newStatus, enabled, filter)
    if not frame then return end
    if not enabled or not AzerothRouteData[key] then
        frame:Hide(); routeKey, target, status = nil, nil, nil
        return
    end
    local newTarget = number and AzerothRouteData[key].stops[number]
    if key ~= routeKey or newTarget ~= target or newStatus ~= status or filter ~= activeFilter then
        routeKey, target, status, activeFilter = key, newTarget, newStatus, filter
        lastDetail = nil
        if target then
            local verb = status == "unknown" and "Verify" or status == "redo" and "Redo" or "Next"
            heading:SetText(("%s #%d  %s"):format(verb, target[1], target[3]))
            renderDirection()
        elseif status == "complete" then
            local label = filter == "dungeons" and "dungeons" or filter == "exploration" and "exploration" or "route"
            heading:SetText(continentNames[key] .. " " .. label .. " complete")
            detail:SetText("All objectives in this selection are complete.")
            arrow:Hide()
        else
            heading:SetText(continentNames[key]); detail:SetText("Checking achievement progress…"); arrow:Hide()
        end
    end
    frame:Show()
end
