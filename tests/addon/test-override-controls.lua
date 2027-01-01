-- Run from the repository root with Lua 5.1: lua5.1 tests/addon/test-override-controls.lua
-- Exercise the actual add-on's login, command parser, map pins and pointer.
local widgets, events = {}, {}
local methods = {}
local function ignore() end
local function widget(parent)
    local item = {parent=parent, scripts={}, visible=true}
    setmetatable(item, {__index=function(_, name)
        return methods[name] or (name:match('^[A-Z]') and ignore or nil)
    end})
    widgets[#widgets+1] = item
    return item
end
function methods:SetScript(event, fn) self.scripts[event] = fn end
function methods:HookScript(event, fn) self.scripts[event] = fn end
function methods:RegisterEvent(event) events[event] = self end
function methods:UnregisterEvent(event) if events[event] == self then events[event] = nil end end
function methods:RegisterForClicks(...) self.clickBindings = {...} end
function methods:CreateTexture() return widget(self) end
function methods:CreateFontString() return widget(self) end
local messages = {}
function methods:AddMessage(text) messages[#messages+1] = text end
function methods:SetText(text) self.text = text end
function methods:GetWidth() return 1002 end
function methods:GetHeight() return 668 end
function methods:GetFrameLevel() return 1 end
function methods:Show() self.visible = true end
function methods:Hide() self.visible = false end
function methods:IsShown() return self.visible end
function methods:Enable() self.enabled = true end
function methods:Disable() self.enabled = false end
function CreateFrame(_, _, parent) return widget(parent) end
function ShowUIPanel(frame)
    frame:Show()
    if frame.scripts.OnShow then frame.scripts.OnShow(frame) end
end
UIParent = widget()
WorldMapFrame = widget(UIParent)
WorldMapButton = widget(WorldMapFrame)
GameTooltip = widget()
DEFAULT_CHAT_FRAME = widget()
SlashCmdList = {}
STANDARD_TEXT_FONT = 'Test font'

local viewedMap = 'Ogrimmar'
local shiftDown = false
local here, zoneName = 'Ogrimmar', 'Orgrimmar'
function GetMapInfo() return viewedMap end
function SetMapToCurrentZone() viewedMap = here end
function GetMapZones(continent) return ({'Orgrimmar', 'Silvermoon City', 'Hellfire Peninsula', 'Dragonblight'})[continent] end
function GetRealZoneText() return zoneName end
function GetZoneText() return zoneName end
function IsInInstance() return false, 'none' end
function IsShiftKeyDown() return shiftDown end
function GetLFGDungeonInfo() return nil end
function GetAchievementInfo(id) return id, 'Earned achievement', 10, true end
function SetMapZoom(continent) viewedMap = ({'Kalimdor', 'Azeroth', 'Expansion01', 'Northrend'})[continent] end
function SetMapByID(id)
    for _, route in pairs(AzerothRouteData) do
        for file, info in pairs(route.zones) do
            if info[2] == id then viewedMap = file; return end
        end
    end
end

-- Existing v3.2 settings win when a legacy table is present at login.
AzerothRoutesSettings = {pointerPosition = {0.1, 0.2}}
KalimdorRouteSettings = {
    overrides = {['Kalimdor|Ogrimmar|portal|Ragefire Chasm'] = 'redo'},
    pointerPosition = {0.3, 0.4},
}
local folder = 'AzerothRoutes/'
for line in io.lines(folder..'AzerothRoutes.toc') do
    local file = line:match('^([%w_-]+%.lua)%s*$')
    if file then dofile(folder..file) end
end
local function equal(actual, expected, message)
    if actual ~= expected then
        error(('%s: expected %s, got %s'):format(message, tostring(expected), tostring(actual)), 2)
    end
end
local function command(text) SlashCmdList.AZEROTHROUTES(text) end
local optionsBindings
local initializeOptions = AzerothRouteOptions.Initialize
function AzerothRouteOptions.Initialize(api)
    optionsBindings = api
    initializeOptions(api)
end
local function clickToolbar(label)
    for _, item in ipairs(widgets) do
        if item.text == label and item.scripts.OnClick and item.visible and item.enabled then
            item.scripts.OnClick(item)
            return
        end
    end
    error('no active map button '..label)
end
local function visiblePin(continent, number, parent)
    for _, pin in ipairs(widgets) do
        if pin.visible and pin.point and pin.parent.visible and pin.routeKey == continent
           and pin.point[1] == number and pin.point.parent == parent then
            return pin
        end
    end
end
local function clickPin(continent, number, button, shift, parent)
    local pin = assert(visiblePin(continent, number, parent), ('pin %s #%d not visible'):format(continent, number))
    local bindings = table.concat(pin.clickBindings or {}, ',')
    assert(bindings:find(button..'Up', 1, true), 'unregistered pin click '..button)
    shiftDown = shift or false
    pin.scripts.OnClick(pin, button)
    shiftDown = false
end
local function current(continent, number)
    local key, n = optionsBindings.getCurrent()
    equal(key, continent, 'current continent')
    equal(n, number, 'current stop')
end
local P = AzerothRouteProgress
local kal, east = 'Kalimdor', 'Azeroth'
local function override(continent, n, want)
    equal(P.Override(continent, n), want, 'override '..continent..' #'..n)
end
local function nextNumber(continent, want) equal(P.Next(continent), want, 'next on '..continent) end
local function checkExplorationIn(map, expected)
    local count = 0
    for _, stop in ipairs(AzerothRouteData[kal].stops) do
        if stop[2] == map and stop[4] == 'explore' then
            override(kal, stop[1], expected)
            count = count + 1
        end
    end
    assert(count > 1, 'fixture must cover several discoveries in '..map)
end
local function barrensEntrances()
    override(kal, 18, 'redo') -- Wailing Caverns had an independent manual repeat.
    override(kal, 212, nil) -- Razorfen Kraul and Downs were already completed automatically.
    override(kal, 217, nil)
end

WorldMapFrame:Hide()
events.PLAYER_LOGIN.scripts.OnEvent(events.PLAYER_LOGIN, 'PLAYER_LOGIN')
equal(SLASH_AZEROTHROUTES1, '/aroute', 'primary slash command')
equal(SLASH_AZEROTHROUTES2, nil, 'register only /aroute')
equal(AzerothRoutesSettings.pointerPosition[1], 0.1, 'existing tracker position')
override(kal, 2, nil)
command(''); equal(viewedMap, kal, 'physical continent'); nextNumber(kal, nil)
assert(not visiblePin(kal, 1) and not visiblePin(kal, 2), 'no start or earned dungeon on completed continent')
command('redo "Ragefire Chasm"'); override(kal, 2, 'redo'); nextNumber(kal, 2)
clickPin(kal, 2, 'RightButton'); equal(viewedMap, 'Ogrimmar', 'continent right-click opens the zone')
current(nil, nil); override(kal, 2, 'redo')
clickPin(kal, 2, 'LeftButton'); current(kal, 2); override(kal, 2, 'redo')
equal(P.Status(kal, 2), 'open', 'choosing a dungeon keeps its repeat unfinished')
assert(visiblePin(kal, 2))
clickPin(kal, 2, 'RightButton', true); override(kal, 2, nil); equal(P.Status(kal, 2), 'done', 'restore real credit')
current(nil, nil)
assert(not visiblePin(kal, 2), 'restoring achievement removes earned dungeon on zone map')

command('ek redo 3'); override(east, 3, 'redo'); nextNumber(east, 3)
command('ek auto 3'); override(east, 3, nil); nextNumber(east, nil)
command('ek redo 63'); override(east, 63, 'redo'); nextNumber(east, 63); nextNumber(kal, nil)
command('ek')
assert(visiblePin(east, 63) and visiblePin(east, 0, 63) and not visiblePin(east, 0, 215))
assert(not visiblePin(east, 64), 'a completed neighboring entrance stays hidden')
clickPin(east, 0, 'RightButton', true, 63)
equal(viewedMap, 'EasternPlaguelands', 'modified continent click on alternate opens the zone')
equal(AzerothRoutesSettings.indices[east], 63, 'the toolbar names the parent of an alternate door')
current(nil, nil); override(east, 63, 'redo')
assert(visiblePin(east, 0, 63) and not visiblePin(east, 64), 'zone map respects parent progress')
clickPin(east, 0, 'LeftButton', false, 63); current(east, 63); override(east, 63, 'redo')
clickPin(east, 0, 'RightButton', false, 63); current(nil, nil); override(east, 63, 'done'); nextNumber(east, nil)
assert(not visiblePin(east, 0, 63) and not visiblePin(east, 63))
command('ek 63'); equal(viewedMap, 'EasternPlaguelands', 'completed number leaves map unchanged')
command('ek')
assert(not visiblePin(east, 0, 63) and not visiblePin(east, 63))
command('ek 63'); equal(viewedMap, east, 'completed number cannot open a zone')
command('ek auto 63'); override(east, 63, nil)
command('redo 2'); override(kal, 2, 'redo'); nextNumber(kal, 2)
command('auto 2'); nextNumber(kal, nil)

command('kalimdor redo zone Durotar'); checkExplorationIn('Durotar', 'redo'); nextNumber(kal, 3)
command('kalimdor')
clickPin(kal, 6, 'LeftButton'); equal(viewedMap, 'Durotar', 'continent left-click opens the zone'); current(nil, nil)
clickPin(kal, 6, 'LeftButton'); current(kal, 6); override(kal, 6, 'redo')
clickPin(kal, 6, 'RightButton'); current(nil, nil); override(kal, 6, 'done')
assert(not visiblePin(kal, 6) and visiblePin(kal, 3), 'marking an area done hides only that area')
override(kal, 2, nil); override(kal, 14, nil)
command('kalimdor auto zone Durotar'); checkExplorationIn('Durotar', nil); nextNumber(kal, nil)
command('filter raids')
command('continent none')
command('kalimdor redo zone Durotar'); checkExplorationIn('Durotar', nil)
optionsBindings.setZone(kal, 'Durotar', 'redo'); checkExplorationIn('Durotar', 'redo')
optionsBindings.setZone(kal, 'Durotar', 'auto'); checkExplorationIn('Durotar', nil)
command('filter all')
command('continent all')
command('redo "Ragefire Chasm"')
command('redo "Razor Hill"')
command('kalimdor')
clickToolbar('>'); equal(AzerothRoutesSettings.indices[kal], 6, 'step past completed pins')
clickToolbar('<'); equal(AzerothRoutesSettings.indices[kal], 2, 'step back past completed pins')
command('auto "Ragefire Chasm"'); equal(AzerothRoutesSettings.indices[kal], 6, 'finishing manual selection advances it')
command('auto "Razor Hill"'); nextNumber(kal, nil)

command('kalimdor redo 18')
command('kalimdor redo zone The Barrens'); checkExplorationIn('Barrens', 'redo'); barrensEntrances(); nextNumber(kal, 14)
command('kalimdor done zone The Barrens'); checkExplorationIn('Barrens', 'done'); barrensEntrances(); nextNumber(kal, 18)
command('kalimdor auto zone The Barrens'); checkExplorationIn('Barrens', nil); barrensEntrances(); nextNumber(kal, 18)
command('kalimdor auto 18'); nextNumber(kal, nil)
-- Quoted names work across continents, without knowing an entrance number.
command('done "The Deadmines"'); override(east, 290, 'done')
command('auto "deadmines"'); override(east, 290, nil)
command('redo "Scarlet Monastery Library"'); override(east, 91, 'redo')
command('done "Scarlet Monastery"'); override(east, 91, 'done'); override(east, 90, 'done')
command('auto "Scarlet Monastery"'); override(east, 91, nil); override(east, 90, nil)
command('redo "Dire Maul"'); override(kal, 201, 'redo'); override(kal, 195, nil)
command('auto "Dire Maul"'); override(kal, 201, nil)
command('redo "Maraudon"'); override(kal, 178, 'redo'); override(kal, 180, 'redo')
command('auto "Maraudon"')
command('auto "Scarlet Monastery Library"')
command([[redo "Magister's Terrace"]]); override(east, 3, 'redo')
command([[auto "Magisters' Terrace"]]); override(east, 3, nil)
command('redo "Missing dungeon"'); assert(messages[#messages]:find('No objective named', 1, true))
command('redo zone "Durotar"'); checkExplorationIn('Durotar', 'redo')
command('auto zone "Durotar"'); checkExplorationIn('Durotar', nil)
messages = {}; command('help')
local help = {}
for i = 2, #messages do
    local usage, description = messages[i]:match('^• (/aroute.-) — (.+)$')
    assert(usage and description, 'one bullet and explanation per command: '..messages[i])
    assert(not help[usage], 'duplicate help entry: '..usage)
    help[usage] = description
end
for _, usage in ipairs({'', ' next', ' ek', ' kalimdor', ' outland', ' northrend', ' ek next', ' 42', ' redo "name"', ' done "name"', ' auto "name"',
    ' redo zone "name"', ' done zone "name"', ' auto zone "name"', ' filter <preset>', ' options',
    ' expansion <preset>', ' continent <preset>', ' show', ' hide', ' toggle', ' lock', ' unlock', ' reset', ' help'}) do
    assert(help['/aroute'..usage], 'missing command bullet for /aroute'..usage)
end
assert(not table.concat(messages):find('/kroute', 1, true))

-- Slash expansion presets preserve the independent category settings. Browsing
-- Outland works from Azeroth and respects a filter that hides all its objectives.
command('filter dungeons')
command('expansion tbc')
assert(AzerothRoutesSettings.expansions.tbc and not AzerothRoutesSettings.expansions.classic)
assert(AzerothRoutesSettings.filter.dungeons and not AzerothRoutesSettings.filter.raids)
command('outland')
equal(viewedMap, 'Expansion01', 'Outland command')
local route = AzerothRouteData.Expansion01
local function findNumber(text)
    for n = 1, route.numbered do
        if route.stops[n][3] == text then return n end
    end
    error('Missing '..text)
end
local eye = findNumber('The Eye')
command('redo "Tempest Keep"'); override('Expansion01', eye, 'redo')
command('auto "The Eye"'); override('Expansion01', eye, nil)
local ramparts = findNumber('Hellfire Ramparts')
command('redo "Hellfire Ramparts"'); override('Expansion01', ramparts, 'redo')
command('outland next'); equal(viewedMap, 'Hellfire', 'jump to the first open Outland dungeon')
command('auto "Hellfire Ramparts"'); override('Expansion01', ramparts, nil)
command('expansion classic')
command('outland')
command('outland '..ramparts); equal(viewedMap, 'Expansion01', 'never show excluded pin')
command('expansion none'); assert(not AzerothRoutesSettings.expansions.tbc)
command('expansion wrath'); assert(AzerothRoutesSettings.expansions.wrath and not AzerothRoutesSettings.expansions.tbc)
command('expansion all'); command('filter all')

-- Karazhan is both a TBC raid and a discovery in Deadwind Pass.
command('expansion none')
command('continent ek')
assert(AzerothRoutesSettings.continents.Azeroth and not AzerothRoutesSettings.continents.Kalimdor)
assert(not AzerothRoutesSettings.expansions.classic and not AzerothRoutesSettings.expansions.tbc)
command('redo "Karazhan"'); override(east, 310, 'redo'); override(east, 362, nil)
command('auto "Karazhan"'); override(east, 310, nil)
command('continent kalimdor')
command('expansion tbc')
assert(AzerothRoutesSettings.continents.Kalimdor and not AzerothRoutesSettings.continents.Azeroth)
command('redo "Karazhan"'); override(east, 362, 'redo'); override(east, 310, nil)
command('auto "Karazhan"'); override(east, 362, nil)
command('continent none')
assert(not AzerothRoutesSettings.continents.Expansion01)
command('continent outland')
local outlandOnly = AzerothRoutesSettings.continents
assert(outlandOnly.Expansion01 and not outlandOnly.Azeroth and not outlandOnly.Kalimdor)
command('expansion none')
local tempestDiscovery = findNumber('Tempest Keep')
command('redo "Tempest Keep"'); override('Expansion01', tempestDiscovery, 'redo'); override('Expansion01', eye, nil)
command('auto "Tempest Keep"'); override('Expansion01', tempestDiscovery, nil)
command('redo "Razor Hill"'); override(kal, 6, 'redo') -- explicitly named, even when hidden
command('auto "Razor Hill"'); override(kal, 6, nil)
command('continent all'); command('expansion all')
assert(AzerothRoutesSettings.continents.Expansion01 and AzerothRoutesSettings.continents.Azeroth and AzerothRoutesSettings.continents.Kalimdor)

-- Sample the character in Thunder Bluff with multiple unfinished objectives.
-- Simulate Wrath returning 0,0 while a different local map is selected.
WorldMapFrame:Hide()
here, zoneName = 'ThunderBluff', 'Thunder Bluff'
function GetPlayerMapPosition() if viewedMap == here then return 0.5, 0.5 end; return 0, 0 end
events.ZONE_CHANGED_NEW_AREA.scripts.OnEvent(events.ZONE_CHANGED_NEW_AREA, 'ZONE_CHANGED_NEW_AREA')
command('redo "Wailing Caverns"')
command('redo "Ragefire Chasm"')
command('redo "Thunder Bluff"')
local function trackerSays(expect)
    for _, region in ipairs(widgets) do
        if region.parent and region.parent.scripts.OnDragStart and region.text and region.text:find(expect, 1, true) then return end
    end
    error('tracker did not show '..expect)
end
local function visibleKinds(allowed)
    local visible = 0
    for _, pin in ipairs(widgets) do
        if pin.point and pin.visible then
            assert(allowed[pin.point[4]], 'unexpected visible '..pin.point[4])
            visible = visible + 1
        end
    end
    assert(visible > 0)
end
command('filter all'); trackerSays('Thunder Bluff')
command('filter dungeons'); trackerSays('Wailing Caverns')
command('kalimdor'); visibleKinds({portal=true, alternate=true})
command('filter exploration'); trackerSays('Thunder Bluff'); visibleKinds({explore=true})
command('redo "Molten Core"'); override(east, 359, 'redo')
command([[redo "Zul'Gurub"]]); override(east, 361, 'redo'); override(east, 334, nil)
command('filter raids'); command('ek'); visibleKinds({raid=true})
clickPin(east, 359, 'LeftButton'); current(nil, nil)
clickPin(east, 359, 'LeftButton'); current(east, 359); override(east, 359, 'redo')
for _, button in ipairs({'LeftButton', 'RightButton'}) do
    command('ek')
    equal(AzerothRoutesSettings.indices[east], 359, 'continent overview starts on the current raid')
    clickPin(east, 361, button)
    equal(AzerothRoutesSettings.indices[east], 361, 'the toolbar follows the inspected raid on '..button)
    equal(viewedMap, AzerothRouteData[east].stops[361][2], 'open the inspected raid zone on '..button)
    current(east, 359); override(east, 361, 'redo')
end
command('ek next')
clickPin(east, 359, 'RightButton'); current(nil, nil); override(east, 359, 'done')
command('filter none')
for _, pin in ipairs(widgets) do
    -- Parent visibility is handled by WoW, but here we inspect only top-level pin canvases.
    if pin.point and pin.visible then assert(not pin.parent.visible, 'active pin with no categories') end
end
command('filter dungeons'); trackerSays('Wailing Caverns')
-- Crossing continents or browsing a different map never measures from the viewed pin.
command('ek'); trackerSays('Wailing Caverns')
equal(viewedMap, east, 'can browse another continent')
WorldMapFrame:Hide(); here, zoneName = 'Ogrimmar', 'Orgrimmar'
events.ZONE_CHANGED_NEW_AREA.scripts.OnEvent(events.ZONE_CHANGED_NEW_AREA, 'ZONE_CHANGED_NEW_AREA')
trackerSays('Ragefire Chasm')
-- A real Wrath combat event should advance the UI before another command or tick.
function IsInInstance() return true, 'party' end
function GetInstanceInfo() return 'Ragefire Chasm', 'party' end
events.PLAYER_ENTERING_WORLD.scripts.OnEvent(events.PLAYER_ENTERING_WORLD, 'PLAYER_ENTERING_WORLD')
for _, frame in ipairs(widgets) do
    if frame.scripts.OnDragStart then assert(not frame:IsShown(), 'tracker must sleep inside RFC') end
end
local logFrame = events.COMBAT_LOG_EVENT_UNFILTERED
logFrame.scripts.OnEvent(logFrame, 'COMBAT_LOG_EVENT_UNFILTERED', 100, 'PARTY_KILL',
    '0x0000000000000001', 'Party member', 2, '0xF130002D00000001', 'Taragaman the Hungerer', 0)
override(kal, 2, 'done')
function IsInInstance() return false, 'none' end
events.PLAYER_ENTERING_WORLD.scripts.OnEvent(events.PLAYER_ENTERING_WORLD, 'PLAYER_ENTERING_WORLD')
trackerSays('Wailing Caverns')
local selection = AzerothRoutesSettings.filter
assert(selection.dungeons and not selection.raids and not selection.exploration, 'persist character checkboxes')

-- Reset from within a dungeon, with hidden overrides on other continents and
-- a partially completed two-boss repeat. The reset must also work a second time.
local function unfinishedAchievement(id) return id, 'Achievement', 10, id ~= 629 end
GetAchievementInfo = unfinishedAchievement
command('done "Ragefire Chasm"')
command('redo "Blackrock Spire"')
command('redo "Hellfire Ramparts"')
optionsBindings.setZone('Northrend', 'Dragonblight', 'redo')
local saved = AzerothRoutesSettings
saved.overrides['retired objective'] = 'redo'
P.DungeonAttempt(east, 245)[9568] = true
assert(optionsBindings.setCurrent(east, 245))
command('hide')
local expansions, continents, position = saved.expansions, saved.continents, saved.pointerPosition
function IsInInstance() return true, 'party' end
events.PLAYER_ENTERING_WORLD.scripts.OnEvent(events.PLAYER_ENTERING_WORLD, 'PLAYER_ENTERING_WORLD')
assert(events.COMBAT_LOG_EVENT_UNFILTERED)
optionsBindings.resetAll()
current(nil, nil)
assert(not next(saved.overrides) and not next(saved.dungeonRepeats) and not P.HasInstanceRepeats())
assert(not events.COMBAT_LOG_EVENT_UNFILTERED and not events.PLAYER_LOGIN.scripts.OnUpdate, 'standby after global reset')
equal(P.Status(kal, 2), 'open', 'manual done becomes an unearned dungeon')
equal(P.Status(east, 245), 'done', 'partly repeated dungeon resumes earned status')
equal(P.Status('Expansion01', ramparts), 'done', 'hidden continent resumes earned status')
equal(P.Status(east, 359), 'done', 'hidden raid resumes earned status')
for n, stop in ipairs(AzerothRouteData.Northrend.stops) do
    if stop[2] == 'Dragonblight' and stop[4] == 'explore' then
        equal(P.Status('Northrend', n), 'done', 'hidden exploration resumes earned status')
    end
end
assert(not saved.enabled and saved.filter == selection and saved.expansions == expansions)
assert(saved.continents == continents and saved.pointerPosition == position)
function IsInInstance() return false, 'none' end
events.PLAYER_ENTERING_WORLD.scripts.OnEvent(events.PLAYER_ENTERING_WORLD, 'PLAYER_ENTERING_WORLD')
command('show'); trackerSays('Ragefire Chasm')
command('kalimdor 2')
clickPin(kal, 2, 'LeftButton'); current(kal, 2); override(kal, 2, nil)
optionsBindings.resetAll(); current(nil, nil)
assert(visiblePin(kal, 2) and P.Status(kal, 2) == 'open', 'repeated reset retains unearned pins')
print('Passed quoted names, help, map filters, nearest targeting, pin selection, legacy macros, zone overrides and global reset.')
