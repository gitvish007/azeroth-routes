-- World of Warcraft 3.3.5a (12340). World map selection and player location
-- are separate: a player can browse Silvermoon while standing in Orgrimmar.
local routes = AzerothRouteData
local progress = AzerothRouteProgress
local pointer = AzerothRoutePointer
local instances = AzerothRouteInstances
local instanceMap = AzerothRouteInstanceMap
local following = {}
local targets, counts = {}, {}
local nextButton

local continents = { Kalimdor = 1, Azeroth = 2, Expansion01 = 3, Northrend = 4 }
local displayNames = pointer.ContinentNames
local fileRoute, zoneRoute = {}, {}
local playerRoute, lastKnownRoute, viewedRoute, settings
local currentKey, currentNumber
local canvas, toolbar, visibility, previous, upcoming, overview, title, routeTexture
local toolbarBottom = 5
local controls
local drawn = { used = 0, shown = 0 }
local dots = { used = 0, shown = 0, layer = "ARTWORK" }
local stems = { used = 0, shown = 0, layer = "BACKGROUND" }
local layout = {}
local events = CreateFrame("Frame")
local suspended, combatListening, repeatListening, textureKey, updateInterior, entrance, outdoors

local function updateCombatListener()
    repeatListening = suspended and progress.HasInstanceRepeats(suspended) or false
    local need = instances:Active() or repeatListening
    if need == combatListening then return end
    combatListening = need
    if need then events:RegisterEvent("COMBAT_LOG_EVENT_UNFILTERED")
    else events:UnregisterEvent("COMBAT_LOG_EVENT_UNFILTERED") end
end

local function trackingSelected()
    if currentKey then return true end
    local filter = settings.filter
    local expansions = settings.expansions
    local exploration = settings.continents
    return (filter.exploration and (exploration.Azeroth or exploration.Kalimdor or exploration.Expansion01 or exploration.Northrend))
        or ((filter.dungeons or filter.raids) and (expansions.classic or expansions.tbc or expansions.wrath))
end
local render
local function updatePointer()
    if not settings then return end
    if instances:Active() then
        pointer:Instance(instances, settings.enabled)
        return
    end
    local key = currentKey or playerRoute
    local n = currentNumber or targets[key]
    local state = n and progress.Status(key, n) or 'complete'
    local count = counts[key]
    if not n and count then
        if count[2] == 0 then state = 'empty'
        elseif not count.fullRoute then state = 'selectionComplete' end
    end
    if n and progress.Override(key, n) == 'redo' then state = 'redo' end
    pointer:Update(key, n, state, settings.enabled and not suspended and trackingSelected(), settings.filter,
                   currentKey ~= nil, key ~= playerRoute)
end

local shades = {
    explore = {0.70, 0.93, 0.88},
    portal = {0.84, 0.66, 1},
    raid = {1, 0.49, 0.36},
    alternate = {0.81, 0.80, 0.76},
}
local captions = {explore = "Exploration", portal = "Dungeon entrance", raid = "Raid entrance", alternate = "Optional entrance"}
local selectedColor = {1, 0.79, 0.29}

local function canonicalName(name)
    if type(name) ~= "string" or name == "" then return nil end
    return (name:gsub("’", "'"):lower())
end

local function registerName(lookup, name, key)
    local normalized = canonicalName(name)
    if normalized then lookup[normalized] = key end
end

local function indexLocations()
    for key, continentID in pairs(continents) do
        for _, name in ipairs({GetMapZones(continentID)}) do
            registerName(zoneRoute, name, key)
        end
    end
    -- Use the outdoor route's geographical continent for starter zones
    -- that share Outland's underlying instance map.
    for key, route in pairs(routes) do
        fileRoute[key] = key
        for file, zone in pairs(route.zones) do
            fileRoute[file] = key
            registerName(zoneRoute, zone[1], key)
        end
    end
    -- Capitals without numbered city-map pins still locate the player while browsing.
    for _, name in ipairs({"Thunder Bluff", "Darnassus", "The Exodar"}) do
        registerName(zoneRoute, name, "Kalimdor")
    end
    for _, name in ipairs({"Undercity", "Ironforge"}) do
        registerName(zoneRoute, name, "Azeroth")
    end
    registerName(zoneRoute, "Plaguelands: The Scarlet Enclave", "Azeroth")
    registerName(zoneRoute, "The Scarlet Enclave", "Azeroth")
    registerName(zoneRoute, "Blackrock Mountain", "Azeroth")
    registerName(zoneRoute, "Deeprun Tram", "Azeroth")
    -- The gaps between Outland zones have an area name but no zone map of their own.
    registerName(zoneRoute, "Twisting Nether", "Expansion01")
    registerName(zoneRoute, "The Twisting Nether", "Expansion01")
end

local function detectPlayer(mayChangeMap)
    if IsInInstance() then return nil end
    local key = zoneRoute[canonicalName(GetRealZoneText())] or zoneRoute[canonicalName(GetZoneText())]
    if key then return key end
    if mayChangeMap then
        -- Only probe when the map is hidden or an explicit route command
        -- already intends to change it. Never treat an inspected map as GPS.
        SetMapToCurrentZone()
        local file = GetMapInfo()
        if file == "ScarletEnclave" then return "Azeroth" end
        if file and fileRoute[file] then return fileRoute[file] end
        local index = GetCurrentMapContinent()
        for routeKey, continentID in pairs(continents) do
            if index == continentID then return routeKey end
        end
    end
end

local function updateLocation(mayChangeMap)
    local old = lastKnownRoute
    playerRoute = detectPlayer(mayChangeMap)
    if playerRoute then lastKnownRoute = playerRoute end
    -- Follow a crossing on an open map of the continent the player left.
    -- Browsing a different map while staying in one place remains possible.
    if old and playerRoute and old ~= playerRoute and settings.enabled
       and WorldMapFrame:IsShown() and fileRoute[GetMapInfo()] == old then
        SetMapZoom(continents[playerRoute])
    end
end

local function clampIndex(key, value)
    return math.max(1, math.min(routes[key].numbered, math.floor(tonumber(value) or 1)))
end

local function mapped(key, point)
    local id = routes[key].zones[point[2]][2]
    SetMapByID(id)
    -- Some clients expose map-area IDs with a one-based index adjustment.
    if GetMapInfo() ~= point[2] then SetMapByID(id + 1) end
    if point.floor and SetDungeonMapLevel and GetMapInfo() == point[2] then SetDungeonMapLevel(point.floor) end
end

-- WorldMapArea.dbc uses different IDs from Map.dbc.
local nativeMaps = {
    ["The Nexus"] = {520, "TheNexus"},
    ["The Culling of Stratholme"] = {521, "CoTStratholme"},
    ["Ahn'kahet: The Old Kingdom"] = {522, "Ahnkahet"},
    ["Utgarde Keep"] = {523, "UtgardeKeep"},
    ["Utgarde Pinnacle"] = {524, "UtgardePinnacle"},
    ["Halls of Lightning"] = {525, "HallsofLightning"},
    ["Halls of Stone"] = {526, "Ulduar77"},
    ["The Eye of Eternity"] = {527, "TheEyeofEternity"},
    ["The Oculus"] = {528, "Nexus80"},
    ["Ulduar"] = {529, "Ulduar"},
    ["Gundrak"] = {530, "Gundrak"},
    ["The Obsidian Sanctum"] = {531, "TheObsidianSanctum"},
    ["Vault of Archavon"] = {532, "VaultofArchavon"},
    ["Azjol-Nerub"] = {533, "AzjolNerub"},
    ["Drak'Tharon Keep"] = {534, "DrakTharonKeep"},
    ["Naxxramas"] = {535, "Naxxramas"},
    ["The Violet Hold"] = {536, "VioletHold"},
    ["Trial of the Champion"] = {542, "TheArgentColiseum"},
    ["Trial of the Crusader"] = {543, "TheArgentColiseum"},
    ["The Forge of Souls"] = {601, "TheForgeofSouls"},
    ["Pit of Saron"] = {602, "PitofSaron"},
    ["Halls of Reflection"] = {603, "HallsofReflection"},
    ["Icecrown Citadel"] = {604, "IcecrownCitadel"},
    ["The Ruby Sanctum"] = {609, "TheRubySanctum"},
}

-- Keep the entrance or live instance name. The two Trials share map art,
-- and the area ID offset varies across clients.
local nativeName, nativeLoot
local function updateNativeLoot(file)
    local map = nativeMaps[nativeName]
    if not map or map[2] ~= file or not WorldMapFrame:IsShown()
       or instanceMap:Previewing() or instances:Active() then
        if nativeLoot then nativeLoot:Hide() end
        if map and map[2] ~= file and not WorldMapFrame.blockWorldMapUpdate then
            AzerothRouteLoot:ResetFilters(WorldMapButton)
            if not suspended then nativeName = nil end
        end
        return
    end
    if not nativeLoot then
        nativeLoot = CreateFrame("Button", nil, WorldMapButton, "UIPanelButtonTemplate")
        nativeLoot:SetPoint("BOTTOMLEFT", WorldMapButton, "BOTTOMLEFT", 18, 12)
        nativeLoot:SetWidth(94)
        nativeLoot:SetHeight(24)
        nativeLoot:SetText("Boss loot")
        nativeLoot:SetScript("OnClick", function()
            AzerothRouteLoot:Browse(WorldMapButton, nativeName)
        end)
    end
    nativeLoot:SetFrameLevel(WorldMapButton:GetFrameLevel() + 18)
    nativeLoot:Show()
end

-- The first atlas plan need not be the first dropdown entry. Naxxramas
-- opens at the Arachnid Quarter and Azjol-Nerub starts on level three.
local function previewLevel(map, fi)
    for level, plan in pairs(map.native) do
        if plan == fi then
            if DungeonUsesTerrainMap and DungeonUsesTerrainMap() then return level + 1 end
            return level
        end
    end
end

local function openNativeMap(pin, overlay)
    local key, point, target = pin.routeKey, pin.point, pin.nativeMap
    local id, fi = pin.previewID, pin.previewFloor
    local zone = routes[key].zones[GetMapInfo()]
    local level = GetCurrentMapDungeonLevel and GetCurrentMapDungeonLevel()
    -- The two Trials share a filename. Resolve the client's offset using
    -- the previous area before selecting either of those adjacent IDs.
    local previous = zone and zone[2] or (key == "Northrend" and 485 or 13)
    local current = GetCurrentMapAreaID and GetCurrentMapAreaID()
    local offset = current == previous + 1 and 1 or 0
    local function open(adjust)
        if not pcall(SetMapByID, target[1] + adjust) or GetMapInfo() ~= target[2] then return false end
        -- Trial of the Champion has no lower arena. Reject its adjacent
        -- raid ID (or vice versa) even though their file names match.
        if (id == 649 or id == 650) and GetNumDungeonMapLevels then
            local count = GetNumDungeonMapLevels()
            if count == 1 or count == 2 then return count == #AzerothRouteInteriors[id].floors end
        end
        return true
    end
    local function restore()
        nativeName = nil
        if zone then
            mapped(key, point)
            if level and level > 0 and SetDungeonMapLevel then SetDungeonMapLevel(level) end
        else SetMapZoom(continents[key]) end
    end
    if open(offset) or open(1 - offset) then
        local desired = overlay and previewLevel(AzerothRouteInteriors[id], fi) or 1
        if desired > 0 and SetDungeonMapLevel and GetNumDungeonMapLevels and (GetNumDungeonMapLevels() or 0) >= desired then
            pcall(SetDungeonMapLevel, desired)
        end
        if overlay then
            -- A client can accept the area ID but refuse the requested
            -- floor. Keep the requested entrance on the add-on plan.
            local map = AzerothRouteInteriors[id]
            if map.native[instances.NativeLevel()] ~= fi then
                restore()
                instanceMap:Preview(id, fi, render)
                return
            end
            nativeName = nil
            instanceMap:Preview(id, fi, render, restore)
            return
        end
        nativeName = point[3]
    else
        restore()
        if overlay then
            instanceMap:Preview(id, fi, render)
            return
        end
        DEFAULT_CHAT_FRAME:AddMessage("Azeroth Routes couldn't open the client map for " .. point[3] .. ".")
    end
    render()
end

local function selectStop(key, point, zoom)
    following[key] = false
    settings.indices[key] = point.parent or point[1]
    if zoom then mapped(key, point) end
    render()
end

local function matchesFilters(key, point)
    return pointer:Matches(key, point, settings.filter, settings.expansions, settings.continents)
end

local function tracked(key, point)
    return (key == currentKey and point[1] == currentNumber) or matchesFilters(key, point)
end

local function pendingStop(key, point)
    -- Optional doors share the numbered entrance's filters and progress.
    local number = point.parent or point[1]
    local objective = routes[key].stops[number]
    return objective and objective[4] ~= "start" and tracked(key, objective)
        and progress.Status(key, number) ~= "done"
end

local function adjacent(key, index, step)
    local route = routes[key]
    for n = index + step, step > 0 and route.numbered or 1, step do
        if pendingStop(key, route.stops[n]) then return n end
    end
end

-- Movement can change the target without changing any achievement.
local function updateTargets()
    pointer:SamplePosition(playerRoute, not WorldMapFrame:IsShown(), currentKey or not settings.enabled)
    local changed = false
    for key, route in pairs(routes) do
        local target = key == currentKey and currentNumber or pointer:Nearest(key, settings.filter, settings.expansions, settings.continents)
        if targets[key] ~= target then changed = true end
        targets[key] = target
        local index = settings.indices[key]
        local old = route.stops[index]
        local nextIndex
        if following[key] then nextIndex = target end
        if not nextIndex and not pendingStop(key, old) then nextIndex = target end
        if nextIndex and nextIndex ~= index then
            settings.indices[key] = nextIndex
            if following[key] and settings.enabled and key == playerRoute and WorldMapFrame:IsShown()
               and GetMapInfo() == old[2] and old[2] ~= route.stops[nextIndex][2] then
                mapped(key, route.stops[nextIndex])
            end
            changed = true
        end
    end
    updatePointer()
    return changed
end

local function clearCurrent(restoreFarm)
    if currentKey then
        following[currentKey] = true
        local previous = settings.currentObjective.beforeFarm
        if restoreFarm and previous and previous ~= (progress.Override(currentKey, currentNumber) or 'auto') then
            progress.SetOverride(currentKey, currentNumber, previous)
        end
    end
    settings.currentObjective = nil
    currentKey, currentNumber = nil, nil
end

local function isExplorationRepeat()
    return currentKey and routes[currentKey].stops[currentNumber][4] == 'explore'
        and progress.Override(currentKey, currentNumber) == 'redo'
end

local function reconcileCurrent()
    if not currentKey then return end
    if isExplorationRepeat() then
        local earned = progress.HasEarnedCredit(currentKey, currentNumber)
        if earned == false then
            settings.currentObjective.awaitingDiscovery = true
        elseif earned and settings.currentObjective.awaitingDiscovery then
            -- Fresh discovery credit satisfies a repeat of a previously unearned area.
            progress.SetOverride(currentKey, currentNumber, 'auto')
            progress.Refresh()
        end
    else
        settings.currentObjective.awaitingDiscovery = nil
    end
    if progress.Status(currentKey, currentNumber) == 'done' then
        clearCurrent(true)
        return true
    end
end

local function syncProgress(forceRender)
    if suspended then
        if currentKey and progress.Override(currentKey, currentNumber) == 'done' then clearCurrent(true) end
        if forceRender then updatePointer() end
        updateCombatListener()
        AzerothRouteOptions.Refresh()
        return
    end
    local changed = progress.Refresh()
    if reconcileCurrent() then changed = true end
    if changed or forceRender or not counts.Kalimdor then
        for key, route in pairs(routes) do
            local done, total = 0, 0
            for n = 1, route.numbered do
                local kind = route.stops[n][4]
                if kind ~= "start" and tracked(key, route.stops[n]) then
                    total = total + 1
                    if progress.Status(key, n) == "done" then done = done + 1 end
                end
            end
            local _, continentTotal = progress.Counts(key)
            counts[key] = {done, total, fullRoute = total > 0 and total == continentTotal}
        end
        AzerothRouteOptions.Refresh()
    end
    if updateTargets() or changed or forceRender then render() end
end

local function setCurrent(key, number)
    if not progress.CanMakeCurrent(key, number) then return false end
    if key == currentKey and number == currentNumber then return true end
    clearCurrent(true)
    local override = progress.Override(key, number)
    local beforeFarm
    if override == 'done' or (override ~= 'redo' and progress.Status(key, number) == 'done') then
        beforeFarm = override or 'auto'
        progress.SetOverride(key, number, 'redo')
    end
    currentKey, currentNumber = key, number
    settings.currentObjective = {key = key, id = progress.ObjectiveKey(key, number), beforeFarm = beforeFarm}
    settings.enabled, following[key] = true, true
    syncProgress(true)
    return true
end

local function filtersChanged()
    for key in pairs(routes) do following[key] = true end
    syncProgress(true)
end

local function resetAll()
    progress.ClearOverrides()
    AzerothRouteDungeonRuns.ZoneChanged()
    clearCurrent()
    -- Rebuild the open settings window once even when instance polling is asleep.
    if suspended then progress.Refresh() end
    filtersChanged()
end

local function setFilter(filter)
    settings.filter = pointer:NormalizeFilter(filter)
    filtersChanged()
end

local function setExpansions(value)
    settings.expansions = pointer:NormalizeExpansions(value)
    filtersChanged()
end

local function setContinents(value)
    settings.continents = pointer:NormalizeContinents(value)
    filtersChanged()
end

local overrideMessages = {
    redo = "Reopened",
    done = "Marked done",
    auto = "Following achievement credit",
}

local function setStopOverride(key, number, mode)
    if not progress.SetOverride(key, number, mode) then return false end
    if key == currentKey and number == currentNumber then settings.currentObjective.beforeFarm = nil end
    return true
end

local function changeOverride(key, number, mode)
    if not setStopOverride(key, number, mode) then
        DEFAULT_CHAT_FRAME:AddMessage("Choose a numbered exploration stop, dungeon or raid entrance on "..displayNames[key]..".")
        return
    end
    syncProgress(true)
    local stop = routes[key].stops[number]
    DEFAULT_CHAT_FRAME:AddMessage(("%s #%d %s — %s."):format(displayNames[key], number, stop[3], overrideMessages[mode]))
end

local function changeDungeon(matches, mode, name)
    for _, match in ipairs(matches) do
        setStopOverride(match[1], match[2], mode)
    end
    syncProgress(true)
    DEFAULT_CHAT_FRAME:AddMessage(("%s — %s (%d dungeon entrances)."):format(name, overrideMessages[mode], #matches))
end

local function changeZoneOverride(key, name, mode, includeUntracked)
    local route = routes[key]
    local query = canonicalName(name:gsub("%s+", " "))
    local count, zoneName = 0, nil
    for file, zone in pairs(route.zones) do
        if canonicalName(zone[1]) == query or canonicalName(file) == query then
            zoneName = zone[1]
            for n = 1, route.numbered do
                local point = route.stops[n]
                if point[2] == file and point[4] == 'explore' and (includeUntracked or matchesFilters(key, point))
                   and progress.SetOverride(key, n, mode) then
                    count = count + 1
                end
            end
        end
    end
    if not zoneName then
        DEFAULT_CHAT_FRAME:AddMessage(("No route zone named '%s' on %s. Use the zone name shown on a map pin."):format(name, displayNames[key]))
        return
    end
    if count == 0 then
        DEFAULT_CHAT_FRAME:AddMessage(zoneName.." has no exploration stops matching your filters.")
        return
    end
    syncProgress(true)
    DEFAULT_CHAT_FRAME:AddMessage(("%s — %s (%d exploration stops)."):format(zoneName, overrideMessages[mode], count))
end

local function followNext(key, zoom)
    syncProgress()
    -- A fresh scan can complete a destination just as the player clicks it.
    key = key or currentKey or playerRoute
    if not key then
        DEFAULT_CHAT_FRAME:AddMessage("Choose a continent after /aroute (ek, kalimdor, outland or northrend).")
        return
    end
    following[key] = true
    local target = targets[key]
    if target then settings.indices[key] = target end
    if not WorldMapFrame:IsShown() then ShowUIPanel(WorldMapFrame) end
    if target and zoom then mapped(key, routes[key].stops[target])
    else SetMapZoom(continents[key]) end
    render()
    updatePointer()
end

local function showTip(self)
    local p = self.point
    local tip = WorldMapTooltip or GameTooltip
    tip:SetOwner(self, "ANCHOR_CURSOR")
    if p[1] > 0 then tip:AddLine("#"..p[1].."  "..p[3], 1, 0.90, 0.60)
    else tip:AddLine(p[3], 0.93, 0.85, 1) end
    tip:AddLine(string.format("%s   %.1f, %.1f", routes[self.routeKey].zones[p[2]][1], p[5], p[6]), 1, 1, 1)
    tip:AddLine(captions[p[4]], 0.75, 0.88, 0.87)
    local number = p.parent or p[1]
    if p.parent then tip:AddLine("Entrance for #"..number, 0.75, 0.88, 0.87) end
    local state = progress.Status(self.routeKey, number)
    local override = progress.Override(self.routeKey, number)
    if override then
        tip:AddLine(overrideMessages[override], 1, 0.89, 0.53)
    elseif state == 'open' then
        tip:AddLine('Unfinished', 1, 0.89, 0.53)
    elseif state == 'unknown' then
        tip:AddLine('Achievement data unavailable. Completion unverified.', 1, 0.81, 0.49)
    end
    if self.routeKey == currentKey and number == currentNumber then
        tip:AddLine('Current destination', 1, 0.83, 0.35)
    elseif targets[self.routeKey] == number then
        tip:AddLine('Next objective', 1, 0.83, 0.35)
    end
    local rule = AzerothRouteCredit[self.routeKey][number]
    AzerothRouteOptions.AddInstanceTooltip(tip, self.routeKey, number)
    if rule and rule.note then tip:AddLine(rule.note, 0.85, 0.91, 0.86, true) end
    if p[13] ~= "" then tip:AddLine(p[13], 0.92, 0.89, 0.83, true) end
    if self.continent then
        tip:AddLine('Left- or right-click to open the zone map.', 0.81, 0.79, 0.74)
    else
        local objective = p.parent and 'the dungeon' or 'this stop'
        tip:AddLine('Left-click to make '..objective..' current.', 0.81, 0.79, 0.74)
        tip:AddLine('Right-click to mark '..objective..' done.', 0.81, 0.79, 0.74)
        if override then tip:AddLine('Shift-right-click to use achievement credit again.', 0.81, 0.79, 0.74) end
    end
    if self.previewID then tip:AddLine('Middle-click to preview the instance map.', .53, .9, 1) end
    if self.nativeMap then
        tip:AddLine((self.previewID and 'Shift-middle-click' or 'Middle-click') ..
            ' for the plain map and boss loot list.', .53, .9, 1)
    end
    tip:Show()
end

local function hideTip()
    (WorldMapTooltip or GameTooltip):Hide()
end

local function clickPin(self, mouseButton)
    local p = self.point
    if not p then return end
    if mouseButton == "MiddleButton" then
        if self.nativeMap then
            hideTip()
            openNativeMap(self, self.previewID and not (IsShiftKeyDown and IsShiftKeyDown()))
        elseif self.previewID then
            hideTip()
            instanceMap:Preview(self.previewID, self.previewFloor, render)
        end
        return
    end
    local number = p.parent or p[1]
    if self.continent then
        selectStop(self.routeKey, p, true)
    elseif mouseButton == "RightButton" then
        changeOverride(self.routeKey, number, IsShiftKeyDown() and 'auto' or 'done')
    elseif self.routeKey ~= currentKey or number ~= currentNumber then
        setCurrent(self.routeKey, number)
    end
    hideTip()
end

local function createPin()
    local b = CreateFrame("Button", nil, canvas)
    b:SetHeight(13)
    b.back = b:CreateTexture(nil, "BACKGROUND")
    b.back:SetTexture(0.08, 0.09, 0.09, 0.84)
    b.back:SetAllPoints(b)
    b.text = b:CreateFontString(nil, "OVERLAY")
    b.text:SetFont(STANDARD_TEXT_FONT, 11, "OUTLINE")
    b.text:SetPoint("CENTER", b)
    b:SetScript("OnEnter", showTip)
    b:SetScript("OnLeave", hideTip)
    b:SetScript("OnClick", clickPin)
    return b
end

-- The client retains created regions. Share dots and connector segments
-- across the whole map so a centered label needs only its button and text.
local function bar(pool, x, y, w, h, color, alpha)
    pool.used = pool.used + 1
    local object = pool[pool.used]
    if not object then
        object = canvas:CreateTexture(nil, pool.layer)
        object:SetTexture(1, 1, 1, 1)
        pool[pool.used] = object
    end
    object:ClearAllPoints()
    object:SetPoint("TOPLEFT", canvas, "TOPLEFT", x, -y)
    object:SetWidth(math.max(1, w))
    object:SetHeight(math.max(1, h))
    object:SetVertexColor(color[1],color[2],color[3],alpha)
    object:Show()
end

local function trim(pool)
    for i = pool.used + 1, pool.shown do pool[i]:Hide() end
    pool.shown, pool.used = pool.used, 0
end

local function finishPins()
    trim(drawn)
    trim(dots)
    trim(stems)
end

-- The toolbar covers the southern edge of some zones (e.g. AQ40 in
-- Silithus). Keep labels above it and separate crowded labels on small
-- canvases. The clickable label moves while the dot stays on the entrance.
local function zoneLabel(pin, x, y, width, height)
    local halfWidth, halfHeight = pin:GetWidth()/2, pin:GetHeight()/2
    local top, bottom = halfHeight + 2, height - toolbarBottom - toolbar:GetHeight() - 3 - halfHeight
    x = math.max(halfWidth, math.min(x, width - halfWidth))
    y = math.max(top, math.min(y, bottom))
    local above, below = y, y
    -- Each pass over the previously placed buttons skips at least one
    -- conflicting label or finishes. Use the nearer free vertical slot.
    for _ = 1, drawn.used do
        local a, b = above, below
        for i = 1, drawn.used - 1 do
            local prior = drawn[i]
            if math.abs(x - prior.labelX) < halfWidth + prior:GetWidth()/2 + 1 then
                local spacing = halfHeight + prior:GetHeight()/2 + 1
                if math.abs(above - prior.labelY) < spacing then above = prior.labelY - spacing end
                if math.abs(below - prior.labelY) < spacing then below = prior.labelY + spacing end
            end
        end
        if a == above and b == below then break end
    end
    if above >= top and (below > bottom or y - above <= below - y) then y = above
    elseif below <= bottom then y = below end
    pin.labelX, pin.labelY = x, y
    return x, y
end

local function showPin(p, key, continent, width, height)
    drawn.used = drawn.used + 1
    local pin = drawn[drawn.used]
    if not pin then pin = createPin(); drawn[drawn.used] = pin end
    if pin.point ~= p then
        pin.previewID, pin.previewFloor = instances:PreviewFor(p)
        pin.nativeMap = SetMapByID and (p[4] == "portal" or p[4] == "raid") and nativeMaps[p[3]] or nil
        if pin.previewID or pin.nativeMap then pin:RegisterForClicks("LeftButtonUp", "RightButtonUp", "MiddleButtonUp")
        else pin:RegisterForClicks("LeftButtonUp", "RightButtonUp") end
        local text = p[1] > 0 and tostring(p[1]) or "+"
        pin:SetWidth(5 + #text * 6.7)
        pin.text:SetText(text)
    end
    pin.point, pin.continent, pin.routeKey = p, continent, key
    local active = p[1] == settings.indices[key]
    local target = targets[key] == p[1]
    local color = target and selectedColor or shades[p[4]]
    local a, b = continent and 7 or 5, continent and 9 or 11
    local x, y = p[a] * width / 100, p[a+1] * height / 100
    local labelX, labelY = p[b] * width / 100, p[b+1] * height / 100
    if not continent then labelX, labelY = zoneLabel(pin, labelX, labelY, width, height) end
    pin:ClearAllPoints()
    pin:SetPoint("CENTER",canvas,"TOPLEFT",labelX,-labelY)
    pin:SetFrameLevel(layout.level + (active and 3 or 2))
    pin.text:SetTextColor(color[1],color[2],color[3])
    if active or target then pin.back:SetVertexColor(1,0.77,0.42,1)
    else pin.back:SetVertexColor(1,1,1,0.88) end
    pin:Show()
    -- Retain the exact map point anywhere it extends beyond the label,
    -- and always draw the selected or targeted point for emphasis.
    local dx, dy = math.abs(x-labelX), math.abs(y-labelY)
    local halfWidth, halfHeight = pin:GetWidth()/2, pin:GetHeight()/2
    if not active and not target and dx+2 <= halfWidth and dy+2 <= halfHeight then return end
    bar(dots, x-2,y-2,4,4,color,1)
    if dx+dy>4 then
        local alpha = active and 0.88 or 0.48
        -- Omit segments entirely covered by the 4x4 dot or the label.
        if dx>2 and (dx>halfWidth or dy+1>halfHeight) then
            bar(stems, math.min(x,labelX),y,dx,1,color,alpha)
        end
        if dy>halfHeight then
            bar(stems, labelX,math.min(y,labelY),1,dy,color,alpha)
        end
    end
end

render = function()
    local file = GetMapInfo()
    instanceMap:MapChanged(file)
    updateNativeLoot(file)
    if suspended or not canvas then return end
    if instanceMap:Previewing() then
        canvas:Hide()
        toolbar:Hide()
        return
    end
    local key = file and fileRoute[file]
    if not WorldMapFrame:IsShown() or not key then
        viewedRoute = nil
        canvas:Hide()
        toolbar:Hide()
        return
    end
    local route = routes[key]
    local continent = key == file
    viewedRoute = key
    toolbar:Show()
    visibility:SetText(settings.enabled and "Hide route" or "Show route")
    if not settings.enabled then
        canvas:Hide()
        for _, control in ipairs(controls) do control:Hide() end
        return
    end
    canvas:Show()
    -- The artwork traces every stop. Use pins alone once any objective is hidden.
    local count = counts[key] or {0, 0}
    local done, total = count[1], count[2]
    if continent and count.fullRoute and done == 0 then
        if key ~= textureKey then
            routeTexture:SetTexture("Interface\\AddOns\\AzerothRoutes\\Route"..key)
            textureKey = key
        end
        routeTexture:Show()
    else
        routeTexture:Hide()
    end
    for _, control in ipairs(controls) do control:Show() end
    local index = settings.indices[key]
    local current = route.stops[index]
    local target = targets[key]
    nextButton:SetText(currentKey and 'Current stop' or 'Next unfinished')
    if done == total then
        canvas:Hide()
        finishPins()
        layout.count = nil
        previous:Hide()
        upcoming:Hide()
        overview:Hide()
        if currentKey then nextButton:Enable() else nextButton:Hide() end
        if total > 0 then
            local heading = count.fullRoute and displayNames[key]..' complete' or 'Selected objectives complete'
            title:SetText(heading..'  ('..done..'/'..total..')')
        else
            title:SetText(trackingSelected() and "No matching objectives here" or "Choose tracking filters in /aroute options")
        end
        return
    end
    local prefix = 'Viewing'
    if key == currentKey and currentNumber == index then prefix = 'Current'
    elseif target == index then prefix = progress.Status(key, index)=='unknown' and 'Verify' or 'Next' end
    local heading = prefix..' #'..index..' '..current[3]
    title:SetText(heading..'  ('..done..'/'..total..')')
    if currentKey or target then nextButton:Enable() else nextButton:Disable() end
    if adjacent(key, index, -1) then previous:Enable() else previous:Disable() end
    if adjacent(key, index, 1) then upcoming:Enable() else upcoming:Disable() end
    overview:SetText(continent and "Zoom to stop" or "Continent")
    local width, height = canvas:GetWidth(), canvas:GetHeight()
    if width <= 0 or height <= 0 then return end
    local floor = GetCurrentMapDungeonLevel and GetCurrentMapDungeonLevel()
    local level = canvas:GetFrameLevel()
    -- WORLD_MAP_UPDATE can repeat with identical geometry. syncProgress
    -- replaces the count table whenever progress, filters or manual pins
    -- change, even if the numeric totals happen to stay the same.
    if layout.count == count and layout.file == file and layout.floor == floor
        and layout.width == width and layout.height == height and layout.level == level
        and layout.index == index and layout.target == target then return end
    layout.count, layout.file, layout.floor = count, file, floor
    layout.width, layout.height, layout.level = width, height, level
    layout.index, layout.target = index, target
    for _, point in ipairs(route.stops) do
        if (continent or (point[2] == file and (not point.floor or point.floor == floor))) and pendingStop(key, point) then
            showPin(point, key, continent, width, height)
        end
    end
    finishPins()
end

local function button(text, width, offset, callback)
    local b = CreateFrame("Button", nil, toolbar, "UIPanelButtonTemplate")
    b:SetPoint("BOTTOMLEFT", toolbar, "BOTTOMLEFT", offset, 0)
    b:SetWidth(width)
    b:SetHeight(21)
    b:SetText(text)
    b:SetScript("OnClick", callback)
    return b
end

local function move(delta)
    local key = viewedRoute
    local index = key and adjacent(key, settings.indices[key], delta)
    if index then selectStop(key, routes[key].stops[index], GetMapInfo() ~= key) end
end

local function initializeSettings()
    -- A copied v3.1 SavedVariables file contains the original global name.
    if type(AzerothRoutesSettings) ~= "table" then
        AzerothRoutesSettings = type(KalimdorRouteSettings) == "table" and KalimdorRouteSettings or {}
    end
    settings = AzerothRoutesSettings
    local angle = settings.minimapAngle
    if type(angle) ~= 'number' or angle ~= angle or math.abs(angle) == math.huge then
        settings.minimapAngle = nil
    end
    progress.BindOverrides(settings)
    local saved = settings.currentObjective
    currentKey, currentNumber = nil, nil
    if type(saved) == 'table' and routes[saved.key] and type(saved.id) == 'string' then
        -- Re-resolve the objective's identity if a later release changes its pin number.
        for n = 1, routes[saved.key].numbered do
            if progress.ObjectiveKey(saved.key, n) == saved.id then
                currentKey, currentNumber = saved.key, n
                break
            end
        end
    end
    if not currentKey then settings.currentObjective = nil end
    settings.enabled = settings.enabled ~= false
    settings.pointerLocked = settings.pointerLocked ~= false
    settings.filter = pointer:NormalizeFilter(settings.filter)
    if type(settings.indices) ~= "table" then settings.indices = {} end
    settings.expansions = pointer:NormalizeExpansions(settings.expansions)
    settings.continents = pointer:NormalizeContinents(settings.continents)
    settings.indices.Kalimdor = settings.indices.Kalimdor or settings.index
    for key in pairs(routes) do
        following[key] = true
        settings.indices[key] = clampIndex(key, settings.indices[key])
    end
    settings.index = nil
end

local function initializePointer()
    pointer:Initialize(settings, function() followNext(nil, true) end)
end

local function createNavigation()
    if canvas then return end
    indexLocations()
    canvas = CreateFrame("Frame", nil, WorldMapButton)
    canvas:SetAllPoints(WorldMapButton)
    canvas:SetFrameLevel(WorldMapButton:GetFrameLevel() + 10)
    canvas:EnableMouse(false)
    routeTexture = canvas:CreateTexture(nil, "BACKGROUND")
    routeTexture:SetAllPoints(canvas)
    toolbar = CreateFrame("Frame", nil, WorldMapButton)
    toolbar:SetFrameLevel(canvas:GetFrameLevel() + 8)
    toolbar:SetWidth(0.1)
    toolbar:SetHeight(22)
    toolbar:SetPoint("BOTTOMLEFT", WorldMapButton, "BOTTOMLEFT", 8, toolbarBottom)
    visibility = button("", 80, 0, function() settings.enabled = not settings.enabled; updatePointer(); render() end)
    previous = button("<", 25, 82, function() move(-1) end)
    upcoming = button(">", 25, 109, function() move(1) end)
    overview = button("", 102, 136, function()
        local key = viewedRoute
        if not key then return end
        if GetMapInfo() == key then mapped(key, routes[key].stops[settings.indices[key]])
        else SetMapZoom(continents[key]) end
        render()
    end)
    nextButton = button('Next unfinished', 108, 240, function()
        if currentKey then followNext(nil, true)
        elseif viewedRoute then followNext(viewedRoute, true) end
    end)
    title = toolbar:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    title:SetPoint("LEFT", nextButton, "RIGHT", 5, 0)
    title:SetFont(STANDARD_TEXT_FONT, 12, "OUTLINE")
    title:SetTextColor(1, 0.88, 0.61)
    controls = {previous, upcoming, overview, nextButton, title}
    initializePointer()
    WorldMapButton:HookScript("OnSizeChanged", render)
end

local function bindControls()
    local function getContinent() return playerRoute end
    local function setLocked(value)
        settings.pointerLocked = value
        pointer:SetLocked(value)
        AzerothRouteOptions.Refresh()
    end
    local function resetPosition()
        settings.pointerPosition = nil
        pointer:ResetPosition()
        settings.enabled = true
        syncProgress(true)
    end
    AzerothRouteOptions.Initialize({
        refreshBrowserCredit = function()
            -- A login inside an instance skips the outdoor achievement scan.
            if suspended then
                progress.Refresh()
                reconcileCurrent()
                updateCombatListener()
            end
        end,
        getMinimapAngle = function() return settings.minimapAngle end,
        setMinimapAngle = function(angle) settings.minimapAngle = angle end,
        getInternalMaps = function() return settings.internalMaps == true end,
        setInternalMaps = function(value)
            settings.internalMaps = value
            if suspended then updateInterior("unknown"); render() end
            AzerothRouteOptions.Refresh()
        end,
        getFilter = function() return settings.filter end,
        setFilter = setFilter,
        getExpansions = function() return settings.expansions end, setExpansions = setExpansions,
        getContinents = function() return settings.continents end, setContinents = setContinents,
        setStop = changeOverride,
        setZone = function(key, name, mode) changeZoneOverride(key, name, mode, true) end,
        getContinent = getContinent,
        getCurrent = function() return currentKey, currentNumber end,
        setCurrent = setCurrent,
        resetCurrent = function() clearCurrent(true); syncProgress(true) end,
        resetAll = resetAll,
        getLocked = function() return settings.pointerLocked end,
        setLocked = setLocked, resetPosition = resetPosition,
    })
    AzerothRouteCommands.Bind({
        getContinent = getContinent, setStop = changeOverride, setZone = changeZoneOverride, setDungeon = changeDungeon,
        setLocked = setLocked, resetPosition = resetPosition,
        setFilter = setFilter,
        getExpansions = function() return settings.expansions end, setExpansions = setExpansions,
        getContinents = function() return settings.continents end, setContinents = setContinents,
        visibility = function(mode)
            settings.enabled = mode == "show" or (mode == "toggle" and not settings.enabled)
            if settings.enabled then syncProgress(true) else updatePointer(); render() end
        end,
        browse = function(key, number, zoom)
            if suspended then
                if instances:Active() then instances:Open(); return end
                DEFAULT_CHAT_FRAME:AddMessage("Route navigation resumes when you leave the instance.")
                return
            end
            if number and not pendingStop(key, routes[key].stops[number]) then
                DEFAULT_CHAT_FRAME:AddMessage("Only unfinished tracked objectives appear on the map. Use /aroute options to change tracking or reopen a stop.")
                return
            end
            settings.enabled = true
            if number then
                if not WorldMapFrame:IsShown() then ShowUIPanel(WorldMapFrame) end
                selectStop(key, routes[key].stops[number], true)
                updatePointer()
            else
                followNext(key, zoom)
            end
        end,
    })
end

local navigationEvents = {"WORLD_MAP_UPDATE", "CRITERIA_UPDATE", "ACHIEVEMENT_EARNED", "MAP_EXPLORATION_UPDATED"}
local refreshIn, sinceRefresh, sincePosition = nil, 0, 0
local function queueRefresh()
    if not refreshIn then refreshIn = 0.25 end
end

local function onUpdate(_, elapsed)
    local newRoute = settings.enabled and not currentKey and pointer:AdvanceZoneRoute()
    sinceRefresh = sinceRefresh + elapsed
    sincePosition = sincePosition + elapsed
    if refreshIn then refreshIn = refreshIn - elapsed end
    if (refreshIn and refreshIn <= 0) or (settings.enabled and sinceRefresh >= 20) then
        refreshIn, sinceRefresh, sincePosition = nil, 0, 0
        syncProgress()
    elseif settings.enabled and trackingSelected() and (newRoute or sincePosition >= 1) then
        sincePosition = 0
        if updateTargets() then render() end
        if currentKey == playerRoute and isExplorationRepeat() and progress.HasEarnedCredit(currentKey, currentNumber)
           and pointer:AtExplorationWaypoint(currentKey, currentNumber) then
            -- Earned discoveries cannot fire a second achievement event on a revisit.
            changeOverride(currentKey, currentNumber, 'auto')
        end
    end
end

local function suspendNavigation()
    if instanceMap:Previewing() then instanceMap:Close() end
    events:SetScript("OnUpdate", nil)
    for _, event in ipairs(navigationEvents) do events:UnregisterEvent(event) end
    refreshIn, sinceRefresh, sincePosition = nil, 0, 0
    playerRoute, viewedRoute, textureKey = nil, nil, nil
    targets, counts = {}, {}
    pointer:SamplePosition(nil, false)
    updatePointer()
    if canvas then
        canvas:Hide()
        toolbar:Hide()
        routeTexture:SetTexture(nil)
        finishPins()
        layout.count = nil
        for _, pin in ipairs(drawn) do pin.point, pin.routeKey = nil, nil end
    end
end

updateInterior = function(reason)
    instances:Location(settings, suspended, entrance, reason)
    if instances:Active() then
        initializePointer()
        updatePointer()
    end
    updateCombatListener()
end

local function changeLocation(event)
    local inside, kind = IsInInstance()
    local motion = AzerothRouteIndoorMotion
    local summoned = event ~= "PLAYER_LOGIN" and motion and motion.ConsumeArrival()
    local previousMode = suspended
    suspended = inside and (kind == 'party' or kind == 'raid') and kind or nil
    AzerothRouteDungeonRuns.ZoneChanged()
    if suspended then
        -- An outside-to-inside transition is evidence for the entrance.
        -- A login, reload or a direct transfer between instances isn't.
        local reason = summoned and "summon" or outdoors and "entry" or "unknown"
        outdoors = false
        if suspended ~= previousMode then
            local key = currentKey or playerRoute
            local stop = key and routes[key].stops[currentNumber or targets[key]]
            entrance = stop and stop[4] == "portal" and stop[3] or nil
            suspendNavigation()
        end
        updateInterior(reason)
        events:RegisterEvent("PLAYER_DIFFICULTY_CHANGED")
        events:RegisterEvent("UPDATE_INSTANCE_INFO")
        -- Keep outdoor navigation asleep. Only native instances need to
        -- follow map changes, including logins before the outdoor UI exists.
        local name = GetInstanceInfo and GetInstanceInfo()
        if name == "Violet Hold" then name = "The Violet Hold" end -- Map.dbc 608
        if not nativeMaps[name] then name = GetRealZoneText() end
        nativeName = nativeMaps[name] and name or nil
        if nativeName then events:RegisterEvent("WORLD_MAP_UPDATE")
        else events:UnregisterEvent("WORLD_MAP_UPDATE") end
        render()
        return
    end
    if previousMode then
        events:UnregisterEvent("PLAYER_DIFFICULTY_CHANGED")
        events:UnregisterEvent("UPDATE_INSTANCE_INFO")
        AzerothRouteLoot:ResetFilters(WorldMapButton)
        nativeName = nil
    end
    entrance = nil
    local startNavigation = previousMode or not canvas
    if startNavigation then createNavigation() end
    -- PLAYER_LOGIN can precede usable zone information. Keep a saved visit
    -- until we see an outdoor zone, even on clients returning nil for kind.
    outdoors = event ~= "PLAYER_LOGIN" and not inside and (not kind or kind == "none")
        and zoneRoute[canonicalName(GetRealZoneText())] ~= nil
    if outdoors or previousMode then updateInterior() end

    if startNavigation then
        for _, event in ipairs(navigationEvents) do events:RegisterEvent(event) end
        updateLocation(not WorldMapFrame:IsShown())
        -- The server retains first-clear and exploration credit during standby.
        -- Reconcile it once, alongside repeats recorded by the combat listener.
        syncProgress(true)
        events:SetScript("OnUpdate", onUpdate)
    else
        updateLocation(not WorldMapFrame:IsShown())
        queueRefresh()
        updateTargets()
        render()
    end
end

events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:RegisterEvent("ZONE_CHANGED_NEW_AREA")
events:SetScript("OnEvent", function(_, event, ...)
    if event == 'PLAYER_LOGIN' then
        initializeSettings()
        bindControls()
        WorldMapFrame:HookScript("OnShow", render)
        changeLocation(event)
        local version = GetAddOnMetadata and GetAddOnMetadata('AzerothRoutes', 'Version')
        local title = version and ('Azeroth Routes v'..version) or 'Azeroth Routes'
        DEFAULT_CHAT_FRAME:AddMessage('|cffffd100'..title..'|r loaded. /aroute options for settings, /aroute help for commands.')
    elseif not settings then
        return
    elseif event == 'PLAYER_ENTERING_WORLD' or event == 'ZONE_CHANGED_NEW_AREA' then
        changeLocation(event)
    elseif event == 'COMBAT_LOG_EVENT_UNFILTERED' then
        if instances:Active() then instances:CombatLog(...) end
        if repeatListening and AzerothRouteDungeonRuns.CombatLog(...) then
            syncProgress()
        end
    elseif event == 'WORLD_MAP_UPDATE' then
        render()
    elseif event == 'PLAYER_DIFFICULTY_CHANGED' or event == 'UPDATE_INSTANCE_INFO' then
        instanceMap:RefreshDifficulty()
        AzerothRouteLoot:RefreshDifficulty()
    elseif not suspended then
        queueRefresh()
    end
end)
