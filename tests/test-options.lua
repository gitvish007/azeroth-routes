-- Exercise the Wrath Interface Options entry point, its widgets and real route catalog.
local widgets, category = {}, nil
local methods = {}
local function widget(kind)
    local w = setmetatable({kind = kind, scripts = {}, anchors = {}, enabled = true}, {__index = methods})
    widgets[#widgets + 1] = w
    return w
end
function CreateFrame(kind, name, parent, template)
    local w = widget(kind)
    w.parent = parent
    if name then _G[name] = w end
    if kind == 'CheckButton' then
        assert(template == 'UICheckButtonTemplate')
        w.caption = widget('FontString')
        _G[name .. 'Text'] = w.caption
    end
    return w
end
function methods:SetScript(event, callback) self.scripts[event] = callback end
function methods:SetText(text) self.text = text; if self.scripts.OnTextChanged then self.scripts.OnTextChanged(self) end end
function methods:GetText() return self.text end
function methods:SetPoint(anchor, relative, relativeAnchor, x, y) self.anchors[anchor] = {relativeAnchor, x, y} end
function methods:SetHeight(value) self.height = value end
function methods:SetWidth(value) self.width = value end
function methods:SetChecked(value) self.checked = not not value end
function methods:GetChecked() return self.checked and 1 or nil end
function methods:GetWidth()
    if self.width then return self.width end
    local left, right = self.anchors.TOPLEFT, self.anchors.TOPRIGHT
    if left and right then return self.parent:GetWidth() - left[2] + right[2] end
    return self.parent and self.parent:GetWidth() or 405
end
function methods:GetStringWidth() return #self.text * 6 end
function methods:SetHitRectInsets(_, right) self.hitRight = right end
function methods:CreateFontString() return CreateFrame('FontString', nil, self) end
function methods:CreateTexture() return CreateFrame('Texture', nil, self) end
function methods:SetTexture() end
function PanelTemplates_TabResize(tab, _, width) tab:SetWidth(width) end
function PanelTemplates_SelectTab(tab) tab.selected = true; tab:Disable() end
function PanelTemplates_DeselectTab(tab) tab.selected = false; tab:Enable() end
function methods:SetJustifyH() end
function methods:SetAutoFocus() end
function methods:ClearFocus() end
function methods:SetHighlightTexture() end
function methods:EnableMouseWheel() end
function methods:LockHighlight() self.highlighted = true end
function methods:UnlockHighlight() self.highlighted = false end
function methods:Disable() self.enabled = false end
function methods:Enable() self.enabled = true end
function methods:Show() self.hidden = false; if self.scripts.OnShow then self.scripts.OnShow(self) end end
function methods:Hide() self.hidden = true; if self.scripts.OnHide then self.scripts.OnHide(self) end end
function methods:IsVisible() return not self.hidden and (not self.parent or self.parent:IsVisible()) end
function methods:IsShown() return not self.hidden end
function methods:click()
    assert(self.enabled and self:IsVisible(), self.text)
    if self.kind == 'CheckButton' then self.checked = not self.checked end
    self.scripts.OnClick(self)
end
UIParent = widget('Frame')
InterfaceOptionsFrame = widget('Frame')
InterfaceOptionsFrame:Hide()
function InterfaceOptionsFrame_Show() InterfaceOptionsFrame:Show() end
local offscreen = false
function InterfaceOptionsFrame_OpenToCategory(p)
    assert(p == category and InterfaceOptionsFrame:IsShown())
    if not offscreen then p:Show() end
end
function InterfaceOptionsList_DisplayPanel(p) assert(offscreen and p == category); p:Show() end
function InterfaceOptions_AddCategory(p) category = p end

local addon = 'AzerothRoutes/'
dofile(addon .. 'Data.lua')
dofile(addon .. 'CreditData.lua')
dofile(addon .. 'Progress.lua')
dofile(addon .. 'Pointer.lua')
SlashCmdList = {}
dofile(addon .. 'Commands.lua')
dofile(addon .. 'ExplorationBrowser.lua')
dofile(addon .. 'Options.lua')
local p = AzerothRouteProgress
local filter = {dungeons = true, raids = true, exploration = true}
local expansions = {classic = true, tbc = true, wrath = true}
local continents = {Azeroth = true, Kalimdor = true, Expansion01 = true, Northrend = true}
local locked, resets = true, 0
local changes = {}
function GetAchievementInfo(id) return id, 'Achievement', 10, id == 629 end -- Ragefire Chasm earned
p.BindOverrides({})
p.Refresh()
local widgetCount = #widgets
AzerothRouteOptions.Initialize({
    getLocked = function() return locked end,
    setLocked = function(value) locked = value end,
    resetPosition = function() resets = resets + 1 end,
    getFilter = function() return filter end,
    setFilter = function(value)
        assert(value ~= filter, 'send a new selection table')
        filter = value
        AzerothRouteOptions.Refresh()
    end,
    getExpansions = function() return expansions end,
    setExpansions = function(value)
        assert(value ~= expansions, 'send a fresh expansion selection table')
        expansions = value
        AzerothRouteOptions.Refresh()
    end,
    getContinents = function() return continents end,
    setContinents = function(value)
        assert(value ~= continents, 'send a fresh continent selection table')
        continents = value
        AzerothRouteOptions.Refresh()
    end,
    setStop = function(key, n, mode)
        assert(p.SetOverride(key, n, mode))
        p.Refresh()
        table.insert(changes, {key, n, mode})
    end,
    setZone = function(key, name, mode) table.insert(changes, {key, name, mode}) end,
})
assert(#widgets == widgetCount + 1, 'registration creates only the category frame')
assert(category.name == 'Azeroth Routes' and not category:IsVisible())
AzerothRouteOptions.Open()
category:Hide()
offscreen = true
AzerothRouteOptions.Open()
assert(category:IsVisible())

local tabs = {exploration = AzerothRoutesTabExploration, dungeons = AzerothRoutesTabDungeons, raids = AzerothRoutesTabRaids}
local search = AzerothRoutesSearch
local continentsColumn = AzerothRoutesExploreContinentColumn
local regionsColumn = AzerothRoutesExploreRegionColumn
local areasColumn = AzerothRoutesExploreAreaColumn
local instances = AzerothRoutesInstanceRow1.parent

local function button(text, parent)
    for _, w in ipairs(widgets) do
        local label = w.caption and w.caption.text or w.text
        if (w.kind == 'CheckButton' or w.kind == 'Button') and label == text
           and (not parent or w.parent == parent) then return w end
    end
    error('Missing button '..text)
end

local function row(parent, name)
    for _, w in ipairs(widgets) do
        if w.parent == parent and w.item and w:IsVisible() and w.item.name == name then return w end
    end
end

local function findPaged(parent, name)
    while not row(parent, name) do
        local advance = button('>', parent)
        assert(advance:IsVisible() and advance.enabled, 'Missing entry '..name)
        advance:click()
    end
    return row(parent, name)
end

local function expectChange(key, objective, mode)
    local change = assert(changes[#changes])
    assert(change[1] == key and change[2] == objective and change[3] == mode, 'unexpected progress change')
end

local done, redo, auto = button('Mark done'), button('Reset / redo'), button('Use achievement')
local classic, tbc, wrath = button('Classic'), button('Burning Crusade'), button('Wrath')
local outland = button('Outland')
local trackDungeons, trackExplore, trackRaids = button('Track dungeons'), button('Track exploration'), button('Track raids')
local startingFilters, startingExpansions, startingContinents = filter, expansions, continents
local builtCount = #widgets
assert(tabs.exploration.selected and not instances:IsVisible() and not done.enabled)
assert(continentsColumn:IsVisible() and outland:IsVisible() and not classic:IsVisible())

-- Visiting each tab must not silently change the character's tracking mix.
tabs.dungeons:click()
assert(trackDungeons:IsVisible() and not trackExplore:IsVisible() and not trackRaids:IsVisible())
assert(tabs.dungeons.selected and classic:IsVisible() and not continentsColumn:IsVisible())
tabs.raids:click()
assert(trackRaids:IsVisible() and not trackDungeons:IsVisible() and not outland:IsVisible())
tabs.exploration:click()
assert(filter == startingFilters and expansions == startingExpansions and continents == startingContinents)
for _, w in ipairs(widgets) do
    if w.kind == 'CheckButton' then assert(w.hitRight == -w.caption:GetStringWidth(), 'checkbox label is clickable') end
end

button('Lock position'):click()
assert(not locked)
locked = true
AzerothRouteOptions.Refresh()
assert(button('Lock position').checked)
button('Reset position'):click()
assert(resets == 1 and locked)

-- Traverse every page through its actual buttons. Each discovery must appear once,
-- under the zone and continent of its original exploration achievement waypoint.
local function visitPages(column, visit)
    while true do
        for _, w in ipairs(widgets) do
            if w.parent == column and w.item and w:IsVisible() then visit(w) end
        end
        local advance = button('>', column)
        if not advance:IsVisible() or not advance.enabled then return end
        advance:click()
    end
end
local seen = {}
visitPages(continentsColumn, function(continent)
    local key = continent.item.key
    local route = AzerothRouteData[key]
    seen[key] = {}
    continent:click()
    visitPages(regionsColumn, function(region)
        local zone = region.item.name
        region:click()
        visitPages(areasColumn, function(area)
            local item = area.item
            local stop = route.stops[item.number]
            assert(item.key == key and stop[4] == 'explore' and stop[3] == item.name)
            assert(route.zones[stop[2]][1] == zone and not seen[key][item.number])
            seen[key][item.number] = true
        end)
    end)
end)
for key, route in pairs(AzerothRouteData) do
    for n, stop in ipairs(route.stops) do
        if stop[4] == 'explore' then assert(seen[key][n], 'inaccessible discovery '..stop[3]) end
    end
end

-- Navigation filters can be off while editing an entire region or one of its areas.
trackExplore:click()
outland:click()
assert(startingFilters.exploration and startingContinents.Expansion01)
assert(not filter.exploration and filter.raids and filter.dungeons and not continents.Expansion01)
row(continentsColumn, 'Outland'):click()
assert(not done.enabled)
local hellfire = findPaged(regionsColumn, 'Hellfire Peninsula')
hellfire:click()
local areas = hellfire.item.numbers
local expectedAreas = {}
for n, stop in ipairs(AzerothRouteData.Expansion01.stops) do
    if stop[4] == 'explore' and AzerothRouteData.Expansion01.zones[stop[2]][1] == 'Hellfire Peninsula' then
        expectedAreas[n] = true
    end
end
for _, n in ipairs(areas) do assert(expectedAreas[n]); expectedAreas[n] = nil end
assert(#areas > 1 and not next(expectedAreas), 'all exploration areas belong to the region action')
redo:click()
expectChange('Expansion01', 'Hellfire Peninsula', 'redo')
local thrallmar = findPaged(areasColumn, 'Thrallmar')
assert(thrallmar.item.key == 'Expansion01')
thrallmar:click()
local thrallmarNumber = thrallmar.item.number
done:click()
expectChange('Expansion01', thrallmarNumber, 'done')
assert(thrallmar.state.text == 'Done')
redo:click()
assert(thrallmar.state.text == 'Redo')
row(continentsColumn, 'Northrend'):click()
assert(not done.enabled and not row(areasColumn, 'Thrallmar'), 'changing continent clears the old selection')
findPaged(regionsColumn, 'Dragonblight'):click()
done:click()
expectChange('Northrend', 'Dragonblight', 'done')
search:SetText('wyrmrest temple')
assert(row(continentsColumn, 'Northrend') and row(regionsColumn, 'Dragonblight'))
local wyrmrest = assert(row(areasColumn, 'Wyrmrest Temple'))
assert(not done.enabled, 'search alone does not select a progress action')
wyrmrest:click()
auto:click()
expectChange('Northrend', wyrmrest.item.number, 'auto')
search:SetText('nothing matches this')
assert(not done.enabled and not row(continentsColumn, 'Northrend'))

tabs.dungeons:click()
assert(search:GetText() == '' and not done.enabled)
assert(not button('Previous').enabled and button('Next').enabled)
local firstRow = AzerothRoutesInstanceRow1
local first = firstRow.item
firstRow.scripts.OnMouseWheel(firstRow, -1)
assert(firstRow.item ~= first and button('Previous').enabled)
button('Previous'):click()
assert(firstRow.item == first)
trackDungeons:click()
search:SetText('ragefire')
local ragefire = assert(row(instances, 'Ragefire Chasm'))
assert(ragefire.state.text == 'Complete' and not filter.dungeons, 'completed instances stay manageable')
ragefire:click()
redo:click()
expectChange('Kalimdor', 2, 'redo')
assert(ragefire.state.text == 'Redo')
done:click()
assert(ragefire.state.text == 'Marked done')
auto:click()
assert(ragefire.state.text == 'Complete')
classic:click()
wrath:click()
assert(startingExpansions.classic and startingExpansions.wrath)
assert(not expansions.classic and expansions.tbc and not expansions.wrath)
assert(not row(instances, 'Ragefire Chasm') and not done.enabled)
search:SetText("magister's terrace")
assert(firstRow:IsVisible() and firstRow.item.key == 'Azeroth' and firstRow.item.number == 3)
search:SetText('ramparts')
assert(row(instances, 'Hellfire Ramparts').item.key == 'Expansion01')
search:SetText('karazhan')
assert(not firstRow:IsVisible(), 'raid hidden from dungeon catalog')
tabs.raids:click()
assert(tbc.checked and not classic.checked and search:GetText() == '')
search:SetText('karazhan')
assert(row(instances, 'Karazhan').item.key == 'Azeroth')
search:SetText('tempest keep')
local eye = assert(row(instances, 'The Eye'))
eye:click()
redo:click()
expectChange('Expansion01', eye.item.number, 'redo')
assert(eye.state.text == 'Redo')
tbc:click()
assert(not firstRow:IsVisible() and not done.enabled, 'no expansion selected')
classic:click()
search:SetText('molten core')
local raid = assert(row(instances, 'Molten Core'))
raid:click()
done:click()
expectChange('Azeroth', 359, 'done')
assert(raid.state.text == 'Marked done')
search:SetText('ragefire')
assert(not firstRow:IsVisible(), 'dungeon hidden from raid catalog')
tabs.dungeons:click()
assert(search:GetText() == 'karazhan', 'each tab keeps its own search')
tabs.exploration:click()
assert(search:GetText() == 'nothing matches this' and not outland.checked and not trackExplore.checked)
search:SetText('lake elrendar')
assert(row(areasColumn, 'Lake Elrendar'), 'exploration is independent of instance expansions')
category:Hide()
for _, w in ipairs(widgets) do assert(not w.item, 'release list entries when settings close') end
AzerothRouteOptions.Open()
assert(row(areasColumn, 'Lake Elrendar') and #widgets == builtCount, 'reopen preferences and reuse controls')
print('Passed separate activity tabs, independent tracking, continent/region/area browsing and progress controls.')
