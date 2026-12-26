-- Build the standalone settings window the first time a player opens it.
local options = {}
AzerothRouteOptions = options

local panel, bindings, activeTab, search, detail, lockButton, internalMapsButton
local expansionRow, continentRow
local bodies, browsers = {}, {}
local currentLabel, makeCurrent, resetCurrent, bossLoot
local tabs, trackingButtons, expansionButtons, continentButtons = {}, {}, {}, {}
local actions, queries = {}, {}
local selected, lootSelection
local perPage = 14
local windowWidth, windowHeight = 780, 648
local listHeight = 24 + perPage * 20 + 24
local activityTitles = {exploration = 'Exploration', dungeons = 'Dungeons', raids = 'Raids'}

function options.AddInstanceTooltip(tooltip, key, number)
    local stop = AzerothRouteData[key].stops[number]
    if stop[4] ~= 'portal' and stop[4] ~= 'raid' then return end
    local rule = AzerothRouteCredit[key][number]
    if rule and rule.heroic then
        local partial = AzerothRouteProgress.Status(key, number) == 'partial'
        local message
        if stop[4] == 'portal' then
            if partial then
                local normal = AzerothRouteProgress.DungeonDifficulties(key, number)
                if normal == 'done' then
                    message = 'Partial — Normal complete. Clear this dungeon on Heroic to finish.'
                else
                    message = 'Partial — Heroic complete. Clear this dungeon on Normal to finish.'
                end
            else
                message = 'Both Normal and Heroic achievements are required for completion.'
            end
        elseif partial then
            message = 'Partial — Normal complete. Clear this instance on Heroic to finish.'
        else
            message = 'Heroic clear required for completion.'
        end
        tooltip:AddLine(message, 1, 0.84, 0.45, true)
    end
end

local function status(item)
    if item.numbers then
        local done = 0
        for _, n in ipairs(item.numbers) do
            if AzerothRouteProgress.Status(item.key, n) == 'done' then done = done + 1 end
        end
        return done .. '/' .. #item.numbers .. ' done'
    end
    local mode = AzerothRouteProgress.Override(item.key, item.number)
    if mode == 'redo' then return 'Redo' end
    if mode == 'done' then return 'Marked done' end
    local state = AzerothRouteProgress.Status(item.key, item.number)
    if state == 'done' then return 'Complete' end
    if state == 'partial' then return 'Partial' end
    if state == 'open' then return 'Unfinished' end
    return 'Unverified'
end

local function canBrowseLoot()
    return selected and activeTab ~= 'exploration' and AzerothRouteLoot:CanBrowse(selected.name)
end

local function leaveLootSelection()
    if not lootSelection then return end
    AzerothRouteLoot:ResetFilters(panel)
    lootSelection = nil
end

local function setSelection(item)
    if lootSelection ~= item then leaveLootSelection() end
    selected = item
    if item then
        detail:SetText(status(item) .. ' • ' .. item.info)
    elseif activeTab == 'exploration' then
        detail:SetText('Select a region or area to change its progress.')
    else
        detail:SetText('Select an instance to change its progress.')
    end
    for _, control in ipairs(actions) do
        if item then control:Enable() else control:Disable() end
    end
    local key, number = bindings.getCurrent()
    if key then
        local point = AzerothRouteData[key].stops[number]
        currentLabel:SetText('Current destination: '..point[3]..' • '..AzerothRoutePointer.ContinentNames[key])
        resetCurrent:Enable()
    else
        currentLabel:SetText('Current destination: Nearest unfinished stop')
        resetCurrent:Disable()
    end
    local canSelect = false
    if item and item.number and (key ~= item.key or number ~= item.number) then
        canSelect = AzerothRouteProgress.CanMakeCurrent(item.key, item.number)
    end
    if canSelect then makeCurrent:Enable() else makeCurrent:Disable() end
    if canBrowseLoot() then bossLoot:Enable() else bossLoot:Disable() end
end

local function show(frame, visible)
    if visible then frame:Show() else frame:Hide() end
end

function options.Refresh()
    if not search or not panel:IsVisible() then return end
    local filter, expansions, continents = bindings.getFilter(), bindings.getExpansions(), bindings.getContinents()
    for activity, check in pairs(trackingButtons) do
        check:SetChecked(filter[activity])
        show(check, activity == activeTab)
    end
    for key, check in pairs(expansionButtons) do check:SetChecked(expansions[key]) end
    for key, check in pairs(continentButtons) do check:SetChecked(continents[key]) end
    lockButton:SetChecked(bindings.getLocked())
    internalMapsButton:SetChecked(bindings.getInternalMaps())
    local explore = activeTab == 'exploration'
    show(continentRow, explore)
    show(expansionRow, not explore)
    show(bossLoot, not explore)
    for activity, frame in pairs(bodies) do show(frame, activity == activeTab) end
    browsers[activeTab]:Refresh(search:GetText(), explore and continents or expansions)
end

local function selectTab(activity)
    activeTab = activity
    for key, tab in pairs(tabs) do
        if key == activity then PanelTemplates_SelectTab(tab) else PanelTemplates_DeselectTab(tab) end
    end
    search:SetText(queries[activity] or '')
    options.Refresh()
end

local function label(parent, text, font, x, y)
    local region = parent:CreateFontString(nil, 'ARTWORK', font)
    region:SetPoint('TOPLEFT', parent, 'TOPLEFT', x, -y)
    region:SetJustifyH('LEFT')
    region:SetText(text)
    return region
end

local function button(parent, text, x, y, width, click)
    local control = CreateFrame('Button', nil, parent, 'UIPanelButtonTemplate')
    control:SetWidth(width)
    control:SetHeight(22)
    control:SetPoint('TOPLEFT', parent, 'TOPLEFT', x, -y)
    control:SetText(text)
    control:SetScript('OnClick', click)
    return control
end

local function tip(self, title, text)
    GameTooltip:SetOwner(self, 'ANCHOR_RIGHT')
    GameTooltip:SetText(title)
    GameTooltip:AddLine(text, 1, 1, 1, true)
    GameTooltip:Show()
end

local function hideTip()
    GameTooltip:Hide()
end

local function createCheckbox(parent, title, x, top, click)
    local name = 'AzerothRoutesTrack' .. title:gsub(' ', '')
    local check = CreateFrame('CheckButton', name, parent, 'UICheckButtonTemplate')
    check:SetPoint('TOPLEFT', parent, 'TOPLEFT', x, -top)
    check:SetWidth(26)
    check:SetHeight(26)
    local caption = _G[name .. 'Text']
    caption:SetText(title)
    check:SetHitRectInsets(0, -caption:GetStringWidth(), 0, 0)
    check:SetScript('OnClick', click)
    return check
end

local function checkbox(parent, mode, title, x, y, buttons, getSelection, setFilter)
    buttons[mode] = createCheckbox(parent, title, x, y, function(self)
        local updated = {}
        for key, value in pairs(getSelection()) do updated[key] = value end
        updated[mode] = not not self:GetChecked()
        setFilter(updated)
        options.Refresh()
    end)
    if parent.hint then
        buttons[mode]:SetScript('OnEnter', function(self) tip(self, title, parent.hint) end)
        buttons[mode]:SetScript('OnLeave', hideTip)
    end
end

local function body(x, top, height)
    local frame = CreateFrame('Frame', nil, panel)
    frame:SetPoint('TOPLEFT', panel, 'TOPLEFT', x, -top)
    frame:SetPoint('TOPRIGHT', panel, 'TOPRIGHT', -x, -top)
    frame:SetHeight(height)
    return frame
end

local function actionButton(mode, title, x, width, explanation)
    local control = button(panel, title, x, 554, width, function()
        if not selected then return end
        if selected.numbers then
            bindings.setZone(selected.key, selected.name, mode)
        else
            bindings.setStop(selected.key, selected.number, mode)
        end
        options.Refresh()
    end)
    control:SetScript('OnEnter', function(self) tip(self, title, explanation) end)
    control:SetScript('OnLeave', hideTip)
    actions[#actions + 1] = control
end

local function buildWidgets()
    label(panel, 'Azeroth Routes', 'GameFontNormalLarge', 22, 18)
    local close = CreateFrame('Button', 'AzerothRoutesOptionsClose', panel, 'UIPanelCloseButton')
    close:SetPoint('TOPRIGHT', panel, 'TOPRIGHT', -5, -5)
    close:SetScript('OnClick', function() panel:Hide() end)
    local tabWidth = 108
    local function sizeTab(tab) PanelTemplates_TabResize(tab, 0, tabWidth) end
    for i, key in ipairs({'exploration', 'dungeons', 'raids'}) do
        local title = activityTitles[key]
        local tab = CreateFrame('Button', 'AzerothRoutesTab'..title, panel, 'OptionsFrameTabButtonTemplate')
        tab:SetPoint('TOPLEFT', panel, 'TOPLEFT', 20 + (i - 1) * tabWidth, -45)
        tab:SetText(title)
        -- The Wrath tab template otherwise shrinks to its text when shown.
        tab:SetScript('OnShow', sizeTab)
        sizeTab(tab)
        tab:SetScript('OnClick', function() selectTab(key) end)
        tabs[key] = tab
        checkbox(panel, key, 'Track '..key, 20, 83, trackingButtons, bindings.getFilter, bindings.setFilter)
    end
    internalMapsButton = createCheckbox(panel, 'Internal maps', 628, 83, function(self)
        bindings.setInternalMaps(not not self:GetChecked())
    end)
    internalMapsButton:SetScript('OnEnter', function(self)
        tip(self, 'Internal maps', 'Press M in Classic and Burning Crusade instances to see the route to the next boss. Click any skull to change the target. Red skulls mark achievement bosses. Your position may be estimated.')
    end)
    internalMapsButton:SetScript('OnLeave', hideTip)

    continentRow = body(0, 111, 26)
    continentRow.hint = 'Show this continent in the browser and include its areas when tracking exploration.'
    label(continentRow, 'Continent', 'GameFontNormal', 22, 8)
    checkbox(continentRow, 'Azeroth', 'Eastern Kingdoms', 112, 0, continentButtons, bindings.getContinents, bindings.setContinents)
    checkbox(continentRow, 'Kalimdor', 'Kalimdor', 268, 0, continentButtons, bindings.getContinents, bindings.setContinents)
    checkbox(continentRow, 'Expansion01', 'Outland', 375, 0, continentButtons, bindings.getContinents, bindings.setContinents)
    checkbox(continentRow, 'Northrend', 'Northrend', 477, 0, continentButtons, bindings.getContinents, bindings.setContinents)
    expansionRow = body(0, 111, 26)
    expansionRow.hint = 'Show this expansion in both instance tabs and include its stops when tracking dungeons or raids.'
    label(expansionRow, 'Expansion', 'GameFontNormal', 22, 8)
    checkbox(expansionRow, 'classic', 'Classic', 112, 0, expansionButtons, bindings.getExpansions, bindings.setExpansions)
    checkbox(expansionRow, 'tbc', 'Burning Crusade', 219, 0, expansionButtons, bindings.getExpansions, bindings.setExpansions)
    checkbox(expansionRow, 'wrath', 'Wrath', 375, 0, expansionButtons, bindings.getExpansions, bindings.setExpansions)

    label(panel, 'Search', 'GameFontNormal', 22, 154)
    search = CreateFrame('EditBox', 'AzerothRoutesSearch', panel, 'InputBoxTemplate')
    search:SetPoint('TOPLEFT', panel, 'TOPLEFT', 88, -147)
    search:SetPoint('TOPRIGHT', panel, 'TOPRIGHT', -24, -147)
    search:SetHeight(24)
    search:SetAutoFocus(false)
    search:SetScript('OnEnterPressed', function(self) self:ClearFocus() end)
    search:SetScript('OnEscapePressed', function(self) self:ClearFocus() end)

    for activity in pairs(activityTitles) do
        bodies[activity] = body(22, 190, listHeight)
        browsers[activity] = AzerothRouteBrowser.Create(bodies[activity], activity, setSelection, perPage, status)
    end

    detail = label(panel, '', 'GameFontHighlight', 22, 530)
    detail:SetPoint('TOPRIGHT', panel, 'TOPRIGHT', -22, -530)
    detail:SetHeight(20)
    makeCurrent = button(panel, 'Make current', 22, 554, 116, function()
        if selected and selected.number then bindings.setCurrent(selected.key, selected.number) end
        options.Refresh()
    end)
    makeCurrent:SetScript('OnEnter', function(self)
        tip(self, 'Make current', 'Follow this stop until it is finished. Selecting a completed dungeon or raid queues a fresh run.')
    end)
    makeCurrent:SetScript('OnLeave', hideTip)
    actionButton('redo', 'Reset / redo', 151, 101, 'Queue the selection again, even if it already has achievement credit.')
    actionButton('done', 'Mark done', 258, 92, 'Count the selection as finished for this character.')
    actionButton('auto', 'Use achievement', 356, 125, 'Clear the override and use your character’s achievement credit.')
    bossLoot = button(panel, 'Boss loot', 496, 554, 106, function()
        if canBrowseLoot() and AzerothRouteLoot:Browse(panel, selected.name) then
            lootSelection = selected
        end
    end)
    bossLoot:SetScript('OnEnter', function(self)
        tip(self, 'Boss loot', 'Browse drops by boss for the selected dungeon or raid.')
    end)
    bossLoot:SetScript('OnLeave', hideTip)
    currentLabel = label(panel, '', 'GameFontNormal', 22, 590)
    currentLabel:SetPoint('TOPRIGHT', panel, 'TOPRIGHT', -162, -590)
    currentLabel:SetHeight(18)
    resetCurrent = button(panel, 'Reset Navigation', 628, 584, 130, function()
        bindings.resetCurrent()
        options.Refresh()
    end)
    resetCurrent:SetScript('OnEnter', function(self)
        tip(self, 'Reset Navigation', 'Resume following the nearest unfinished stop in your tracking filters.')
    end)
    resetCurrent:SetScript('OnLeave', hideTip)
    label(panel, 'Navigation window', 'GameFontNormal', 22, 620)
    lockButton = createCheckbox(panel, 'Lock position', 165, 612, function(self)
        bindings.setLocked(not not self:GetChecked())
    end)
    local reset = button(panel, 'Reset position', 301, 614, 125, bindings.resetPosition)
    reset:SetScript('OnEnter', function(self)
        tip(self, 'Reset position', 'Show navigation at the default position near the top of your screen.')
    end)
    reset:SetScript('OnLeave', hideTip)

    StaticPopupDialogs.AZEROTH_ROUTES_GLOBAL_RESET = {
        text = 'Clear all manual progress, queued repeats and the current destination for this character? All routes will use achievement credit.',
        button1 = 'Global Reset', button2 = CANCEL,
        OnAccept = function() bindings.resetAll(); options.Refresh() end,
        timeout = 0, whileDead = true, hideOnEscape = true,
    }
    local globalReset = button(panel, 'Global Reset', 628, 614, 130, function()
        StaticPopup_Show('AZEROTH_ROUTES_GLOBAL_RESET')
    end)
    globalReset:SetScript('OnEnter', function(self)
        tip(self, 'Global Reset', 'Restore achievement tracking for every dungeon, raid and exploration stop on this character.')
    end)
    globalReset:SetScript('OnLeave', hideTip)

    search:SetScript('OnTextChanged', function(self)
        local value = self:GetText() or ''
        if value ~= (queries[activeTab] or '') then
            queries[activeTab] = value
            options.Refresh()
        end
    end)
end

local function fitWindow()
    local width, height = UIParent:GetWidth(), UIParent:GetHeight()
    if width > 16 and height > 16 then
        panel:SetScale(math.min(1, (width - 16) / windowWidth, (height - 16) / windowHeight))
    end
end

local function createWindow()
    panel = CreateFrame('Frame', 'AzerothRoutesOptionsPanel', UIParent)
    panel:Hide()
    panel:SetWidth(windowWidth)
    panel:SetHeight(windowHeight)
    panel:SetPoint('CENTER', UIParent, 'CENTER', 0, 0)
    panel:SetFrameStrata('DIALOG')
    panel:SetClampedToScreen(true)
    panel:SetMovable(true)
    panel:EnableMouse(true)
    panel:RegisterForDrag('LeftButton')
    panel:SetScript('OnDragStart', function(self) self:StartMoving() end)
    panel:SetScript('OnDragStop', function(self) self:StopMovingOrSizing() end)
    panel:SetBackdrop({
        bgFile = 'Interface\\DialogFrame\\UI-DialogBox-Background',
        edgeFile = 'Interface\\DialogFrame\\UI-DialogBox-Border',
        tile = true, tileSize = 32, edgeSize = 32,
        insets = {left = 8, right = 8, top = 8, bottom = 8},
    })
    panel:SetBackdropColor(0.1, 0.1, 0.1, 1)
    table.insert(UISpecialFrames, 'AzerothRoutesOptionsPanel')
    UIParent:HookScript('OnSizeChanged', fitWindow)
    panel:SetScript('OnShow', function()
        fitWindow()
        if not search then buildWidgets() end
        bindings.refreshBrowserCredit()
        local track = bindings.getFilter()
        selectTab(activeTab or (track.exploration and 'exploration') or (track.dungeons and 'dungeons') or (track.raids and 'raids') or 'exploration')
    end)
    panel:SetScript('OnHide', function()
        search:ClearFocus()
        leaveLootSelection()
        for _, view in pairs(browsers) do view:Clear() end
        selected = nil
    end)
end

function options.Open()
    if not bindings then return end
    if not panel then createWindow() end
    panel:Show()
    panel:Raise()
end

function options.Initialize(api)
    if bindings then return end
    bindings = api
    if not Minimap then return end
    local launcher = CreateFrame('Button', 'AzerothRoutesMinimapButton', Minimap)
    launcher:SetWidth(32)
    launcher:SetHeight(32)
    launcher:SetFrameLevel(Minimap:GetFrameLevel() + 5)
    launcher:RegisterForClicks('LeftButtonUp')
    launcher:RegisterForDrag('LeftButton')
    local angle = bindings.getMinimapAngle() or -3 * math.pi / 4
    local dragged = false
    local function placeLauncher()
        launcher:ClearAllPoints()
        launcher:SetPoint('CENTER', Minimap, 'CENTER',
            math.cos(angle) * Minimap:GetWidth() / 2, math.sin(angle) * Minimap:GetHeight() / 2)
    end
    local function followCursor()
        local cx, cy = Minimap:GetCenter()
        local width, height = Minimap:GetWidth(), Minimap:GetHeight()
        if not cx or width <= 0 or height <= 0 then return end
        local x, y = GetCursorPosition()
        local scale = Minimap:GetEffectiveScale()
        local dx = (x / scale - cx) / width
        local dy = (y / scale - cy) / height
        if dx == 0 and dy == 0 then return end
        angle = math.atan2(dy, dx)
        placeLauncher()
    end
    local function finishDrag(self)
        if self:GetScript('OnUpdate') then
            followCursor()
            self:SetScript('OnUpdate', nil)
            bindings.setMinimapAngle(angle)
        end
    end
    placeLauncher()
    Minimap:HookScript('OnSizeChanged', placeLauncher)
    launcher:SetScript('OnMouseDown', function() dragged = false end)
    launcher:SetScript('OnDragStart', function(self)
        dragged = true
        self:SetScript('OnUpdate', followCursor)
        followCursor()
    end)
    launcher:SetScript('OnDragStop', finishDrag)
    launcher:SetScript('OnHide', finishDrag)
    local icon = launcher:CreateTexture(nil, 'ARTWORK')
    icon:SetAllPoints(launcher)
    icon:SetTexture('Interface\\AddOns\\AzerothRoutes\\MinimapIcon')
    launcher:SetHighlightTexture('Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight')
    launcher:SetScript('OnEnter', function(self)
        tip(self, 'Azeroth Routes', 'Click to open or close route settings. Drag to move the icon around the minimap.')
    end)
    launcher:SetScript('OnLeave', hideTip)
    launcher:SetScript('OnClick', function()
        if dragged then return end
        if panel and panel:IsShown() then panel:Hide() else options.Open() end
    end)
end
