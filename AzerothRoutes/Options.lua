-- Wrath's Interface Options hosts this panel under Interface > AddOns.
local options = {}
AzerothRouteOptions = options

local panel, bindings, search, detail, pageLabel, back, more, zoneButton, stopButton
local trackingButtons, actions, rows = {}, {}, {}
local catalog, matches = {}, {}
local page, selected, scope, listedFilter = 1, nil, 'stops', nil
local perPage = 6
local continents = {Kalimdor = 'Kalimdor', Azeroth = 'Eastern Kingdoms'}

local function normalized(text)
    return text:lower():gsub('’', "'")
end

local function buildCatalog()
    for key, route in pairs(AzerothRouteData) do
        local zones = {}
        for number = 1, route.numbered do
            local stop = route.stops[number]
            if stop[4] == 'explore' or stop[4] == 'portal' then
                local zone = route.zones[stop[2]][1]
                local dungeon = stop[4] == 'portal'
                local location = zone .. ' • ' .. continents[key]
                catalog[#catalog + 1] = {
                    name = stop[3], key = key, number = number, filter = dungeon and 'dungeons' or 'exploration',
                    info = (dungeon and 'Dungeon' or 'Exploration') .. ' #' .. number .. ' • ' .. location,
                    search = normalized(stop[3] .. ' ' .. location),
                }
                if not dungeon then
                    if not zones[zone] then
                        zones[zone] = {
                            name = zone, key = key, numbers = {}, filter = 'exploration',
                            info = 'Exploration zone • ' .. continents[key], search = normalized(location),
                        }
                        catalog[#catalog + 1] = zones[zone]
                    end
                    table.insert(zones[zone].numbers, number)
                end
            end
        end
    end
    table.sort(catalog, function(a, b)
        if a.name ~= b.name then return a.name < b.name end
        if a.key ~= b.key then return a.key < b.key end
        return (a.number or 0) < (b.number or 0)
    end)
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

local function highlight(button, value)
    if value then button:LockHighlight() else button:UnlockHighlight() end
end

local function draw()
    local pages = math.max(1, math.ceil(#matches / perPage))
    for i, row in ipairs(rows) do
        local item = matches[(page - 1) * perPage + i]
        row.item = item
        if item then
            row.title:SetText(item.name)
            row.state:SetText(status(item))
            highlight(row, item == selected)
            row:Show()
        else
            row:Hide()
        end
    end
    if #matches > 0 then
        pageLabel:SetText(('Page %d of %d'):format(page, pages))
    else
        pageLabel:SetText('No matches')
    end
    if page > 1 then back:Enable() else back:Disable() end
    if page < pages then more:Enable() else more:Disable() end
    detail:SetText(selected and selected.info or 'Select an item to change its progress.')
    for _, button in ipairs(actions) do
        if selected then button:Enable() else button:Disable() end
    end
end

local function rebuild()
    listedFilter = bindings.getFilter()
    if listedFilter == 'dungeons' then scope = 'stops'; zoneButton:Disable() else zoneButton:Enable() end
    highlight(zoneButton, scope == 'zones')
    highlight(stopButton, scope == 'stops')
    for mode, button in pairs(trackingButtons) do highlight(button, mode == listedFilter) end
    local query = normalized(search:GetText() or ''):match('^%s*(.-)%s*$')
    matches = {}
    for _, item in ipairs(catalog) do
        if ((scope == 'zones') == (item.numbers ~= nil)) and
           (listedFilter == 'all' or item.filter == listedFilter) and item.search:find(query, 1, true) then
            matches[#matches + 1] = item
        end
    end
    page, selected = 1, nil
    draw()
end

function options.Refresh()
    if not panel or not panel:IsVisible() then return end
    if listedFilter ~= bindings.getFilter() then rebuild() else draw() end
end

local function changePage(delta)
    local newPage = math.max(1, math.min(math.ceil(#matches / perPage), page + delta))
    if newPage ~= page then page, selected = newPage, nil; draw() end
end

local function wheel(_, direction)
    changePage(direction > 0 and -1 or 1)
end

local function label(text, font, x, y)
    local region = panel:CreateFontString(nil, 'ARTWORK', font)
    region:SetPoint('TOPLEFT', panel, 'TOPLEFT', x, -y)
    region:SetJustifyH('LEFT')
    region:SetText(text)
    return region
end

local function button(text, x, y, width, click)
    local b = CreateFrame('Button', nil, panel, 'UIPanelButtonTemplate')
    b:SetWidth(width)
    b:SetHeight(22)
    b:SetPoint('TOPLEFT', panel, 'TOPLEFT', x, -y)
    b:SetText(text)
    b:SetScript('OnClick', click)
    return b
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

local function buildRow(i)
    local row = CreateFrame('Button', nil, panel)
    local top = -141 - (i - 1) * 23
    row:SetPoint('TOPLEFT', panel, 'TOPLEFT', 16, top)
    row:SetPoint('TOPRIGHT', panel, 'TOPRIGHT', -16, top)
    row:SetHeight(22)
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
    row:SetScript('OnClick', function(self) selected = self.item; draw() end)
    row:SetScript('OnEnter', function(self) if self.item then tip(self, self.item.name, self.item.info) end end)
    row:SetScript('OnLeave', hideTip)
    row:EnableMouseWheel(true)
    row:SetScript('OnMouseWheel', wheel)
    return row
end

local function trackingButton(mode, title, x, width)
    trackingButtons[mode] = button(title, x, 42, width, function()
        bindings.setFilter(mode)
        rebuild()
    end)
end

local function actionButton(mode, title, x, width, explanation)
    local control = button(title, x, 346, width, function()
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

function options.Initialize(api)
    if panel or type(InterfaceOptions_AddCategory) ~= 'function' then return end
    bindings = api
    buildCatalog()
    panel = CreateFrame('Frame', 'AzerothRoutesOptionsPanel', UIParent)
    panel.name = 'Azeroth Routes'
    panel:Hide()
    label(panel.name, 'GameFontNormalLarge', 16, 14)
    label('Track', 'GameFontNormal', 16, 46)
    trackingButton('all', 'Both', 70, 60)
    trackingButton('dungeons', 'Dungeons', 134, 92)
    trackingButton('exploration', 'Exploration', 230, 100)
    label('Manage', 'GameFontNormal', 16, 77)
    stopButton = button('Individual stops', 70, 73, 117, function() scope = 'stops'; rebuild() end)
    zoneButton = button('Whole zones', 191, 73, 110, function() scope = 'zones'; rebuild() end)
    label('Search', 'GameFontNormal', 16, 112)
    search = CreateFrame('EditBox', nil, panel, 'InputBoxTemplate')
    search:SetPoint('TOPLEFT', panel, 'TOPLEFT', 77, -104)
    search:SetPoint('TOPRIGHT', panel, 'TOPRIGHT', -17, -104)
    search:SetHeight(24)
    search:SetAutoFocus(false)
    search:SetScript('OnEnterPressed', function(self) self:ClearFocus() end)
    search:SetScript('OnEscapePressed', function(self) self:ClearFocus() end)
    for i = 1, perPage do rows[i] = buildRow(i) end
    back = button('Previous', 16, 286, 77, function() changePage(-1) end)
    more = button('Next', 97, 286, 60, function() changePage(1) end)
    pageLabel = label('', 'GameFontHighlightSmall', 169, 292)
    detail = label('', 'GameFontHighlightSmall', 16, 323)
    detail:SetPoint('TOPRIGHT', panel, 'TOPRIGHT', -16, -323)
    actionButton('redo', 'Reset / redo', 16, 101, 'Queue the selection again, even if it already has achievement credit.')
    actionButton('done', 'Mark done', 121, 92, 'Count the selection as finished for this character.')
    actionButton('auto', 'Use achievement', 217, 125, 'Clear the override and use your character’s achievement credit.')
    label('Changes apply immediately to this character.', 'GameFontHighlightSmall', 16, 380)
    search:SetScript('OnTextChanged', rebuild)
    panel:SetScript('OnShow', rebuild)
    panel:SetScript('OnHide', function() search:ClearFocus() end)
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
