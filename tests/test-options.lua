-- Exercise the standalone Wrath window through its minimap and chat entry points.
local widgets = {}
local methods = {}
local function widget(kind)
    local w = setmetatable({kind = kind, scripts = {}, anchors = {}, enabled = true}, {__index = methods})
    widgets[#widgets + 1] = w
    return w
end
function CreateFrame(kind, name, parent, template)
    local w = widget(kind)
    w.parent, w.name = parent, name
    if name then _G[name] = w end
    if kind == 'CheckButton' then
        assert(template == 'UICheckButtonTemplate')
        w.caption = widget('FontString')
        _G[name .. 'Text'] = w.caption
    elseif template == 'UIPanelCloseButton' then
        w.scripts.OnClick = function() parent:Hide() end
    end
    return w
end
function methods:SetScript(event, callback) self.scripts[event] = callback end
function methods:GetScript(event) return self.scripts[event] end
function methods:HookScript(event, callback)
    local previous = self.scripts[event]
    self.scripts[event] = function(...)
        if previous then previous(...) end
        callback(...)
    end
end
function methods:SetText(text) self.text = text; if self.scripts.OnTextChanged then self.scripts.OnTextChanged(self) end end
function methods:GetText() return self.text end
function methods:SetPoint(anchor, relative, relativeAnchor, x, y) self.anchors[anchor] = {relativeAnchor, x, y} end
function methods:ClearAllPoints() self.anchors = {} end
function methods:SetHeight(value) self.height = value end
function methods:SetWidth(value) self.width = value end
function methods:GetHeight() return self.height or self.parent:GetHeight() end
function methods:SetScale(value) self.scale = value end
function methods:GetEffectiveScale() return (self.scale or 1) * (self.parent and self.parent:GetEffectiveScale() or 1) end
function methods:SetChecked(value) self.checked = not not value end
function methods:GetChecked() return self.checked and 1 or nil end
function methods:GetWidth()
    if self.width then return self.width end
    local left, right = self.anchors.TOPLEFT, self.anchors.TOPRIGHT
    if left and right then return self.parent:GetWidth() - left[2] + right[2] end
    return self.parent:GetWidth()
end
function methods:GetStringWidth() return #self.text * 6 end
function methods:SetHitRectInsets(_, right) self.hitRight = right end
function methods:CreateFontString() return CreateFrame('FontString', nil, self) end
function methods:CreateTexture() return CreateFrame('Texture', nil, self) end
function methods:SetTexture(texture) self.texture = texture end
function methods:SetTexCoord() end
function methods:SetAllPoints() end
function methods:SetFrameStrata(strata) self.strata = strata end
function methods:SetFrameLevel(level) self.level = level end
function methods:GetFrameLevel() return self.level or 0 end
function methods:SetBackdrop(backdrop) self.backdrop = backdrop end
function methods:SetBackdropColor() end
function methods:EnableMouse(value) self.mouseEnabled = value end
function methods:SetMovable(value) self.movable = value end
function methods:SetClampedToScreen(value) self.clamped = value end
function methods:RegisterForClicks(...) self.clickButtons = {...} end
function methods:RegisterForDrag(...) self.dragButtons = {...} end
function methods:StartMoving() assert(self.movable); self.moving = true end
function methods:StopMovingOrSizing() self.moving = false end
function methods:Raise() end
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
function methods:Show()
    if not self.hidden then return end
    self.hidden = false
    if self.scripts.OnShow then self.scripts.OnShow(self) end
end
function methods:Hide()
    if self.hidden then return end
    self.hidden = true
    if self.scripts.OnHide then self.scripts.OnHide(self) end
end
function methods:IsVisible() return not self.hidden and (not self.parent or self.parent:IsVisible()) end
function methods:IsShown() return not self.hidden end
function methods:click()
    assert(self.enabled and self:IsVisible(), self.text)
    if self.scripts.OnMouseDown then self.scripts.OnMouseDown(self, 'LeftButton') end
    if self.kind == 'CheckButton' then self.checked = not self.checked end
    self.scripts.OnClick(self, 'LeftButton')
end
UIParent = widget('Frame')
UIParent:SetWidth(1280)
UIParent:SetHeight(800)
Minimap = CreateFrame('Frame', 'Minimap', UIParent)
Minimap:SetWidth(140)
Minimap:SetHeight(140)
Minimap:SetScale(0.8)
function Minimap:GetCenter() return 1080, 680 end
local cursorX, cursorY
function GetCursorPosition() return cursorX, cursorY end
local popup
StaticPopupDialogs = {}
CANCEL = 'Cancel'
function StaticPopup_Show(name) popup = assert(StaticPopupDialogs[name]) end
UISpecialFrames = {}
function InterfaceOptions_AddCategory() error('standalone window registered with Interface Options') end

local addon = 'AzerothRoutes/'
dofile(addon .. 'Data.lua')
dofile(addon .. 'CreditData.lua')
dofile(addon .. 'Progress.lua')
dofile(addon .. 'Pointer.lua')
SlashCmdList = {}
dofile(addon .. 'Commands.lua')
dofile(addon .. 'Browser.lua')
dofile(addon .. 'Options.lua')
local p = AzerothRouteProgress
local filter = {dungeons = true, raids = true, exploration = true}
local expansions = {classic = true, tbc = true, wrath = true}
local continents = {Azeroth = true, Kalimdor = true, Expansion01 = true, Northrend = true}
local locked, resets = true, 0
local internalMaps = false
local changes = {}
local currentKey, currentNumber
local savedAngle, globalResets = math.pi / 2, 0
local earned = {[629] = true, [647] = true, [479] = true, [496] = true, [4817] = true}
function GetAchievementInfo(id) return id, 'Achievement', 10, earned[id] end
GameTooltip = {SetOwner = function() end, Show = function() end}
function GameTooltip:SetText(value) self.lines = {value} end
function GameTooltip:AddLine(value) self.lines[#self.lines + 1] = value end
local function tooltipText(row)
    row.scripts.OnEnter(row)
    return table.concat(GameTooltip.lines, '\n')
end
p.BindOverrides({})
p.Refresh()
AzerothRouteOptions.Initialize({
    refreshBrowserCredit = function() p.Refresh() end,
    getMinimapAngle = function() return savedAngle end,
    setMinimapAngle = function(value) savedAngle = value end,
    resetAll = function()
        globalResets = globalResets + 1
        currentKey, currentNumber = nil, nil
    end,
    getCurrent = function() return currentKey, currentNumber end,
    setCurrent = function(key, number)
        assert(p.CanMakeCurrent(key, number))
        currentKey, currentNumber = key, number
        AzerothRouteOptions.Refresh()
    end,
    resetCurrent = function()
        currentKey, currentNumber = nil, nil
        AzerothRouteOptions.Refresh()
    end,
    getLocked = function() return locked end,
    setLocked = function(value) locked = value end,
    getInternalMaps = function() return internalMaps end,
    setInternalMaps = function(value) internalMaps = value end,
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
AzerothRouteCommands.Bind({})
local launcher = assert(AzerothRoutesMinimapButton)
assert(launcher.parent == Minimap and launcher:IsVisible())
assert(launcher.clickButtons[1] == 'LeftButtonUp')
assert(launcher.dragButtons[1] == 'LeftButton')
local function checkLauncher(x, y)
    local point = assert(launcher.anchors.CENTER)
    assert(point[1] == 'CENTER' and math.abs(point[2] - x) < 0.001 and math.abs(point[3] - y) < 0.001)
end
checkLauncher(0, 70) -- saved angle, before the window is first opened
local cx, cy = Minimap:GetCenter()
local scale = Minimap:GetEffectiveScale()
cursorX, cursorY = (cx + 240) * scale, cy * scale
launcher.scripts.OnMouseDown(launcher, 'LeftButton')
launcher.scripts.OnDragStart(launcher)
checkLauncher(70, 0) -- cursor wanders outside the circle
cursorX, cursorY = (cx - 3) * scale, (cy - 3) * scale
launcher.scripts.OnUpdate(launcher, 0.02)
checkLauncher(-70 / math.sqrt(2), -70 / math.sqrt(2)) -- cursor very close to center
assert(savedAngle == math.pi / 2, 'drag movement is only saved on release')
launcher.scripts.OnDragStop(launcher)
assert(not launcher.scripts.OnUpdate and math.abs(savedAngle + 3 * math.pi / 4) < 0.001)
launcher.scripts.OnClick(launcher, 'LeftButton')
assert(not AzerothRoutesOptionsPanel, 'releasing a drag does not toggle the window')
Minimap:SetWidth(180)
Minimap:SetHeight(180)
Minimap.scripts.OnSizeChanged(Minimap, 180, 180)
checkLauncher(-90 / math.sqrt(2), -90 / math.sqrt(2))
local hasIcon = false
for _, element in ipairs(widgets) do
    if element.parent == launcher and element.texture == 'Interface\\AddOns\\AzerothRoutes\\MinimapIcon' then
        hasIcon = true
        break
    end
end
assert(hasIcon, 'minimap launcher displays the Azeroth Routes compass')
assert(not AzerothRoutesOptionsPanel and not AzerothRoutesExploreAreaColumn, 'catalog allocated before opening')
launcher:click()
local window = assert(AzerothRoutesOptionsPanel)
assert(window.parent == UIParent and window:IsVisible() and window.clamped and window.movable)
window.scripts.OnDragStart(window)
assert(window.moving)
window.scripts.OnDragStop(window)
assert(not window.moving)
assert(window:GetWidth() >= 700 and window:GetHeight() >= 560, 'enlarge the catalog on a normal display')
assert(#UISpecialFrames == 1 and UISpecialFrames[1] == 'AzerothRoutesOptionsPanel', 'Escape closes the new window')
launcher:click()
assert(not window:IsVisible())
SlashCmdList.AZEROTHROUTES('options')
assert(window:IsVisible(), '/aroute options opens the same frame')

local tabs = {exploration = AzerothRoutesTabExploration, dungeons = AzerothRoutesTabDungeons, raids = AzerothRoutesTabRaids}
local search = AzerothRoutesSearch
local continentsColumn = AzerothRoutesExploreContinentColumn
local regionsColumn = AzerothRoutesExploreRegionColumn
local areasColumn = AzerothRoutesExploreAreaColumn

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

local function countVisibleRows(parent)
    local count = 0
    for _, w in ipairs(widgets) do
        if w.parent == parent and w.item and w:IsVisible() then count = count + 1 end
    end
    return count
end

local function visibleTextIncludes(value)
    for _, w in ipairs(widgets) do
        if w.kind == 'FontString' and w:IsVisible() and w.text and w.text:find(value, 1, true) then
            return true
        end
    end
    return false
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
local makeCurrent, resetCurrent = button('Make current'), button('Reset Navigation')
local bossLoot = button('Boss loot', window)
local browsed, lootResets = {}, 0
AzerothRouteLoot = {}
function AzerothRouteLoot:CanBrowse(name)
    return name ~= 'Halls of Stone' -- simulate a missing entry
end
function AzerothRouteLoot:Browse(owner, name)
    assert(owner == window and self:CanBrowse(name))
    browsed[#browsed+1] = name
    return true
end
function AzerothRouteLoot:ResetFilters(owner)
    assert(owner == window)
    lootResets = lootResets + 1
end
local globalReset = button('Global Reset')
local maps = button('Internal maps')
local classic, tbc, wrath = button('Classic'), button('Burning Crusade'), button('Wrath')
local eastern, kalimdor = button('Eastern Kingdoms'), button('Kalimdor')
local outland, northrend = button('Outland'), button('Northrend')
local trackDungeons, trackExplore, trackRaids = button('Track dungeons'), button('Track exploration'), button('Track raids')
local startingFilters, startingExpansions, startingContinents = filter, expansions, continents
assert(tabs.exploration.selected and not done.enabled)
assert(continentsColumn:IsVisible() and outland:IsVisible() and not classic:IsVisible())
assert(not makeCurrent.enabled and not resetCurrent.enabled)
local function checkFilterRows(track, scope)
    local trackBottom = track.anchors.TOPLEFT[3] - track.height
    local scopeTop = scope.parent.anchors.TOPLEFT[3] + scope.anchors.TOPLEFT[3]
    assert(scopeTop < trackBottom, 'scope filters occupy their own row below tracking')
    assert(globalReset:IsVisible() and globalReset.enabled, 'global reset is available on each tab')
    assert(maps:IsVisible() and maps.enabled and maps.checked == internalMaps)
    assert(maps.anchors.TOPLEFT[3] == track.anchors.TOPLEFT[3], 'internal maps shares the tracking row')
end
checkFilterRows(trackExplore, outland)
assert(not maps.checked and tooltipText(maps):find('next boss', 1, true))
maps:click()
assert(internalMaps == true)

-- Visiting each tab must not silently change the character's tracking mix.
tabs.dungeons:click()
local dungeonExpansions = assert(AzerothRoutesDungeonsExpansionColumn)
local dungeons = assert(AzerothRoutesDungeonsDungeonColumn)
assert(dungeonExpansions:IsVisible() and dungeons:IsVisible())
assert(bossLoot:IsVisible() and not bossLoot.enabled and #browsed == 0)
assert(bossLoot.anchors.TOPLEFT[2] > auto.anchors.TOPLEFT[2] + auto.width
    and bossLoot.anchors.TOPLEFT[3] == auto.anchors.TOPLEFT[3])
assert(not visibleTextIncludes('Dungeon Finder'), 'multiple enabled expansions with no selection')
row(dungeonExpansions, 'Classic'):click()
assert(countVisibleRows(dungeons) >= 12, 'show more instances per page')
assert(trackDungeons:IsVisible() and not trackExplore:IsVisible() and not trackRaids:IsVisible())
assert(tabs.dungeons.selected and classic:IsVisible() and not continentsColumn:IsVisible())
checkFilterRows(trackDungeons, classic)
row(dungeonExpansions, 'Wrath'):click()
assert(visibleTextIncludes('Dungeon Finder') and visibleTextIncludes('Specific Dungeons'))
assert(not makeCurrent.enabled, 'Wrath travel help appears before choosing a dungeon')
tabs.raids:click()
local raidExpansions = assert(AzerothRoutesRaidsExpansionColumn)
local raids = assert(AzerothRoutesRaidsRaidColumn)
assert(raidExpansions:IsVisible() and raids:IsVisible() and not dungeons:IsVisible())
assert(not visibleTextIncludes('Dungeon Finder'), 'Wrath dungeon help is hidden when switching to raids')
assert(trackRaids:IsVisible() and not trackDungeons:IsVisible() and not outland:IsVisible())
checkFilterRows(trackRaids, tbc)
tabs.exploration:click()
local builtCount = #widgets
assert(not raids:IsVisible() and not dungeons:IsVisible())
assert(not visibleTextIncludes('Dungeon Finder'), 'exploration has no dungeon travel help')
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
local maxRegions, maxAreas = 0, 0
visitPages(continentsColumn, function(continent)
    local key = continent.item.key
    local route = AzerothRouteData[key]
    seen[key] = {}
    continent:click()
    maxRegions = math.max(maxRegions, countVisibleRows(regionsColumn))
    visitPages(regionsColumn, function(region)
        local zone = region.item.name
        region:click()
        maxAreas = math.max(maxAreas, countVisibleRows(areasColumn))
        visitPages(areasColumn, function(area)
            local item = area.item
            local stop = route.stops[item.number]
            assert(item.key == key and stop[4] == 'explore' and stop[3] == item.name)
            assert(route.zones[stop[2]][1] == zone and not seen[key][item.number])
            seen[key][item.number] = true
        end)
    end)
end)
assert(maxRegions >= 12 and maxAreas >= 12, 'show more regions and areas per page')
for key, route in pairs(AzerothRouteData) do
    for n, stop in ipairs(route.stops) do
        if stop[4] == 'explore' then assert(seen[key][n], 'inaccessible discovery '..stop[3]) end
    end
end

-- Tracking can be off while checked scopes still constrain browsing and search.
trackExplore:click()
eastern:click()
outland:click()
northrend:click()
assert(startingFilters.exploration and startingContinents.Expansion01)
assert(not filter.exploration and filter.raids and filter.dungeons and not continents.Expansion01)
assert(countVisibleRows(continentsColumn) == 1)
row(continentsColumn, 'Kalimdor'):click()
findPaged(regionsColumn, 'Durotar'):click()
assert(countVisibleRows(areasColumn) > 0 and done.enabled)
kalimdor:click()
assert(countVisibleRows(continentsColumn) == 0 and countVisibleRows(regionsColumn) == 0)
assert(countVisibleRows(areasColumn) == 0 and not done.enabled and not makeCurrent.enabled)
kalimdor:click()
search:SetText('Thrallmar')
assert(countVisibleRows(areasColumn) == 0, 'search cannot reveal an unchecked continent')
outland:click()
assert(row(areasColumn, 'Thrallmar'), 'changing a scope reapplies the current search immediately')
search:SetText('')
eastern:click()
northrend:click()
row(continentsColumn, 'Outland'):click()
assert(not done.enabled and not makeCurrent.enabled)
local hellfire = findPaged(regionsColumn, 'Hellfire Peninsula')
hellfire:click()
assert(not makeCurrent.enabled, 'a whole region has no single destination')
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
assert(not bossLoot:IsVisible() and not bossLoot.enabled, 'no boss loot for exploration areas')
local thrallmarNumber = thrallmar.item.number
assert(makeCurrent.enabled and not resetCurrent.enabled)
makeCurrent:click()
assert(currentKey == 'Expansion01' and currentNumber == thrallmarNumber)
assert(not filter.exploration and continents.Expansion01, 'setting a destination preserves tracking choices')
assert(resetCurrent.enabled, 'return to automatic routing is available')
resetCurrent:click()
assert(not currentKey and makeCurrent.enabled and not resetCurrent.enabled and not p.Override('Expansion01', thrallmarNumber))
done:click()
expectChange('Expansion01', thrallmarNumber, 'done')
assert(thrallmar.state.text == 'Done' and not makeCurrent.enabled)
redo:click()
assert(thrallmar.state.text == 'Redo' and makeCurrent.enabled)
outland:click()
assert(not row(continentsColumn, 'Outland') and not row(areasColumn, 'Thrallmar'))
assert(not done.enabled and not makeCurrent.enabled, 'unchecking the selected continent clears area actions')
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
local expansionNames = {classic = 'Classic', tbc = 'Burning Crusade', wrath = 'Wrath'}
local function verifyInstances(scopeColumn, instanceColumn, kind)
    local found = {}
    for expansion, title in pairs(expansionNames) do
        row(scopeColumn, title):click()
        assert(visibleTextIncludes('Dungeon Finder') == (kind == 'portal' and expansion == 'wrath'))
        assert(not done.enabled and not makeCurrent.enabled, 'an expansion is not a progress action')
        visitPages(instanceColumn, function(w)
            local item = w.item
            local stop = AzerothRouteData[item.key].stops[item.number]
            local key = item.key..':'..item.number
            local scopes = found[key] or {}
            assert(stop[3] == item.name and stop[4] == kind and not scopes[expansion])
            assert(AzerothRoutePointer:Expansion(item.key, stop) == expansion or stop.alsoExpansion == expansion)
            scopes[expansion] = true
            found[key] = scopes
        end)
    end
    for key, route in pairs(AzerothRouteData) do
        for n = 1, route.numbered do
            local stop = route.stops[n]
            if stop[4] == kind then
                local scopes = assert(found[key..':'..n], 'missing entry '..stop[3])
                assert(scopes[AzerothRoutePointer:Expansion(key, stop)] and (not stop.alsoExpansion or scopes[stop.alsoExpansion]))
            end
        end
    end
end
verifyInstances(dungeonExpansions, dungeons, 'portal')
search:SetText('culling of stratholme')
local culling = assert(row(dungeons, 'The Culling of Stratholme'))
assert(visibleTextIncludes('Dungeon Finder'), 'search automatically selects the matching Wrath expansion')
assert(culling.state.text == 'Partial' and not tooltipText(culling):find('Dungeon Finder', 1, true))
assert(tooltipText(culling):find('Normal complete. Clear this dungeon on Heroic', 1, true))
culling:click()
assert(bossLoot.enabled and #browsed == 0, 'selecting a dungeon should not open its loot')
bossLoot:click()
assert(browsed[1] == 'The Culling of Stratholme')
AzerothRouteOptions.Refresh()
culling:click()
assert(lootResets == 0, 'redrawing the same instance must keep loot filters')
search:SetText('halls of stone')
assert(lootResets == 1, 'leaving an instance clears loot filters')
local halls = assert(row(dungeons, 'Halls of Stone'))
halls:click()
assert(not bossLoot.enabled and done.enabled, 'loot availability is independent of progress controls')
assert(halls.state.text == 'Partial')
assert(tooltipText(halls):find('Heroic complete. Clear this dungeon on Normal', 1, true))
search:SetText('')
row(dungeonExpansions, 'Classic'):click()
local previous, advance = button('<', dungeons), button('>', dungeons)
assert(not previous.enabled and advance.enabled)
local firstRow = assert(row(dungeons, 'Blackfathom Deeps'))
local first = firstRow.item
firstRow:click()
assert(done.enabled and makeCurrent.enabled)
firstRow.scripts.OnMouseWheel(firstRow, -1)
assert(firstRow.item ~= first and previous.enabled)
assert(not done.enabled and not makeCurrent.enabled and not bossLoot.enabled, 'paging away clears actions for an off-page instance')
previous:click()
assert(firstRow.item == first)
trackDungeons:click()
maps:click()
assert(internalMaps == false and not filter.dungeons, 'indoor maps can be toggled while dungeon tracking is off')
internalMaps = true
AzerothRouteOptions.Refresh()
assert(maps.checked, 'the checkbox reflects current character settings')
search:SetText('Halls of Stone')
assert(not filter.dungeons and visibleTextIncludes('Dungeon Finder'), 'travel help follows the browsed scope even with tracking off')
wrath:click()
assert(not row(dungeons, 'Halls of Stone') and not visibleTextIncludes('Dungeon Finder'))
wrath:click()
assert(row(dungeons, 'Halls of Stone') and visibleTextIncludes('Dungeon Finder'))
search:SetText('ragefire')
local ragefire = assert(row(dungeons, 'Ragefire Chasm'))
assert(ragefire.state.text == 'Complete' and not filter.dungeons, 'completed instances stay manageable')
ragefire:click()
makeCurrent:click()
assert(currentKey == 'Kalimdor' and currentNumber == 2, 'completed dungeons can be selected for farming directly')
resetCurrent:click()
redo:click()
expectChange('Kalimdor', 2, 'redo')
assert(ragefire.state.text == 'Redo')
makeCurrent:click()
assert(currentKey == 'Kalimdor' and currentNumber == 2)
resetCurrent:click()
assert(not currentKey and ragefire.state.text == 'Redo', 'clearing a destination preserves its queued repeat')
done:click()
assert(ragefire.state.text == 'Marked done')
auto:click()
assert(ragefire.state.text == 'Complete')
classic:click()
wrath:click()
assert(startingExpansions.classic and startingExpansions.wrath)
assert(not expansions.classic and expansions.tbc and not expansions.wrath)
assert(not row(dungeons, 'Ragefire Chasm') and not done.enabled and not makeCurrent.enabled)
search:SetText('')
assert(countVisibleRows(dungeonExpansions) == 1 and row(dungeonExpansions, 'Burning Crusade'))
assert(not trackDungeons.checked and not row(dungeonExpansions, 'Classic'))
search:SetText("magister's terrace")
local terrace = assert(row(dungeons, 'Magisters’ Terrace'))
assert(terrace.item.key == 'Azeroth' and terrace.item.number == 3)
search:SetText('ramparts')
local ramparts = assert(row(dungeons, 'Hellfire Ramparts'))
assert(ramparts.item.key == 'Expansion01' and ramparts.state.text == 'Partial')
local rampartsTip = tooltipText(ramparts)
assert(rampartsTip:find('Normal complete', 1, true) and rampartsTip:find('Heroic', 1, true))
assert(not rampartsTip:find('Dungeon Finder', 1, true))
search:SetText('karazhan')
assert(countVisibleRows(dungeons) == 0, 'raid hidden from dungeon catalog')
tabs.raids:click()
assert(tbc.checked and not classic.checked and search:GetText() == '')
trackRaids:click()
assert(not filter.raids and countVisibleRows(raidExpansions) == 1)
assert(row(raidExpansions, 'Burning Crusade') and not row(raidExpansions, 'Classic'))
classic:click()
wrath:click()
verifyInstances(raidExpansions, raids, 'raid')
search:SetText('ruby sanctum')
local ruby = assert(row(raids, 'The Ruby Sanctum'))
assert(ruby.state.text == 'Partial' and tooltipText(ruby):find('Normal complete', 1, true))
assert(not tooltipText(ruby):find('Dungeon Finder', 1, true))
search:SetText('')
classic:click()
wrath:click()
search:SetText('karazhan')
assert(row(raids, 'Karazhan').item.key == 'Azeroth')
search:SetText('tempest keep')
local eye = assert(row(raids, 'The Eye'))
eye:click()
makeCurrent:click()
assert(currentKey == 'Expansion01' and currentNumber == eye.item.number)
redo:click()
expectChange('Expansion01', eye.item.number, 'redo')
assert(eye.state.text == 'Redo')
tbc:click()
assert(countVisibleRows(raidExpansions) == 0 and countVisibleRows(raids) == 0 and not done.enabled)
assert(not makeCurrent.enabled, 'no actions for an instance hidden by filters')
assert(resetCurrent.enabled, 'reset is available even when the destination is filtered out')
classic:click()
search:SetText('molten core')
local raid = assert(row(raids, 'Molten Core'))
raid:click()
local beforeLoot, routeKey, routeNumber = #changes, currentKey, currentNumber
bossLoot:click()
assert(browsed[2] == 'Molten Core' and #changes == beforeLoot)
assert(currentKey == routeKey and currentNumber == routeNumber, 'browsing drops preserves navigation')
done:click()
expectChange('Azeroth', 359, 'done')
assert(raid.state.text == 'Marked done' and makeCurrent.enabled)
assert(lootResets == 1, 'changing progress must not change loot filters')
search:SetText('ragefire')
assert(lootResets == 2)
assert(countVisibleRows(raids) == 0, 'dungeon hidden from raid catalog')
tabs.dungeons:click()
assert(search:GetText() == 'karazhan', 'each tab keeps its own search')
tabs.exploration:click()
assert(resetCurrent:IsVisible() and resetCurrent.enabled, 'current destination spans tabs and selections')
assert(visibleTextIncludes('The Eye'), 'name the current destination even on another tab')
globalReset:click()
assert(popup and popup.button2 == CANCEL and globalResets == 0 and currentKey == 'Expansion01')
if popup.OnCancel then popup.OnCancel() end
popup = nil
assert(resetCurrent.enabled and globalResets == 0, 'cancelling preserves progress and destination')
globalReset:click()
popup.OnAccept()
assert(globalResets == 1)
assert(not resetCurrent.enabled, 'reflect restored automatic navigation immediately')
assert(search:GetText() == 'nothing matches this' and not outland.checked and not trackExplore.checked)
search:SetText('lake elrendar')
assert(row(areasColumn, 'Lake Elrendar'), 'exploration is independent of instance expansions')
AzerothRoutesOptionsClose:click()
assert(not window:IsVisible())
for _, w in ipairs(widgets) do assert(not w.item, 'release list entries when settings close') end
UIParent:SetWidth(640)
UIParent:SetHeight(480)
SlashCmdList.AZEROTHROUTES('options')
assert(window:GetWidth() * window:GetEffectiveScale() <= UIParent:GetWidth())
assert(window:GetHeight() * window:GetEffectiveScale() <= UIParent:GetHeight())
assert(row(areasColumn, 'Lake Elrendar') and #widgets == builtCount, 'reopen preferences and reuse controls')
tabs.raids:click()
search:SetText('molten core')
row(raids, 'Molten Core'):click()
bossLoot:click()
assert(#browsed == 3 and lootResets == 2)
AzerothRoutesOptionsClose:click()
assert(lootResets == 3, 'closing settings leaves the selected instance')
print('Passed the minimap window, scoped activity columns, search, pagination and manual destination controls.')
