-- WoW 3.3.5a returns player coordinates in the currently selected map.
AzerothRoutePointer = {}
local pointer = AzerothRoutePointer
local frame, heading, detail, arrow, settings, openTarget
local routeKey, target, status, lastDetail, activeFilter
local manualTarget, travelRequired, instance, tipLocating
local outdoorWidth, indoorWidth = 294, 334
local elapsedSinceUpdate = 0
local continentNames = {Kalimdor = "Kalimdor", Azeroth = "Eastern Kingdoms", Expansion01 = "Outland", Northrend = "Northrend"}
pointer.ContinentNames = continentNames
local pi = math.pi
local arrivalRadius = 7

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
    local floors = map.floors and map.floors[file]
    if floors then
        -- The streets and sewers of Dalaran have separate map projections.
        local floor = GetCurrentMapDungeonLevel and GetCurrentMapDungeonLevel()
        bounds = floors[floor]
        if not bounds then return end
    end
    if not bounds and file ~= key then return end
    local x, y = GetPlayerMapPosition("player")
    if not x or not y or (x == 0 and y == 0) or x < 0 or x > 1 or y < 0 or y > 1 then return end
    if bounds then
        x, y = bounds[1] + x * bounds[3], bounds[2] + y * bounds[4]
    else
        x, y = x * 100, y * 100
    end
    local zone = GetRealZoneText and GetRealZoneText()
    local physical = physicalZoneBounds(key, zone)
    if floors and physical ~= map.zones[file] then
        -- Dalaran is inside Crystalsong Forest's map rectangle. A city map
        -- inspected from the forest cannot establish the player's position.
        if physical then return end
        local zoneIndex = GetCurrentMapZone and GetCurrentMapZone()
        if not zone or not zoneIndex or zoneIndex < 1 or not GetMapZones or not GetCurrentMapContinent
           or select(zoneIndex, GetMapZones(GetCurrentMapContinent())) ~= zone then return end
        cachedBounds = map.zones[file] -- Wrath supplies zone names in the client locale.
        physical = cachedBounds
    end
    if physical and physical ~= bounds then
        -- A browsed map can overlap a different landmass in continent artwork.
        -- Accept projected coordinates only on the character's actual terrain.
        if (bounds and physical[5] ~= bounds[5])
           or x < physical[1] or x > physical[1] + physical[3]
           or y < physical[2] or y > physical[2] + physical[4] then return end
    end
    -- All of Outland shares one travel region, including the air between
    -- its zone rectangles. Other continents have separate travel regions.
    return x, y, (physical and physical[5]) or (bounds and bounds[5])
        or (key == "Expansion01" and 1) or regionAt(map, x, y)
end

-- Keep the older per-character exclusive filter when upgrading to checkboxes.
local presets = {
    all = {dungeons = true, raids = true, exploration = true},
    dungeons = {dungeons = true}, raids = {raids = true}, exploration = {exploration = true}, none = {},
}

local function selection(value)
    if type(value) == "table" then return value end
    return presets[value] or presets.all
end

function pointer:NormalizeFilter(value)
    local choices = selection(value)
    return {dungeons = choices.dungeons == true, raids = choices.raids == true,
            exploration = choices.exploration == true}
end

function pointer:Includes(kind, filter)
    local choices = selection(filter)
    if kind == "portal" or kind == "alternate" then return choices.dungeons end
    if kind == "raid" then return choices.raids end
    if kind == "explore" then return choices.exploration end
    return kind == "start" and choices.dungeons and choices.raids and choices.exploration
end

-- Expansion tags on instances take precedence over their geographical zone.
local tbcZones = {
    AzuremystIsle = true, BloodmystIsle = true, TheExodar = true,
    EversongWoods = true, Ghostlands = true, SilvermoonCity = true, Sunwell = true,
}

function pointer:Expansion(key, point)
    if point[14] then return point[14] end
    if key == "Northrend" then return "wrath" end
    if key == "Expansion01" or tbcZones[point[2]] then return "tbc" end
    return "classic"
end

function pointer:NormalizeExpansions(value)
    if type(value) == "table" then
        return {classic = value.classic == true, tbc = value.tbc == true, wrath = value.wrath == true}
    end
    local all = value == nil or value == "all"
    return {classic = all or value == "classic", tbc = all or value == "tbc", wrath = all or value == "wrath"}
end

function pointer:NormalizeContinents(value)
    if type(value) == "table" then
        local eastern, kalimdor = value.Azeroth == true, value.Kalimdor == true
        -- Missing flags mean the continent was added after this save. Expand
        -- an old "all" selection while preserving custom choices and opt-outs.
        local outland = value.Expansion01
        if outland == nil then outland = eastern and kalimdor end
        local north = value.Northrend
        if north == nil then north = eastern and kalimdor and outland end
        return {Azeroth = eastern, Kalimdor = kalimdor, Expansion01 = outland == true, Northrend = north == true}
    end
    local all = value == nil or value == "all"
    return {Azeroth = all or value == "ek", Kalimdor = all or value == "kalimdor",
            Expansion01 = all or value == "outland", Northrend = all or value == "northrend"}
end

function pointer:Matches(key, point, activities, expansions, continents)
    local kind = point[4]
    if not self:Includes(kind, activities) then return false end
    if kind == "explore" or kind == "start" then
        return not continents or continents[key]
    end
    return not expansions or expansions[self:Expansion(key, point)] or expansions[point.alsoExpansion] == true
end

local function completionLabel(filter)
    local choices = selection(filter)
    if choices.dungeons and choices.raids and choices.exploration then return "route" end
    local labels = {}
    for _, name in ipairs({"dungeons", "raids", "exploration"}) do
        if choices[name] then labels[#labels + 1] = name end
    end
    return table.concat(labels, " + ")
end

-- SetMapToCurrentZone changes the global map, so only repair the selection when
-- it is hidden. Keep the last fix if the player browses a different map.
local positionKey, positionZone, positionSource, positionX, positionY, positionRegion
local probeKey, probeZone, probeFile
local routeArea, zonePlan, planningPaused

function pointer:SamplePosition(key, mayChangeMap, pausePlanning)
    planningPaused = pausePlanning
    if not key or not AzerothRoutePointerMaps[key] or IsInInstance() then
        positionKey, positionZone, positionSource, positionX = nil, nil, nil, nil
        probeKey, routeArea, zonePlan = nil, nil, nil
        return
    end
    local zone = GetRealZoneText and GetRealZoneText() or ""
    -- A flight through the Nether can leave and re-enter the same zone.
    -- Keep the previous plan there without projecting old coordinates.
    local gap = key == "Expansion01" and (zone == "Twisting Nether" or zone == "The Twisting Nether")
    local area = gap and positionKey == key and routeArea or physicalZoneBounds(key, zone)
    if pausePlanning or key ~= positionKey or area ~= routeArea then zonePlan = nil end
    routeArea = area
    local x, y, region, source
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
    positionKey, positionZone, positionSource = key, zone, source
    positionX, positionY, positionRegion = x, y, region
end

-- A plan starts at the first measured position. Keep its first stop steady
-- while moving or browsing, and replan from the new fix when credit changes.
local function plannedDiscovery(map, stops, pending, exits, fallback)
    local signature = table.concat(pending, ",") .. "/" .. table.concat(exits, ",")
    if not zonePlan or zonePlan.signature ~= signature then
        zonePlan = nil
        if positionSource ~= "live" and positionSource ~= "last" then return fallback end
        local search = AzerothRouteZoneRoute.New(map, stops, pending, exits, positionX, positionY)
        zonePlan = {signature = signature, search = search, first = search.order[1]}
    end
    return zonePlan.first
end

-- Only the initial route and the final result can change the tracker. Never
-- scan achievement or map data for an intermediate search step.
function pointer:AdvanceZoneRoute()
    local search = zonePlan and zonePlan.search
    if search and not search.complete and AzerothRouteZoneRoute.Step(search, 16) then
        if zonePlan.first ~= search.order[1] then
            zonePlan.first = search.order[1]
            return true
        end
    end
end

-- An already credited discovery can be revisited without a second achievement
-- event. Use only a live fix on the waypoint's terrain to confirm arrival.
function pointer:AtExplorationWaypoint(key, number)
    if positionKey ~= key or positionSource ~= "live" or not positionRegion
       or (UnitOnTaxi and UnitOnTaxi("player")) then return false end
    local stop = AzerothRouteData[key].stops[number]
    local map = AzerothRoutePointerMaps[key]
    if not stop or stop[4] ~= "explore" or map.zones[stop[2]][5] ~= positionRegion then return false end
    local east = (stop[7] - positionX) * map.width / 100
    local south = (stop[8] - positionY) * map.height / 100
    return east * east + south * south <= arrivalRadius * arrivalRadius
end

function pointer:Nearest(key, filter, expansions, continents)
    local route = AzerothRouteData[key]
    if not route then return nil, "order" end
    local map = AzerothRoutePointerMaps[key]
    local located = positionKey == key and positionX ~= nil
    local physical = positionKey == key and routeArea
    local zoneBest, zoneDistance
    local pending, exits
    if physical then pending, exits = {}, {} end
    local best, bestTransfer, bestDistance
    for n = 1, route.numbered do
        local stop = route.stops[n]
        if stop[4] ~= "start" and self:Matches(key, stop, filter, expansions, continents) and AzerothRouteProgress.Status(key, n) ~= "done" then
            if not located and not physical then return n, "order" end
            local bounds = map.zones[stop[2]]
            local distance = n -- numbered order if only the zone is known
            if located then
                local east = (stop[7] - positionX) * map.width
                local south = (stop[8] - positionY) * map.height
                distance = east * east + south * south
            end
            if physical and stop[4] == "explore" then
                if bounds == physical then
                    pending[#pending + 1] = n
                elseif bounds[5] == physical[5] then
                    exits[#exits + 1] = n
                end
            end
            if physical and physical == bounds then
                if not zoneBest or distance < zoneDistance then
                    zoneBest, zoneDistance = n, distance
                end
            end
            -- Islands and phased map regions can be close on the continent art
            -- but require a boat or portal. Exhaust reachable terrain first.
            local transfer = positionRegion and positionRegion ~= bounds[5] and 1 or 0
            if not best or transfer < bestTransfer or (transfer == bestTransfer and distance < bestDistance) then
                best, bestTransfer, bestDistance = n, transfer, distance
            end
        end
    end
    if physical then
        if #pending > 0 then best = zoneBest end
        -- Local entrances still compete under mixed filters. At a discovery
        -- itself, let the client register credit before sending players away.
        if #pending > 1 and not planningPaused and route.stops[zoneBest][4] == "explore"
           and not (positionSource == "live" and zoneDistance <= (arrivalRadius * 100)^2) then
            best = plannedDiscovery(map, route.stops, pending, exits, zoneBest)
        else
            zonePlan = nil
        end
    end
    return best, located and positionSource or "order"
end

local function directionToStop()
    if not GetPlayerFacing or IsInInstance() then return end
    if UnitOnTaxi and UnitOnTaxi("player") then return end
    local map = AzerothRoutePointerMaps[routeKey]
    local x, y, region = mapPosition(routeKey)
    local live = x ~= nil
    if not live then
        -- Wrath reports coordinates relative to the displayed map. Browsing can
        -- make them unavailable while the player's zone and facing stay valid.
        if not WorldMapFrame or not WorldMapFrame:IsShown() or positionKey ~= routeKey
           or not positionX or not GetRealZoneText or positionZone ~= GetRealZoneText()
           or positionZone == "" then return end
        x, y, region = positionX, positionY, positionRegion
    end
    local destination = map.zones[target[2]]
    if not destination or not region then return end
    local east = (target[7] - x) * map.width / 100
    local south = (target[8] - y) * map.height / 100
    local distance = math.sqrt(east * east + south * south)
    -- Separate travel regions (e.g. Quel'Thalas and the Plaguelands) share
    -- compass coordinates on the continent map. Report yards only on common terrain.
    local yards = live and region == destination[5] and distance or nil
    local facing = GetPlayerFacing()
    if distance <= arrivalRadius or not facing then return nil, yards end
    -- Client facing increases counterclockwise from north; frames rotate clockwise.
    local clockwise = math.atan2(east, -south) + facing
    local index = math.floor(clockwise * 8 / pi + 0.5) % 16
    return index, yards
end

local function showArrow(index)
    if index then
        local col, row = index % 8, math.floor(index / 8)
        arrow:SetTexCoord(col / 8, (col + 1) / 8, row / 2, (row + 1) / 2)
        arrow:Show()
    else
        arrow:Hide()
    end
end

local function renderDirection()
    if instance then
        local index, text = instance:Direction()
        showArrow(index)
        if text ~= lastDetail then
            detail:SetText(text)
            if lastDetail and GameTooltip:IsOwned(frame) and GameTooltip:IsShown()
               and tipLocating ~= instance:Locating() then frame:ShowRouteTip() end
            lastDetail = text
        end
        return
    end
    if not target then arrow:Hide(); return end
    if travelRequired then
        arrow:Hide()
        local text = "Travel to " .. continentNames[routeKey]
        if text ~= lastDetail then detail:SetText(text); lastDetail = text end
        return
    end
    local index, yards = directionToStop()
    showArrow(index)
    local zone = AzerothRouteData[routeKey].zones[target[2]][1]
    local text = ("%s  %.1f, %.1f"):format(zone, target[5], target[6])
    if yards then text = text .. ("   %d yd"):format(math.floor(yards + 0.5)) end
    if text ~= lastDetail then detail:SetText(text); lastDetail = text end
end

local function savePosition()
    frame:StopMovingOrSizing()
    frame.moving = false
    local x, y = frame:GetCenter()
    local ux, uy = UIParent:GetCenter()
    if x and y and ux and uy then
        settings.pointerPosition = {(x - ux) / UIParent:GetWidth(), (y - uy) / UIParent:GetHeight()}
    end
end

local function placeFrame(position)
    frame:ClearAllPoints()
    if type(position) == "table" and type(position[1]) == "number" and type(position[2]) == "number" then
        frame:SetPoint("CENTER", UIParent, "CENTER", position[1] * UIParent:GetWidth(), position[2] * UIParent:GetHeight())
    else
        frame:SetPoint("TOP", UIParent, "TOP", 0, -90)
    end
end

function pointer:SetLocked(locked)
    if not frame then return end
    if locked and frame.moving then savePosition() end
    frame:SetMovable(not locked)
end

function pointer:ResetPosition()
    if not frame then return end
    if frame.moving then
        frame:StopMovingOrSizing()
        frame.moving = false
    end
    placeFrame(nil)
end

function pointer:Initialize(savedSettings, onClick)
    if frame then return end
    settings, openTarget = savedSettings, onClick
    frame = CreateFrame("Button", nil, UIParent)
    frame:SetWidth(outdoorWidth); frame:SetHeight(48)
    frame:SetClampedToScreen(true)
    self:SetLocked(settings.pointerLocked ~= false)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:RegisterForClicks("LeftButtonUp")
    placeFrame(settings.pointerPosition)
    local background = frame:CreateTexture(nil, "BACKGROUND")
    background:SetAllPoints(frame)
    background:SetTexture(0.06, 0.05, 0.04, 0.78)
    arrow = frame:CreateTexture(nil, "ARTWORK")
    arrow:SetWidth(30); arrow:SetHeight(30)
    arrow:SetPoint("LEFT", frame, "LEFT", 5, 0)
    arrow:SetTexture("Interface\\AddOns\\AzerothRoutes\\Pointer")
    heading = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    heading:SetPoint("TOPLEFT", frame, "TOPLEFT", 39, -5)
    heading:SetWidth(outdoorWidth - 45)
    heading:SetJustifyH("LEFT"); heading:SetHeight(17)
    detail = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    detail:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 39, 6)
    detail:SetWidth(outdoorWidth - 45)
    detail:SetJustifyH("LEFT"); detail:SetHeight(14)
    frame:SetScript("OnDragStart", function(self)
        if settings.pointerLocked ~= false then return end
        self.dragging, self.moving = true, true
        self:StartMoving()
    end)
    frame:SetScript("OnDragStop", function(self) if self.moving then savePosition() end end)
    frame:SetScript("OnHide", function(self)
        if self.moving then savePosition() end
        if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end)
    frame:SetScript("OnMouseDown", function(self) self.dragging = false end)
    frame:SetScript("OnClick", function(self)
        if self.dragging then return end
        if instance then instance:Open() elseif openTarget then openTarget() end
    end)
    function frame:ShowRouteTip()
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        GameTooltip:ClearLines()
        if instance then
            GameTooltip:AddLine(instance.map.name, 1, 0.84, 0.44, true)
            if instance.exit then
                GameTooltip:AddLine(instance.exit.name, 1, .84, .44, true)
                GameTooltip:AddLine(instance.exit.hint, 1, .87, .58, true)
            elseif instance.boss then
                GameTooltip:AddLine(instance.boss[1], 1, .84, .44, true)
                if instance.boss.summon then GameTooltip:AddLine(instance.boss.summon, .88, .65, 1, true) end
                AzerothRouteBossInfo.Add(GameTooltip, instance, instance.boss)
            end
            tipLocating = instance:Locating()
            if tipLocating then
                GameTooltip:AddLine("Keep moving normally. Guidance resumes when your position is clear.", 1, .87, .58, true)
            elseif instance.boss then
                if instance:Automatic() then
                    local hint = instance.id == 532 and "On the Gatehouse stairs, follow the arrow to the landing."
                        or instance.boss.levels and "At a level change, follow the arrow along the route."
                        or "The arrow points toward the boss."
                    GameTooltip:AddLine(hint, 1, 0.87, 0.58, true)
                    GameTooltip:AddLine("Shift-click empty terrain on the map to correct your position.", 1, 0.87, 0.58, true)
                else
                    GameTooltip:AddLine("Click empty terrain on the map to correct your position.", 1, 0.87, 0.58, true)
                end
            end
        elseif target then
            GameTooltip:AddLine(target[3], 1, 0.84, 0.44, true)
            if target[13] ~= "" then GameTooltip:AddLine(target[13], 1, 1, 1, true) end
            AzerothRouteOptions.AddInstanceTooltip(GameTooltip, routeKey, target[1])
            if status == "redo" then
                local hint = (target[4] == "portal" or target[4] == "raid") and "Defeat the required boss or bosses to finish this repeat."
                    or "Make this area current and visit its waypoint, or mark it done in Azeroth Routes."
                GameTooltip:AddLine(hint, 1, 0.87, 0.58, true)
            elseif status == "unknown" then
                GameTooltip:AddLine("Check your achievement progress for this stop.", 1, 0.87, 0.58, true)
            end
            GameTooltip:AddLine("Arrow points directly to the waypoint. Yards appear on shared terrain.", 0.86, 0.84, 0.76, true)
        end
        local hint = settings.pointerLocked ~= false and "Click to open the route. Position locked."
            or "Click to open the route. Drag to move."
        GameTooltip:AddLine(hint, 0.86, 0.84, 0.76, true)
        GameTooltip:Show()
    end
    frame:SetScript("OnEnter", frame.ShowRouteTip)
    frame:SetScript("OnLeave", function(self)
        if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end)
    frame:SetScript("OnUpdate", function(_, elapsed)
        elapsedSinceUpdate = elapsedSinceUpdate + elapsed
        if elapsedSinceUpdate >= 0.2 then elapsedSinceUpdate = 0; renderDirection() end
    end)
    frame:Hide()
end

-- Make room for the full floor name and yardage without resizing on every step.
local function setInstance(guide)
    if instance == guide then return end
    instance = guide
    local width = guide and indoorWidth or outdoorWidth
    frame:SetWidth(width)
    heading:SetWidth(width - 45)
    detail:SetWidth(width - 45)
    detail:SetHeight(guide and 17 or 14)
    detail:SetFontObject(guide and GameFontHighlight or GameFontHighlightSmall)
    if guide then detail:SetTextColor(.38, .94, 1) else detail:SetTextColor(1, 1, 1) end
end

function pointer:Instance(guide, enabled)
    if not frame then return end
    routeKey, target, status, lastDetail = nil, nil, nil, nil
    setInstance(guide)
    if not guide or not enabled then frame:Hide(); return end
    if guide:Entrance() then
        heading:SetText(guide.exit and guide.exit.name or "Entrance")
    elseif guide.boss then
        heading:SetText(guide.boss[1])
    else
        heading:SetText("Boss route complete")
    end
    renderDirection()
    frame:Show()
    -- A kill can advance the route while the mouse stays on the tracker.
    if GameTooltip:IsOwned(frame) and GameTooltip:IsShown() then frame:ShowRouteTip() end
end

function pointer:Update(key, number, newStatus, enabled, filter, manual, travel)
    if not frame then return end
    setInstance(nil)
    if not enabled or not AzerothRouteData[key] then
        frame:Hide(); routeKey, target, status = nil, nil, nil
        return
    end
    local newTarget = number and AzerothRouteData[key].stops[number]
    if key ~= routeKey or newTarget ~= target or newStatus ~= status or filter ~= activeFilter
       or manual ~= manualTarget or travel ~= travelRequired then
        routeKey, target, status, activeFilter = key, newTarget, newStatus, filter
        manualTarget, travelRequired = manual, travel
        lastDetail = nil
        if target then
            heading:SetText(target[3])
            renderDirection()
        elseif status == "empty" then
            heading:SetText(continentNames[key])
            detail:SetText("No objectives match your filters here.")
            arrow:Hide()
        elseif status == "selectionComplete" then
            heading:SetText("Selected objectives complete")
            detail:SetText(continentNames[key])
            arrow:Hide()
        elseif status == "complete" then
            local label = completionLabel(filter)
            heading:SetText(continentNames[key] .. " " .. label .. " complete")
            detail:SetText("All objectives in this selection are complete.")
            arrow:Hide()
        else
            heading:SetText(continentNames[key]); detail:SetText("Checking achievement progress…"); arrow:Hide()
        end
    end
    frame:Show()
end
