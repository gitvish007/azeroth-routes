-- Wrath's Interface Options hosts all three activity tabs in this panel.
local options = {}
AzerothRouteOptions = options

local panel, bindings, activeTab, search, detail, lockButton
local expansionRow, continentRow, instanceBody, explorationBody, browser
local back, more, pageLabel
local tabs, trackingButtons, expansionButtons, continentButtons = {}, {}, {}, {}
local actions, rows, queries = {}, {}, {}
local catalog, matches, selected, page = nil, nil, nil, 1
local perPage = 5
local activityTitles = {exploration = 'Exploration', dungeons = 'Dungeons', raids = 'Raids'}
local instanceActivities = {portal = 'dungeons', raid = 'raids'}
local kindLabels = {portal = 'Dungeon', raid = 'Raid'}
local expansionLabels = {classic = 'Classic', tbc = 'Burning Crusade', wrath = 'Wrath'}

local function normalized(text)
    return text:lower():gsub('’', "'")
end

local function buildInstances()
    catalog = {dungeons = {}, raids = {}}
    for key, route in pairs(AzerothRouteData) do
        for number = 1, route.numbered do
            local stop = route.stops[number]
            local activity = instanceActivities[stop[4]]
            if activity then
                local expansion = AzerothRoutePointer:Expansion(key, stop)
                local location = route.zones[stop[2]][1] .. ' • ' .. AzerothRoutePointer.ContinentNames[key]
                local searchText = normalized(stop[3] .. ' ' .. location)
                local aliases = AzerothRouteCommands.NameAliases[normalized(stop[3])]
                if aliases then searchText = searchText .. ' ' .. table.concat(aliases, ' ') end
                local list = catalog[activity]
                list[#list + 1] = {
                    name = stop[3], key = key, number = number, expansion = expansion, search = searchText,
                    info = kindLabels[stop[4]] .. ' #' .. number .. ' • ' .. location .. ' • ' .. expansionLabels[expansion],
                }
            end
        end
    end
    for _, list in pairs(catalog) do
        table.sort(list, function(a, b)
            if a.name ~= b.name then return a.name < b.name end
            if a.key ~= b.key then return a.key < b.key end
            return a.number < b.number
        end)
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
    if state == 'open' then return 'Unfinished' end
    return 'Unverified'
end

local function setSelection(item)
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
end

local function drawInstances()
    local pages = math.max(1, math.ceil(#matches / perPage))
    page = math.min(page, pages)
    for i, row in ipairs(rows) do
        local item = matches[(page - 1) * perPage + i]
        row.item = item
        if item then
            row.title:SetText(item.name)
            row.state:SetText(status(item))
            if item == selected then row:LockHighlight() else row:UnlockHighlight() end
            row:Show()
        else
            row:Hide()
        end
    end
    if #matches == 0 then
        local expansions = bindings.getExpansions()
        if expansions.classic or expansions.tbc or expansions.wrath then
            pageLabel:SetText('No matches')
        else
            pageLabel:SetText('Choose an expansion')
        end
    else
        pageLabel:SetText(('Page %d of %d'):format(page, pages))
    end
    if page > 1 then back:Enable() else back:Disable() end
    if page < pages then more:Enable() else more:Disable() end
    setSelection(selected)
end

local function refreshInstances(query, expansions)
    if not catalog then buildInstances() end
    matches = {}
    local selectionVisible = false
    for _, item in ipairs(catalog[activeTab]) do
        if expansions[item.expansion] and item.search:find(query, 1, true) then
            matches[#matches + 1] = item
            if selected == item then selectionVisible = true end
        end
    end
    if not selectionVisible then selected = nil end
    drawInstances()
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
    local explore = activeTab == 'exploration'
    show(continentRow, explore)
    show(expansionRow, not explore)
    show(explorationBody, explore)
    show(instanceBody, not explore)
    local query = normalized(search:GetText() or ''):match('^%s*(.-)%s*$')
    if explore then browser:Refresh(query) else refreshInstances(query, expansions) end
end

local function selectTab(activity)
    activeTab, page, selected = activity, 1, nil
    for key, tab in pairs(tabs) do
        if key == activity then PanelTemplates_SelectTab(tab) else PanelTemplates_DeselectTab(tab) end
    end
    search:SetText(queries[activity] or '')
    options.Refresh()
end

local function changePage(delta)
    local newPage = math.max(1, math.min(math.ceil(#matches / perPage), page + delta))
    if newPage ~= page then
        page, selected = newPage, nil
        drawInstances()
    end
end

local function wheel(_, direction)
    changePage(direction > 0 and -1 or 1)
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

local function buildInstanceRow(i)
    local row = CreateFrame('Button', 'AzerothRoutesInstanceRow'..i, instanceBody)
    local top = -(i - 1) * 20
    row:SetPoint('TOPLEFT', instanceBody, 'TOPLEFT', 0, top)
    row:SetPoint('TOPRIGHT', instanceBody, 'TOPRIGHT', 0, top)
    row:SetHeight(20)
    row:SetHighlightTexture('Interface\\QuestFrame\\UI-QuestTitleHighlight')
    row.state = row:CreateFontString(nil, 'ARTWORK', 'GameFontNormalSmall')
    row.state:SetPoint('RIGHT', row, 'RIGHT', -3, 0)
    row.state:SetWidth(75)
    row.state:SetJustifyH('RIGHT')
    row.title = row:CreateFontString(nil, 'ARTWORK', 'GameFontHighlight')
    row.title:SetPoint('LEFT', row, 'LEFT', 3, 0)
    row.title:SetPoint('RIGHT', row.state, 'LEFT', -4, 0)
    row.title:SetHeight(18)
    row.title:SetJustifyH('LEFT')
    row:SetScript('OnClick', function(self) selected = self.item; drawInstances() end)
    row:SetScript('OnEnter', function(self)
        if self.item then tip(self, self.item.name, self.item.info) end
    end)
    row:SetScript('OnLeave', hideTip)
    row:EnableMouseWheel(true)
    row:SetScript('OnMouseWheel', wheel)
    return row
end

local function actionButton(mode, title, x, width, explanation)
    local control = button(panel, title, x, 346, width, function()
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
    label(panel, panel.name, 'GameFontNormalLarge', 16, 12)
    local tabWidth = 108
    local function sizeTab(tab) PanelTemplates_TabResize(tab, 0, tabWidth) end
    for i, key in ipairs({'exploration', 'dungeons', 'raids'}) do
        local title = activityTitles[key]
        local tab = CreateFrame('Button', 'AzerothRoutesTab'..title, panel, 'OptionsFrameTabButtonTemplate')
        tab:SetPoint('TOPLEFT', panel, 'TOPLEFT', 16 + (i - 1) * tabWidth, -38)
        tab:SetText(title)
        -- The template sizes itself to its text each time Interface Options opens.
        tab:SetScript('OnShow', sizeTab)
        sizeTab(tab)
        tab:SetScript('OnClick', function() selectTab(key) end)
        tabs[key] = tab
        checkbox(panel, key, 'Track '..key, 16, 70, trackingButtons, bindings.getFilter, bindings.setFilter)
    end

    continentRow = body(0, 99, 52)
    continentRow.hint = 'Include this continent in exploration navigation.'
    label(continentRow, 'Continent', 'GameFontNormal', 16, 8)
    checkbox(continentRow, 'Azeroth', 'Eastern Kingdoms', 95, 0, continentButtons, bindings.getContinents, bindings.setContinents)
    checkbox(continentRow, 'Kalimdor', 'Kalimdor', 230, 0, continentButtons, bindings.getContinents, bindings.setContinents)
    checkbox(continentRow, 'Expansion01', 'Outland', 95, 26, continentButtons, bindings.getContinents, bindings.setContinents)
    checkbox(continentRow, 'Northrend', 'Northrend', 230, 26, continentButtons, bindings.getContinents, bindings.setContinents)
    expansionRow = body(0, 99, 26)
    expansionRow.hint = 'Shared expansion selection for dungeon and raid tracking and lists.'
    label(expansionRow, 'Expansion', 'GameFontNormal', 16, 8)
    checkbox(expansionRow, 'classic', 'Classic', 83, 0, expansionButtons, bindings.getExpansions, bindings.setExpansions)
    checkbox(expansionRow, 'tbc', 'Burning Crusade', 155, 0, expansionButtons, bindings.getExpansions, bindings.setExpansions)
    checkbox(expansionRow, 'wrath', 'Wrath', 287, 0, expansionButtons, bindings.getExpansions, bindings.setExpansions)

    label(panel, 'Search', 'GameFontNormal', 16, 168)
    search = CreateFrame('EditBox', 'AzerothRoutesSearch', panel, 'InputBoxTemplate')
    search:SetPoint('TOPLEFT', panel, 'TOPLEFT', 90, -160)
    search:SetPoint('TOPRIGHT', panel, 'TOPRIGHT', -17, -160)
    search:SetHeight(24)
    search:SetAutoFocus(false)
    search:SetScript('OnEnterPressed', function(self) self:ClearFocus() end)
    search:SetScript('OnEscapePressed', function(self) self:ClearFocus() end)

    explorationBody = body(16, 194, 123)
    browser = AzerothRouteExplorationBrowser.Create(explorationBody, setSelection)
    instanceBody = body(16, 194, 123)
    for i = 1, perPage do rows[i] = buildInstanceRow(i) end
    back = button(instanceBody, 'Previous', 0, 101, 77, function() changePage(-1) end)
    more = button(instanceBody, 'Next', 81, 101, 60, function() changePage(1) end)
    pageLabel = label(instanceBody, '', 'GameFontHighlightSmall', 153, 107)

    detail = label(panel, '', 'GameFontHighlightSmall', 16, 323)
    detail:SetPoint('TOPRIGHT', panel, 'TOPRIGHT', -16, -323)
    detail:SetHeight(18)
    actionButton('redo', 'Reset / redo', 16, 101, 'Queue the selection again, even if it already has achievement credit.')
    actionButton('done', 'Mark done', 121, 92, 'Count the selection as finished for this character.')
    actionButton('auto', 'Use achievement', 217, 125, 'Clear the override and use your character’s achievement credit.')
    label(panel, 'Navigation', 'GameFontNormal', 16, 380)
    lockButton = createCheckbox(panel, 'Lock position', 83, 372, function(self)
        bindings.setLocked(not not self:GetChecked())
    end)
    local reset = button(panel, 'Reset position', 217, 374, 125, bindings.resetPosition)
    reset:SetScript('OnEnter', function(self)
        tip(self, 'Reset position', 'Show navigation at the default position near the top of your screen.')
    end)
    reset:SetScript('OnLeave', hideTip)

    search:SetScript('OnTextChanged', function(self)
        local value = self:GetText() or ''
        if value ~= (queries[activeTab] or '') then
            queries[activeTab] = value
            page, selected = 1, nil
            options.Refresh()
        end
    end)
end

function options.Initialize(api)
    if panel or type(InterfaceOptions_AddCategory) ~= 'function' then return end
    bindings = api
    panel = CreateFrame('Frame', 'AzerothRoutesOptionsPanel', UIParent)
    panel.name = 'Azeroth Routes'
    panel:Hide()
    panel:SetScript('OnShow', function()
        if not search then buildWidgets() end
        local track = bindings.getFilter()
        selectTab(activeTab or (track.exploration and 'exploration') or (track.dungeons and 'dungeons') or (track.raids and 'raids') or 'exploration')
    end)
    panel:SetScript('OnHide', function()
        search:ClearFocus()
        browser:Clear()
        catalog, matches, selected = nil, nil, nil
        for _, row in ipairs(rows) do row.item = nil end
    end)
    panel.refresh = options.Refresh
    InterfaceOptions_AddCategory(panel)
end

function options.Open()
    if panel then
        if InterfaceOptionsFrame and not InterfaceOptionsFrame:IsShown() then InterfaceOptionsFrame_Show() end
        InterfaceOptionsFrame_OpenToCategory(panel)
        -- Wrath's category helper only clicks sidebar buttons that are on screen.
        if not panel:IsVisible() then InterfaceOptionsList_DisplayPanel(panel) end
    end
end
