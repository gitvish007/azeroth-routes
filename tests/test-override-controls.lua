-- Run from the repository root with Lua 5.1: lua5.1 tests/test-override-controls.lua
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
function methods:RegisterForClicks(...) self.clickBindings = {...} end
function methods:CreateTexture() return widget(self) end
function methods:CreateFontString() return widget(self) end
function methods:SetText(text) self.text = text end
function methods:GetWidth() return 1002 end
function methods:GetHeight() return 668 end
function methods:GetFrameLevel() return 1 end
function methods:Show() self.visible = true end
function methods:Hide() self.visible = false end
function methods:IsShown() return self.visible end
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
function GetMapInfo() return viewedMap end
function SetMapToCurrentZone() viewedMap = 'Ogrimmar' end
function GetMapZones(continent) return continent == 1 and 'Orgrimmar' or 'Silvermoon City' end
function GetRealZoneText() return 'Orgrimmar' end
function GetZoneText() return 'Orgrimmar' end
function IsInInstance() return false, 'none' end
function IsShiftKeyDown() return shiftDown end
function GetLFGDungeonInfo() return nil end
function GetAchievementInfo(id) return id, 'Earned achievement', 10, true end
function SetMapZoom(continent) viewedMap = ({[1]='Kalimdor', [2]='Azeroth'})[continent] end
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
local function clickPin(continent, number, button, shift)
    for _, pin in ipairs(widgets) do
        if pin.visible and pin.point and pin.routeKey == continent and pin.point[1] == number then
            local bindings = table.concat(pin.clickBindings or {}, ',')
            assert(bindings:find(button..'Up', 1, true), 'unregistered pin click '..button)
            shiftDown = shift or false
            pin.scripts.OnClick(pin, button)
            shiftDown = false
            return
        end
    end
    error(('pin %s #%d not visible'):format(continent, number))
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
equal(SLASH_AZEROTHROUTES2, '/kroute', 'v3.1 command alias')
equal(AzerothRoutesSettings.pointerPosition[1], 0.1, 'existing tracker position')
override(kal, 2, nil)
command(''); equal(viewedMap, kal, 'physical continent'); nextNumber(kal, nil)
clickPin(kal, 2, 'RightButton'); override(kal, 2, 'redo'); nextNumber(kal, 2)
clickPin(kal, 2, 'RightButton'); equal(P.Status(kal, 2), 'done', 'finishing repeated dungeon'); nextNumber(kal, nil)
clickPin(kal, 2, 'RightButton'); override(kal, 2, 'redo')
clickPin(kal, 2, 'RightButton', true); override(kal, 2, nil); equal(P.Status(kal, 2), 'done', 'restore real credit')
clickPin(kal, 2, 'LeftButton'); equal(viewedMap, 'Ogrimmar', 'standard pin click opens the zone')

command('ek redo 3'); override(east, 3, 'redo'); nextNumber(east, 3); nextNumber(kal, nil)
command('ek done 3'); override(east, 3, 'done'); nextNumber(east, nil)
command('ek auto 3'); override(east, 3, nil)
command('redo 2'); override(kal, 2, 'redo'); nextNumber(kal, 2)
command('auto 2'); nextNumber(kal, nil)

command('kalimdor redo zone Durotar'); checkExplorationIn('Durotar', 'redo'); nextNumber(kal, 3)
override(kal, 2, nil); override(kal, 14, nil)
command('kalimdor auto zone Durotar'); checkExplorationIn('Durotar', nil); nextNumber(kal, nil)

command('kalimdor redo 18')
command('kalimdor redo zone The Barrens'); checkExplorationIn('Barrens', 'redo'); barrensEntrances(); nextNumber(kal, 14)
command('kalimdor done zone The Barrens'); checkExplorationIn('Barrens', 'done'); barrensEntrances(); nextNumber(kal, 18)
command('kalimdor auto zone The Barrens'); checkExplorationIn('Barrens', nil); barrensEntrances(); nextNumber(kal, 18)
command('kalimdor auto 18'); nextNumber(kal, nil)
print('Passed slash commands, right-click repeats, Shift-right-click restore, continent selection, and multiword zone overrides with independent dungeon credit.')
