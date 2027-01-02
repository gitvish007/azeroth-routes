local noop=function()end
local objects={}
local function object(kind)
 local o={kind=kind,scripts={}}
 local methods={}
 function methods:SetScript(key,cb)self.scripts[key]=cb end
 function methods:SetTexture(path) self.texturePath=path end
 function methods:SetText(v)self.text=v end
 function methods:SetWidth(width) self.width=width end
 function methods:SetHeight(height) self.height=height end
 function methods:SetTextColor(...) self.color={...} end
 function methods:SetFontObject(font) self.font=font end
 function methods:SetTexCoord(a,b,c,d)self.index=math.floor(a*8+0.5)+math.floor(c*2+0.5)*8 end
 function methods:CreateTexture()return object('texture') end
 function methods:CreateFontString(_, _, font)
    local label=object('text')
    label.font=font
    return label
 end
 function methods:Show()self.visible=true end
 function methods:Hide()self.visible=false end
 function methods:IsShown()return self.visible~=false end
 setmetatable(o,{__index=function(_,k)return methods[k] or (k:sub(1,1):upper()==k:sub(1,1) and noop or nil) end});objects[#objects+1]=o;return o
end
UIParent=object('ui');GameTooltip=object('tip')
GameFontHighlight, GameFontHighlightSmall = 'GameFontHighlight', 'GameFontHighlightSmall'
local panel
function CreateFrame()panel=object('button');return panel end
local mapFile, px, py, facing, inside='Durotar',0,0,0,false
function GetMapInfo()return mapFile end
function GetPlayerMapPosition()return px,py end
function IsInInstance()return inside end
function GetPlayerFacing()return facing end
local root='AzerothRoutes/'
for _, file in ipairs({'Data', 'PointerData', 'ZoneRoute', 'Pointer'}) do dofile(root..file..'.lua') end
local pointer=AzerothRoutePointer;local clicked=0;pointer:Initialize({},function()clicked=clicked+1 end)
local arrow=objects[5];local title=objects[6];local detail=objects[7];assert(arrow.kind=='texture' and title.kind=='text');local area=AzerothRoutePointerMaps.Kalimdor.zones.Durotar;local p=AzerothRouteData.Kalimdor.stops[3];assert(p[2]=='Durotar')
assert(arrow.texturePath == [[Interface\AddOns\AzerothRoutes\Pointer]], 'renamed pointer texture')
-- Position 100 yards south of the target in the selected local zone.
px=(p[7]-area[1])/area[3];py=(p[8]-area[2]+10000/AzerothRoutePointerMaps.Kalimdor.height)/area[4]
pointer:Update('Kalimdor',3,'open',true);assert(arrow.visible and arrow.index==0 and detail.text:match('100 yd') and title.text==p[3])
facing=math.pi/2;panel.scripts.OnUpdate(panel,0.25);assert(arrow.index==4,'target north is right when facing west');facing=math.pi;panel.scripts.OnUpdate(panel,0.25);assert(arrow.index==8)
facing=0;py=(p[8]-area[2])/area[4];px=(p[7]-area[1]-10000/AzerothRoutePointerMaps.Kalimdor.width)/area[3];panel.scripts.OnUpdate(panel,0.25);assert(arrow.index==4,'east is right when facing north')
mapFile='Kalimdor';px=(p[7]-10000/AzerothRoutePointerMaps.Kalimdor.width)/100;py=p[8]/100;panel.scripts.OnUpdate(panel,0.25);assert(arrow.visible and arrow.index==4 and detail.text:match('100 yd'))
pointer:Update('Kalimdor',114,'open',true)
assert(arrow.visible and not detail.text:match(' yd'), 'an island target has a continent bearing')
mapFile='Durotar';pointer:Update('Kalimdor',114,'unknown',true)
assert(arrow.visible and title.text==AzerothRouteData.Kalimdor.stops[114][3])
pointer:Update('Kalimdor',3,'open',true);inside=true;panel.scripts.OnUpdate(panel,0.25);assert(not arrow.visible);inside=false;px,py=0,0;panel.scripts.OnUpdate(panel,.25);assert(not arrow.visible)
panel.scripts.OnClick(panel);assert(clicked==1);pointer:Update('Azeroth',nil,'complete',true);assert(panel.visible and title.text=='Eastern Kingdoms route complete');pointer:Update(nil,nil,nil,true);assert(not panel.visible);pointer:Update('Kalimdor',3,'open',false);assert(not panel.visible)
print('Pointer tests passed: north/east/west and facing-relative bearings, 100-yard distance, continent and zone map transforms, cross-water travel, missing positions, dungeon interiors, unknown/complete/hidden states, click target.')

-- Keep waypoint names unprefixed and show verification or repeat details
-- in the tooltip. Re-entering the tracker must not accumulate old lines.
do
    local lines, colors
    function GameTooltip:SetOwner(widget) self.owner = widget end
    function GameTooltip:IsOwned(widget) return self.owner == widget end
    function GameTooltip:ClearLines() lines, colors = {}, {} end
    function GameTooltip:AddLine(s, r, g, b)
        lines[#lines + 1] = s
        colors[s] = {r, g, b}
    end
    local function hover()
        panel.scripts.OnEnter(panel)
        return table.concat(lines, '\n')
    end
    AzerothRouteOptions = {AddInstanceTooltip = noop}
    for _, status in ipairs({'open', 'unknown', 'redo'}) do
        pointer:Update('Kalimdor', 2, status, true, 'dungeons', true)
        assert(title.text == 'Ragefire Chasm')
        local tip = hover()
        assert(lines[1] == title.text)
        assert((tip:find('Check your achievement') ~= nil) == (status == 'unknown'))
        assert((tip:find('finish this repeat') ~= nil) == (status == 'redo'))
    end
    dofile(root..'InteriorData.lua')
    local guide = {map = AzerothRouteInteriors[389], targetFloor = 1}
    function guide:Direction() return 4, 'Main Floor    15yd' end
    function guide:Entrance() return self.returning end
    function guide:Automatic() return true end
    function guide:Locating() return self.lost end
    AzerothRouteBossInfo = {Add = function(tip) tip:AddLine('Health') end}
    guide.boss = guide.map.floors[1].bosses[1]
    local outdoorWidth, outdoorHeight = panel.width, detail.height
    pointer:Instance(guide, true)
    assert(title.text == 'Oggleflint' and detail.text == 'Main Floor    15yd')
    assert(detail.font == GameFontHighlight and detail.height > outdoorHeight)
    assert(detail.color[1] < .5 and detail.color[2] >= .94 and detail.color[3] == 1)
    assert(5 + title.height + detail.height + 6 <= panel.height)
    local tip = hover()
    local _, mentions = tip:gsub('Ragefire Chasm', '')
    assert(mentions == 1 and tip == hover() and lines[2] == title.text)
    guide.boss = guide.map.floors[1].bosses[5]
    pointer:Instance(guide, true)
    assert(lines[2] == guide.boss[1], 'update the boss under a stationary pointer')
    assert(title.text == 'Zelemar the Wrathful' and hover():find(guide.boss.summon, 1, true))
    assert(colors[guide.boss.summon][3] > colors[title.text][3], 'quest cue has distinct color')
    guide.boss, guide.returning = nil, true
    pointer:Instance(guide, true)
    assert(not table.concat(lines):find('Zelemar'), 'remove the previous boss when routing to the entrance')
    assert(title.text == 'Entrance' and not hover():find('Entrance'))
    GameTooltip:SetOwner({})
    GameTooltip:ClearLines()
    GameTooltip:AddLine('Another frame')
    guide.boss, guide.returning = guide.map.floors[1].bosses[1], false
    pointer:Instance(guide, true)
    panel.scripts.OnLeave(panel)
    assert(GameTooltip:IsShown() and lines[1] == 'Another frame', 'do not replace a different tooltip')
    local long = AzerothRouteInteriors[532].floors[1].name .. '    1234yd'
    function guide:Direction() return 4, long end
    panel.scripts.OnUpdate(panel, .25)
    assert(detail.text == long and detail.width >= #long * 7 and detail.width + 45 <= panel.width)
    guide.boss = AzerothRouteInteriors[289].floors[1].bosses[4]
    function guide:Direction() return 7, 'Boss below    197yd' end
    pointer:Instance(guide, true)
    assert(title.text == 'Rattlegore' and detail.text == 'Boss below    197yd' and arrow.visible)
    function guide:Direction() return nil, 'Check level. Walkways overlap here.' end
    panel.scripts.OnUpdate(panel, .25)
    assert(not arrow.visible and detail.text == 'Check level. Walkways overlap here.')
    assert(hover():find('Shift%-click'))
    guide.lost = true
    function guide:Direction() return nil, 'Locating your position...' end
    panel.scripts.OnUpdate(panel, .25)
    assert(not arrow.visible and detail.text == 'Locating your position...' and title.text == 'Rattlegore')
    assert(table.concat(lines):find('Keep moving normally') and not table.concat(lines):find('Shift%-click'))
    guide.lost = false
    function guide:Direction() return 4, 'Main Floor    15yd' end
    panel.scripts.OnUpdate(panel, .25)
    assert(arrow.visible and table.concat(lines):find('Shift%-click'))
    pointer:Instance(nil, false)
    assert(panel.width == outdoorWidth and detail.width == outdoorWidth - 45 and detail.height == outdoorHeight)
    assert(detail.font == GameFontHighlightSmall and detail.color[1] == 1, 'restore outdoor tracker style')
end

-- Exercise nearest selection with real entrance coordinates and outdoor map transforms.
local actualZone, instanceName, repairs = "Thunder Bluff", nil, 0
local browsing = false
WorldMapFrame = {IsShown = function() return browsing end}
function GetRealZoneText() return actualZone end
function GetInstanceInfo() return instanceName end
function SetMapToCurrentZone()
    repairs = repairs + 1
    mapFile, px, py = "ThunderBluff", .5, .5
end
local finished = {Kalimdor = {}, Azeroth = {}, Expansion01 = {}, Northrend = {}}
AzerothRouteProgress = {
    Status = function(key, number) return finished[key][number] and "done" or "open" end,
}
local function nearest(key, filter, expected, source)
    local n, result = pointer:Nearest(key, filter)
    assert(n == expected and result == source,
        ("Expected %s %s #%s (%s), got #%s (%s)"):format(key, tostring(filter), tostring(expected), source, tostring(n), tostring(result)))
end
mapFile, px, py = "ThunderBluff", .5, .5
pointer:SamplePosition("Kalimdor", true)
nearest("Kalimdor", "all", 237, "live") -- Thunder Bluff exploration
nearest("Kalimdor", "dungeons", 18, "live") -- Wailing Caverns, across the zone border
finished.Kalimdor[237] = true
nearest("Kalimdor", "exploration", 236, "live") -- Wildmane Water Well
nearest("Azeroth", "dungeons", 3, "order") -- inspecting another continent

-- Browsing another zone does not move the target, even if a server returns stale nonzero coords.
mapFile = "Ogrimmar"
pointer:SamplePosition("Kalimdor", false)
nearest("Kalimdor", "dungeons", 18, "last")
assert(repairs == 0)
pointer:SamplePosition("Kalimdor", true)
assert(repairs == 1 and mapFile == "ThunderBluff")
nearest("Kalimdor", "dungeons", 18, "live")

-- Wildmane Water Well. Malaka'jin in Stonetalon is 737 yd away, closer
-- than any of the seven remaining Mulgore discoveries in the report.
do
    local saved = finished.Kalimdor
    finished.Kalimdor = {[226]=true, [228]=true, [232]=true, [233]=true, [235]=true, [236]=true, [237]=true}
    actualZone, mapFile, px, py = "Mulgore", "Mulgore", .42, .163
    pointer:SamplePosition("Kalimdor", false)
    pointer:Update("Kalimdor", 167, "open", true)
    assert(detail.text:find("737 yd", 1, true))
    nearest("Kalimdor", "exploration", 234, "live") -- Red Rocks
    nearest("Kalimdor", "all", 234, "live")
    mapFile, px, py = "StonetalonMountains", 0, 0
    pointer:SamplePosition("Kalimdor", false)
    nearest("Kalimdor", "exploration", 234, "last")
    pointer:SamplePosition(nil, false)
    pointer:SamplePosition("Kalimdor", false)
    local n, source = pointer:Nearest("Kalimdor", "exploration")
    assert(source == "zone" and AzerothRouteData.Kalimdor.stops[n][2] == "Mulgore")
    assert(mapFile == "StonetalonMountains", "browsing must preserve the viewed map")
    local readPosition = GetPlayerMapPosition
    GetPlayerMapPosition = nil
    pointer:SamplePosition("Kalimdor", false)
    nearest("Kalimdor", "exploration", 224, "order") -- first unfinished local number
    GetPlayerMapPosition = readPosition

    -- With a single distant discovery left, Wailing Caverns across the
    -- border is closer. Keep the zone preference scoped to active exploration.
    for i, stop in ipairs(AzerothRouteData.Kalimdor.stops) do
        if stop[4] == "explore" then finished.Kalimdor[i] = i ~= 232 end
    end
    mapFile, px, py = "Mulgore", .42, .163
    pointer:SamplePosition("Kalimdor", false)
    nearest("Kalimdor", "all", 232, "live")
    nearest("Kalimdor", "dungeons", 18, "live")
    assert(pointer:Nearest("Kalimdor", "all", nil, {Kalimdor=false}) == 18)
    finished.Kalimdor[167] = nil
    finished.Kalimdor[232] = true
    nearest("Kalimdor", "exploration", 167, "live")
    finished.Kalimdor = saved

    actualZone, mapFile, px, py = "The Barrens", "Barrens", .477, .35
    pointer:SamplePosition("Kalimdor", false)
    nearest("Kalimdor", "all", 18, "live") -- local entrances still compete
end

-- With 22 pending discoveries the final route may have a different first
-- stop from the initial suggestion. Do not restart the calculation on every
-- position sample or treat another map view as a new zone entry.
do
    local key = "Expansion01"
    local previous = AzerothRouteZoneRoute.New
    local builds = 0
    function AzerothRouteZoneRoute.New(...)
        builds = builds + 1
        return previous(...)
    end
    actualZone, mapFile, px, py = "Netherstorm", "Netherstorm", .28, .93
    pointer:SamplePosition(key, false)
    pointer:Nearest(key, "exploration")
    for i = 1, 120 do pointer:AdvanceZoneRoute() end
    nearest(key, "exploration", 50, "live")
    px, py = .28, .15
    pointer:SamplePosition(key, false)
    nearest(key, "exploration", 50, "live")
    mapFile, px, py = "BladesEdgeMountains", 0, 0
    pointer:SamplePosition(key, false)
    nearest(key, "exploration", 50, "last")
    assert(builds == 1, "movement and browsing must reuse the zone plan")
    mapFile, px, py = "Netherstorm", .28, .15
    pointer:SamplePosition(key, false, true) -- manually selected destination
    pointer:SamplePosition(key, false)
    pointer:Nearest(key, "exploration")
    for i = 1, 120 do pointer:AdvanceZoneRoute() end
    nearest(key, "exploration", 55, "live")
    assert(builds == 2, "resetting manual guidance should plan from the new position")
    finished[key][55] = true
    assert(pointer:Nearest(key, "exploration") ~= 55 and builds == 3)
    finished[key][55] = nil
    AzerothRouteZoneRoute.New = previous
end

-- Revisited discoveries require a fresh fix within seven yards of the waypoint.
actualZone, mapFile = "Durotar", "Durotar"
px, py = (p[7] - area[1]) / area[3], (p[8] - area[2]) / area[4]
pointer:SamplePosition("Kalimdor", false)
assert(pointer:AtExplorationWaypoint("Kalimdor", 3))
assert(not pointer:AtExplorationWaypoint("Kalimdor", 2), "an entrance cannot complete from arrival")
assert(not pointer:AtExplorationWaypoint("Azeroth", 3), "require the player's continent")
function UnitOnTaxi() return true end
assert(not pointer:AtExplorationWaypoint("Kalimdor", 3))
UnitOnTaxi = nil
mapFile = "SilvermoonCity"
pointer:SamplePosition("Kalimdor", false)
assert(not pointer:AtExplorationWaypoint("Kalimdor", 3), "cached fixes cannot complete a revisit")
mapFile = "Durotar"
local atWaypoint = px
local yardsToZoneX = 100 / (AzerothRoutePointerMaps.Kalimdor.width * area[3])
px = atWaypoint + 7.1 * yardsToZoneX
pointer:SamplePosition("Kalimdor", false)
assert(not pointer:AtExplorationWaypoint("Kalimdor", 3))
pointer:Update("Kalimdor", 3, "redo", true)
assert(arrow.visible, "arrow remains available just outside seven yards")
px = atWaypoint + 6.9 * yardsToZoneX
pointer:SamplePosition("Kalimdor", false)
assert(pointer:AtExplorationWaypoint("Kalimdor", 3))
panel.scripts.OnUpdate(panel, .25)
assert(not arrow.visible, "inside the waypoint arrival radius")

-- Movement retargets from new live coordinates.
actualZone, mapFile, px, py = "Orgrimmar", "Ogrimmar", .532, .487
pointer:SamplePosition("Kalimdor", false)
nearest("Kalimdor", "dungeons", 2, "live")
pointer:SamplePosition(nil, false)
actualZone, mapFile = "Thunder Bluff", "SilvermoonCity"
pointer:SamplePosition("Kalimdor", false)
nearest("Kalimdor", "dungeons", 18, "zone")
assert(mapFile == "SilvermoonCity")
inside = true
pointer:SamplePosition("Kalimdor", true)
nearest("Kalimdor", "dungeons", 2, "order") -- no position samples in instances
inside = false

-- Browse both screenshot locations without changing the physical location or
-- opening the player's local map. Compare the facing-relative bearing to a live fix.
actualZone, mapFile, px, py = "Orgrimmar", "Ogrimmar", .36, .80
pointer:SamplePosition("Kalimdor", false)
for _, example in ipairs({{288, "Azeroth"}, {93, "Ashenvale"}}) do
    pointer:Update("Kalimdor", example[1], "open", true, "all", true, false)
    assert(arrow.visible and detail.text:find(" yd", 1, true))
    local liveBearing, before = arrow.index, repairs
    browsing, mapFile, px, py = true, example[2], .5, .5
    panel.scripts.OnUpdate(panel, .25)
    assert(arrow.visible and arrow.index == liveBearing, "browsing keeps the current bearing")
    assert(not detail.text:find(" yd", 1, true), "a previous position cannot give live distance")
    pointer:SamplePosition("Kalimdor", false)
    facing = nil
    panel.scripts.OnUpdate(panel, .25)
    assert(not arrow.visible, "a facing-relative bearing requires player facing")
    facing = math.pi / 2
    panel.scripts.OnUpdate(panel, .25)
    assert(arrow.visible and arrow.index == (liveBearing + 4) % 16, "turning while browsing updates the arrow")
    assert(repairs == before and mapFile == example[2], "browsing leaves the selected map in place")
    pointer:Update("Kalimdor", example[1], "open", true, "all", true, true)
    assert(not arrow.visible and detail.text == "Travel to Kalimdor", "physical travel still takes precedence")
    browsing, mapFile, px, py, facing = false, "Ogrimmar", .36, .80, 0
    pointer:SamplePosition("Kalimdor", false)
    pointer:Update("Kalimdor", example[1], "open", true, "all", true, false)
    assert(arrow.visible and detail.text:find(" yd", 1, true), "live distance resumes on returning to player map")
end
-- On reload, an already open map can leave only the physical zone center.
pointer:SamplePosition(nil, false)
browsing, mapFile, px, py = true, "Azeroth", 0, 0
pointer:SamplePosition("Kalimdor", false)
pointer:Update("Kalimdor", 288, "open", true, "all", true, false)
assert(arrow.visible and not detail.text:find(" yd", 1, true) and mapFile == "Azeroth")
actualZone = "Thunder Bluff"
panel.scripts.OnUpdate(panel, .25)
assert(not arrow.visible, "a cached position from the previous physical zone cannot set the bearing")
pointer:SamplePosition("Kalimdor", false)
panel.scripts.OnUpdate(panel, .25)
assert(arrow.visible and not detail.text:find(" yd", 1, true))
browsing = false

-- Independent checkboxes migrate prior single-category and all selections.
local solo = pointer:NormalizeFilter("dungeons")
assert(solo.dungeons and not solo.raids and not solo.exploration)
local both = pointer:NormalizeFilter({dungeons = true, raids = true})
local all = pointer:NormalizeFilter("all")
assert(all.raids and all.dungeons and all.exploration)
assert(pointer:Includes("portal", both) and pointer:Includes("raid", both))
assert(not pointer:Includes("explore", both) and not pointer:Includes("deferred", all))
assert(not pointer:Includes("start", both) and pointer:Includes("start", all))
local raid = AzerothRouteData.Kalimdor.stops[286]
actualZone, mapFile, px, py = "Dustwallow Marsh", raid[2], raid[5]/100, raid[6]/100
pointer:SamplePosition("Kalimdor", false)
nearest("Kalimdor", "raids", 286, "live")
nearest("Kalimdor", both, 286, "live")
nearest("Kalimdor", "none", nil, "live")

-- A point projected into the wrong terrain rectangle must not change the player's landmass.
actualZone, mapFile, px, py = "Ghostlands", "EasternPlaguelands", .28, .01
pointer:SamplePosition("Azeroth", false)
local selected, source = pointer:Nearest("Azeroth", "exploration")
assert(source == "zone" and AzerothRouteData.Azeroth.stops[selected][2] == "Ghostlands")
pointer:Update("Azeroth", 52, "open", true, "exploration")
assert(not arrow.visible, "a browsed zone on different terrain cannot place the player")

-- A verified outdoor location in Quel'Thalas can point to Classic Eastern Kingdoms targets.
for _, start in ipairs({{"Eversong Woods", "EversongWoods"}, {"Silvermoon City", "SilvermoonCity"}}) do
    actualZone, mapFile, px, py = start[1], start[2], .5, .5
    pointer:SamplePosition("Azeroth", false)
    pointer:Update("Azeroth", 63, "open", true, "dungeons")
    assert(arrow.visible and arrow.index == 9 and title.text:find("Stratholme"))
    assert(not detail.text:match(" yd"), "distances across separate terrain are not travel distances")
    pointer:Update("Azeroth", 52, "open", true, "exploration")
    assert(arrow.visible and arrow.index == 8 and title.text:find("Zul'Mashar"))
    facing = math.pi / 2
    panel.scripts.OnUpdate(panel, .25)
    assert(arrow.index == 12, "a cross-region bearing responds to player facing")
    facing = 0
end
mapFile, px, py = "Azeroth", .559, .141
panel.scripts.OnUpdate(panel, .25)
assert(arrow.visible and arrow.index == 8, "the Eastern Kingdoms overview also gives the bearing")
mapFile, px, py = "Expansion01", .5, .5
panel.scripts.OnUpdate(panel, .25)
assert(not arrow.visible, "an Outland map position cannot be used for an Eastern Kingdoms target")

actualZone, mapFile, px, py = "Eastern Plaguelands", "EasternPlaguelands", .67, .09
pointer:Update("Azeroth", 12, "open", true, "exploration")
assert(arrow.visible and arrow.index == 0, "the reverse bearing points north into Eversong")
actualZone, mapFile, px, py = "Eastern Plaguelands", "EasternPlaguelands", .266, .116
pointer:SamplePosition("Azeroth", false)
nearest("Azeroth", "dungeons", 63, "live")
for i, stop in ipairs(AzerothRouteData.Azeroth.stops) do
    if stop[4] == "portal" then finished.Azeroth[i] = true end
end
nearest("Azeroth", "dungeons", nil, "live")
assert(pointer:Nearest("Azeroth", "exploration"))
pointer:Update("Azeroth", nil, "complete", true, "dungeons")
assert(title.text == "Eastern Kingdoms dungeons complete")
assert(pointer:Includes("alternate", "dungeons") and not pointer:Includes("portal", "exploration"))
print("Nearest selection passed for Thunder Bluff, movement, cross-zone dungeons, filters, browsing, Classic raids, mixed selections, and separated terrain.")

-- Wrath and TBC encounters share Tanaris; each filter must select the correct door.
local kal = AzerothRouteData.Kalimdor
local tbc = pointer:NormalizeExpansions("tbc")
local wrath = pointer:NormalizeExpansions("wrath")
assert(pointer:Expansion("Kalimdor", kal.stops[271]) == "wrath")
assert(pointer:Expansion("Azeroth", AzerothRouteData.Azeroth.stops[3]) == "tbc")
assert(pointer:Expansion("Kalimdor", kal.stops[286]) == "classic")
actualZone, mapFile = "Tanaris Desert", "Tanaris"
px, py = kal.stops[269][5]/100, kal.stops[269][6]/100
pointer:SamplePosition("Kalimdor", false)
assert(pointer:Nearest("Kalimdor","dungeons", tbc) == 269)
assert(pointer:Nearest("Kalimdor","dungeons", wrath) == 271)
assert(pointer:Nearest("Kalimdor","raids", tbc) == 289)
local out = AzerothRouteData.Expansion01
local instances = {dungeons = true, raids = true}
for n = 1, 18 do
    local stop = out.stops[n]
    assert(stop[4] == "portal" or stop[4] == "raid", "keep the original Outland entrance numbers")
    mapFile, actualZone = stop[2], out.zones[stop[2]][1]
    px, py = stop[5]/100, stop[6]/100
    pointer:SamplePosition("Expansion01",false)
    assert(pointer:Nearest("Expansion01",instances,tbc) == n, "nearest Outland portal "..n)
end
assert(pointer:Nearest("Expansion01",instances,wrath) == nil)
print('Passed geographically colocated expansion filters and nearest targeting at every Outland entrance.')

-- v3.6 stored only two continent flags. Extend a previous all selection on
-- upgrade and respect both narrower selections and a later explicit opt-out.
local function checkContinents(saved, eastern, kalimdor, outland, north)
    local flags = pointer:NormalizeContinents(saved)
    assert(flags.Azeroth == eastern and flags.Kalimdor == kalimdor and flags.Expansion01 == outland and flags.Northrend == north)
end
checkContinents(nil, true, true, true, true)
checkContinents({Azeroth = true, Kalimdor = true}, true, true, true, true)
checkContinents({Azeroth = true}, true, false, false, false)
checkContinents({Kalimdor = true}, false, true, false, false)
checkContinents({}, false, false, false, false)
checkContinents({Azeroth = true, Kalimdor = true, Expansion01 = false}, true, true, false, false)
checkContinents({Azeroth = true, Kalimdor = true, Expansion01 = true}, true, true, true, true)
checkContinents({Azeroth = true, Kalimdor = true, Expansion01 = true, Northrend = false}, true, true, true, false)
checkContinents(pointer:NormalizeContinents("outland"), false, false, true, false)
checkContinents(pointer:NormalizeContinents("northrend"), false, false, false, true)
