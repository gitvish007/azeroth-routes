local objects={}
local handlers={}
local noop=function() end
local methods={}
function methods:SetScript(kind,callback) self.scripts[kind]=callback end
function methods:HookScript(kind,callback)
    local previous=self.scripts[kind]
    self.scripts[kind]=function(...)
        if previous then previous(...) end
        callback(...)
    end
end
function methods:RegisterEvent(event) handlers[event]=self end
function methods:UnregisterEvent(event) handlers[event]=nil end
function methods:SetWidth(w) self.width=w end
function methods:SetHeight(h) self.height=h end
function methods:SetFrameLevel(n) self.level=n end
function methods:GetWidth() return self.width or 1002 end
function methods:GetHeight() return self.height or 668 end
function methods:GetCenter() return self.centerX or 501, self.centerY or 334 end
function methods:SetPoint(anchor, relative, relativeAnchor, x, y) self.lastAnchor = {anchor, relative, relativeAnchor, x, y} end
function methods:SetAllPoints(target) self.allPoints = target or self.parent end
function methods:SetScale(scale) self.scale = scale end
function methods:GetScale() return self.scale or 1 end
function methods:ClearAllPoints() self.lastAnchor = nil end
function methods:SetMovable(value) self.movable = value end
function methods:SetClampedToScreen(value) self.clamped = value end
function methods:StartMoving() assert(self.movable); self.inMotion = true end
function methods:StopMovingOrSizing() self.inMotion = false end
function methods:GetFrameLevel() return self.level or 1 end
function methods:Hide() self.visible=false end
function methods:Show() self.visible=true end
function methods:IsShown() return self.visible~=false end
function methods:IsVisible() return self:IsShown() and (not self.parent or self.parent:IsVisible()) end
local function object(kind,parent)
  local o={kind=kind,parent=parent,scripts={}}
  setmetatable(o,{__index=function(t,k) if methods[k] then return methods[k] end; if k:match("^(%u)") then return noop end end})
  objects[#objects+1]=o;return o
end
function methods:CreateTexture(_,layer)
    local texture = object('Texture',self)
    texture.layer = layer
    return texture
end
function methods:CreateFontString(_, _, template)
    local font = object('Font', self)
    font.template = template
    return font
end
function methods:GetRegions()
    local regions = {}
    for _, o in ipairs(objects) do
        if o.parent == self and (o.kind == 'Font' or o.kind == 'Texture') then
            regions[#regions+1] = o
        end
    end
    return unpack(regions)
end
function methods:RegisterForClicks(...) self.clicks = {...} end
function methods:SetChecked(checked) self.checked = checked end
function methods:GetChecked() return self.checked end
function methods:SetText(s) self.textValue=s end
function methods:SetFont(_, size) self.fontSize = size end
function methods:SetTextColor(...) self.textColor = {...} end
function CreateFrame(kind,name,parent)
    local frame = object(kind,parent)
    frame.widgetName = name
    return frame
end
WorldMapFrame=object('Frame');WorldMapButton=object('Button',WorldMapFrame)
GameTooltip=object('Tooltip'); DEFAULT_CHAT_FRAME=object('Frame');SlashCmdList={};STANDARD_TEXT_FONT='font'

local here, mapFile, instanceType, instanceName, currentZone, floor
local difficulty = 1
local files = {[1]='Kalimdor',[2]='Azeroth',[3]='Expansion01',[4]='Northrend'}
local function setLocation(file, name, instance, dungeon)
    here, currentZone, instanceType, instanceName = file, name, instance, dungeon
end
function GetMapInfo() return mapFile end
function SetDungeonMapLevel(level) floor = level end
function GetCurrentMapDungeonLevel() return floor or 0 end
function SetMapZoom(n) mapFile=assert(files[n]) end
function SetMapToCurrentZone() mapFile=here end
function GetCurrentMapContinent()
  for key,route in pairs(AzerothRouteData) do
    if mapFile==key or route.zones[mapFile] then return ({Kalimdor=1,Azeroth=2,Expansion01=3,Northrend=4})[key] end
  end
  return 0
end
function SetMapByID(n)
  for _,route in pairs(AzerothRouteData) do
    for file,z in pairs(route.zones) do if n==z[2] then mapFile=file; return end end
  end
end
function IsInInstance() return instanceType~=nil,instanceType or 'none' end
function GetMapZones(n)
    if n==1 then return 'Durotar','Azuremyst Isle','Bloodmyst Isle','Orgrimmar' end
    if n==3 then return 'Hellfire Peninsula', "Blade's Edge Mountains", 'Nagrand', 'Shattrath City' end
    if n==4 then return 'Dalaran', 'Drachenöde', 'Borean Tundra' end
    return 'Silvermoon City','Eversong Woods','Ghostlands',"Isle of Quel'Danas",'Unterstadt'
end
function GetRealZoneText() return currentZone end
function GetZoneText() return currentZone end
function GetInstanceInfo() return instanceName,instanceType,difficulty,nil,5 end
function GetLFGDungeonInfo(id) if id==198 then return 'Terrasse der Magister' end end
function ShowUIPanel(o) o:Show();if o.scripts.OnShow then o.scripts.OnShow(o) end end
function methods:SetTexture(s) self.textureFile=s end
local loginMessages = 0
function methods:AddMessage(s)
    self.lastMessage = s
    if s:find('Azeroth Routes v', 1, true) and s:find('loaded.', 1, true) then
        loginMessages = loginMessages + 1
    end
end

UIParent=object('Frame')
local parent=arg[1] or 'AzerothRoutes/'
local complete,criterionDone,unavailable={},{},{}
local children={};local allDone=false;local scans=0
function GetAchievementInfo(id)
    scans=scans+1
    if not unavailable[id] then return id,'Achievement',10,allDone or complete[id] end
end
function GetAchievementNumCriteria(id) return #(children[id] or {}) end
function GetAchievementCriteriaInfo(id,index)
    local cid=children[id][index]
    return 'Localized name',43,criterionDone[cid],0,1,nil,nil,123,nil,cid
end
-- A copied v3.1 per-character save still uses the old global.
KalimdorRouteSettings = {
    index = 77, enabled = true, pointerPosition = {0.2, -0.3},
    overrides = {['Kalimdor|Ogrimmar|portal|Ragefire Chasm'] = 'done'},
    currentObjective = {key = 'Kalimdor', id = 'Kalimdor|Durotar|explore|Valley of Trials'},
}
local addonVersion
function GetAddOnMetadata(addon, field)
    assert(addon == 'AzerothRoutes' and field == 'Version')
    return addonVersion
end
for line in io.lines(parent..'AzerothRoutes.toc') do
    addonVersion = line:match('^## Version:%s*(%S+)') or addonVersion
    if line:match('%.lua$') then dofile(parent..line) end
end
local controls
local initializeOptions = AzerothRouteOptions.Initialize
function AzerothRouteOptions.Initialize(api)
    controls = api
    initializeOptions(api)
end
local function addCriterion(rule)
    if rule.normal then
        addCriterion(rule.normal)
        addCriterion(rule.heroic)
    elseif rule.groups then
        for _, alternatives in ipairs(rule.groups) do
            for _, test in ipairs(alternatives) do addCriterion(test) end
        end
    elseif rule[2] then
        children[rule[1]] = children[rule[1]] or {}
        table.insert(children[rule[1]], rule[2])
    end
end
for _,rules in pairs(AzerothRouteCredit) do
    for _,rule in pairs(rules) do
        addCriterion(rule)
    end
end
local function fire(e, ...)
    local frame = handlers[e]
    if frame then frame.scripts.OnEvent(frame,e,...) end
end
local function tick(sec)
    local callback = handlers.PLAYER_LOGIN.scripts.OnUpdate
    if callback then callback(handlers.PLAYER_LOGIN, sec) end
end
local function command(s) SlashCmdList.AZEROTHROUTES(s) end
local function widgetHeading()
    for _,o in ipairs(objects) do
        if o.kind == "Font" and o.parent and o.parent.scripts.OnDragStart and o.lastAnchor and o.lastAnchor[1]=="TOPLEFT" then
            return o.textValue, o.parent
        end
    end
end
local function pointerIs(s)
    local value=widgetHeading();assert(value and value:find(s,1,true),(value or 'no heading')..' expected '..s)
end
local function waypointIs(key, index)
    local name = AzerothRouteData[key].stops[index][3]
    assert(widgetHeading() == name, (widgetHeading() or 'no heading') .. ' expected ' .. name)
end
local function clickPointer()
    local _,p=widgetHeading();p.scripts.OnMouseDown(p);p.scripts.OnClick(p)
end
local function checkBossLoot(button, expected)
    assert(button:IsVisible() and button.parent == WorldMapButton and not button.scripts.OnUpdate)
    local browse, opened = AzerothRouteLoot.Browse
    function AzerothRouteLoot:Browse(panel, name)
        assert(panel == WorldMapButton)
        opened = name
    end
    button.scripts.OnClick(button, 'LeftButton')
    AzerothRouteLoot.Browse = browse
    assert(opened == expected and AzerothRouteLoot:CanBrowse(opened), expected)
end
-- Login inside a raid must bind saved credit and commands without constructing
-- navigation frames, allocating pins, querying achievements, or ticking every frame.
WorldMapFrame:Hide()
setLocation('MoltenCore','Molten Core','raid','Molten Core')
local beforeLogin = #objects
fire('PLAYER_LOGIN')
assert(loginMessages == 1 and DEFAULT_CHAT_FRAME.lastMessage:find('Azeroth Routes v'..addonVersion, 1, true))
assert(DEFAULT_CHAT_FRAME.lastMessage:find('/aroute help', 1, true) and DEFAULT_CHAT_FRAME.lastMessage:find('/aroute options', 1, true))
assert(controls.getMinimapAngle() == nil, 'existing characters start at the default minimap position')
controls.setMinimapAngle(1.25)
assert(AzerothRoutesSettings.minimapAngle == 1.25 and controls.getMinimapAngle() == 1.25)
local restoredKey, restoredNumber = controls.getCurrent()
assert(restoredKey == 'Kalimdor' and restoredNumber == 8, 'resolve saved objective identity at login')
controls.resetCurrent()
assert(scans == 0 and not handlers.WORLD_MAP_UPDATE and not handlers.CRITERIA_UPDATE)
assert(not handlers.COMBAT_LOG_EVENT_UNFILTERED and not handlers.PLAYER_LOGIN.scripts.OnUpdate)
assert(#objects == beforeLogin, 'standby created navigation UI')
assert(AzerothRoutesSettings.pointerLocked, 'upgraded tracker locks without losing saved position')
command('unlock'); assert(AzerothRoutesSettings.pointerLocked == false)
command('lock'); assert(AzerothRoutesSettings.pointerLocked)
command('kalimdor 2'); command('show'); tick(60)
assert(mapFile == nil and scans == 0 and #objects == beforeLogin)
-- Explicitly opening settings immediately after logging in inside an instance
-- reads the character's achievements even though outdoor polling has never run.
complete[686] = true
controls.refreshBrowserCredit()
assert(AzerothRouteProgress.Status('Azeroth',359) == 'done')
assert(controls.setCurrent('Azeroth',359) and AzerothRouteProgress.Override('Azeroth',359) == 'redo')
assert(handlers.COMBAT_LOG_EVENT_UNFILTERED and not handlers.PLAYER_LOGIN.scripts.OnUpdate)
controls.resetCurrent()
assert(not AzerothRouteProgress.Override('Azeroth',359) and not handlers.COMBAT_LOG_EVENT_UNFILTERED)
complete[686] = nil
-- Native instance loot works before outdoor navigation has ever started.
-- Both Trials use the same art. A direct teleport must switch the boss list.
do
    local baseline, beforeScans = #objects, scans
    setLocation('TheArgentColiseum', 'Trial of the Crusader', 'raid', 'Trial of the Crusader')
    SetMapToCurrentZone()
    fire('PLAYER_ENTERING_WORLD')
    assert(#objects == baseline and handlers.WORLD_MAP_UPDATE)
    ShowUIPanel(WorldMapFrame)
    local lootButton = objects[baseline + 1]
    assert(lootButton.textValue == 'Boss loot')
    checkBossLoot(lootButton, 'Trial of the Crusader')
    setLocation('TheArgentColiseum', 'Trial of the Champion', 'party', 'Trial of the Champion')
    fire('PLAYER_ENTERING_WORLD')
    checkBossLoot(lootButton, 'Trial of the Champion')
    SetMapZoom(4)
    fire('WORLD_MAP_UPDATE')
    assert(not lootButton:IsShown())
    SetMapToCurrentZone()
    fire('WORLD_MAP_UPDATE')
    checkBossLoot(lootButton, 'Trial of the Champion')
    setLocation('VioletHold', 'Violet Hold', 'party', 'Violet Hold')
    SetMapToCurrentZone()
    fire('PLAYER_ENTERING_WORLD')
    checkBossLoot(lootButton, 'The Violet Hold')
    setLocation('Ragefire', 'Ragefire Chasm', 'party', 'Ragefire Chasm')
    fire('PLAYER_ENTERING_WORLD')
    assert(not lootButton:IsShown() and not handlers.WORLD_MAP_UPDATE)
    assert(scans == beforeScans and not handlers.PLAYER_LOGIN.scripts.OnUpdate)
    WorldMapFrame:Hide()
end
setLocation('Ogrimmar','Orgrimmar');complete[629]=true
fire('PLAYER_ENTERING_WORLD')
assert(handlers.WORLD_MAP_UPDATE and not handlers.COMBAT_LOG_EVENT_UNFILTERED)
assert(AzerothRoutesSettings.pointerPosition[2] == -0.3, 'preserve saved tracker position')
assert(AzerothRouteProgress.Override('Kalimdor', 2) == 'done', 'preserve the v3.1 dungeon override')
-- Outland has many centered labels. Reserve connector textures only for
-- the offset labels, then recycle them as we switch between maps.
do
    local baseline = #objects
    command('outland')
    local allocated, buttons, dots = #objects, 0, 0
    local stop = AzerothRouteData.Expansion01.stops[4]
    local label, exact, handler
    for i = baseline+1, allocated do
        local o = objects[i]
        if o.point then
            buttons = buttons + 1
            handler = handler or o.scripts.OnClick
            assert(o:IsVisible() and o.scripts.OnClick == handler)
            if o.point == stop then label = o end
        elseif o.kind == 'Texture' and o.layer == 'ARTWORK' then
            dots = dots + 1
            if o.lastAnchor[4] == stop[7]*1002/100-2 and o.lastAnchor[5] == 2-stop[8]*668/100 then exact = o end
        end
    end
    assert(buttons == #AzerothRouteData.Expansion01.stops and dots < buttons)
    assert(allocated - baseline < buttons * 4, 'unnecessary hidden marker textures')
    assert(exact and exact:IsVisible() and label.text.textValue == '4' and label.lastAnchor[4] == stop[9]*1002/100)
    local anchor = label.lastAnchor
    fire('WORLD_MAP_UPDATE')
    assert(label.lastAnchor == anchor, 'repeated map event moved an unchanged label')
    label.parent:SetWidth(900)
    fire('WORLD_MAP_UPDATE')
    assert(label.lastAnchor[4] == stop[9]*900/100, 'resize did not update label position')
    label.parent:SetWidth(1002)
    for i=1,3 do command('outland 1'); command('outland') end
    assert(#objects == allocated and label.lastAnchor[4] == anchor[4], 'reopening a map grew the pin pool')
end
waypointIs('Kalimdor', 3);command('');assert(mapFile=='Kalimdor');assert(AzerothRoutesSettings.indices.Kalimdor==3)
clickPointer();assert(mapFile=='Durotar')
do
    local canvas, dots = nil, 0
    for _, o in ipairs(objects) do
        if o.point and o:IsVisible() then canvas = o.parent; break end
    end
    assert(canvas)
    for _, o in ipairs(objects) do
        if o.parent == canvas and o.kind == 'Texture' and o:IsVisible() then
            assert(o.layer == 'ARTWORK', 'continent connector leaked onto centered zone labels')
            dots = dots + 1
        end
    end
    assert(dots == 1, 'only the current target dot should be visible in Durotar')
end
criterionDone[AzerothRouteCredit.Kalimdor[3][2]]=true
local pre=scans;for i=1,60 do fire('CRITERIA_UPDATE') end; tick(.15);assert(scans==pre);tick(.15)
waypointIs('Kalimdor', 4);assert(AzerothRoutesSettings.indices.Kalimdor==4)
command('ek 279');assert(mapFile=='Stormwind');waypointIs('Kalimdor', 4);fire('WORLD_MAP_UPDATE');assert(mapFile=='Stormwind')
-- Browsing does not move the pointer, and actual credit still advances it.
command('kalimdor 199');criterionDone[AzerothRouteCredit.Kalimdor[4][2]]=true
fire('MAP_EXPLORATION_UPDATED');tick(.3);waypointIs('Kalimdor', 5);assert(AzerothRoutesSettings.indices.Kalimdor==199)
command('next');assert(mapFile=='Durotar' and AzerothRoutesSettings.indices.Kalimdor==5)
setLocation('SilvermoonCity','Silvermoon City');fire('ZONE_CHANGED_NEW_AREA');tick(.3);waypointIs('Azeroth', 2);command('next');assert(mapFile=='Sunwell')
complete[868]=true;fire('ACHIEVEMENT_EARNED');tick(.3);waypointIs('Azeroth', 3);assert(mapFile=='Sunwell')
complete[661]=true;fire('ACHIEVEMENT_EARNED');tick(.3);waypointIs('Azeroth', 3)
assert(AzerothRouteProgress.Status('Azeroth',3)=='partial')
complete[682]=true;fire('ACHIEVEMENT_EARNED');tick(.3);waypointIs('Azeroth', 4);assert(mapFile=='EversongWoods')
command('hide');local _,tracker=widgetHeading();assert(not tracker:IsShown());command('show');assert(tracker:IsShown());waypointIs('Azeroth', 4)
assert(tracker.clamped and not tracker.movable and tracker.lastAnchor[1] == 'CENTER')
tracker.scripts.OnMouseDown(tracker); tracker.scripts.OnDragStart(tracker)
assert(not tracker.inMotion and AzerothRoutesSettings.pointerPosition[1] == .2)
command('unlock')
tracker.scripts.OnDragStart(tracker)
assert(tracker.movable and tracker.inMotion)
tracker.centerX, tracker.centerY = 601, 234
tracker.scripts.OnDragStop(tracker)
assert(not tracker.inMotion and AzerothRoutesSettings.pointerPosition[1] == 100/1002)
assert(AzerothRoutesSettings.pointerPosition[2] == -100/668)
command('hide')
command('reset')
assert(tracker:IsShown() and tracker.lastAnchor[1] == 'TOP' and tracker.lastAnchor[5] == -90)
assert(AzerothRoutesSettings.pointerPosition == nil and tracker.movable, 'reset preserved unlocked setting')
tracker.scripts.OnDragStart(tracker); command('lock')
assert(not tracker.movable and not tracker.inMotion and AzerothRoutesSettings.pointerPosition)
command('reset'); tracker.scripts.OnDragStop(tracker)
assert(not tracker.movable and AzerothRoutesSettings.pointerPosition == nil, 'late drag stop cannot undo reset')
command('filter none'); command('reset')
assert(not tracker:IsShown() and not AzerothRoutesSettings.filter.dungeons, 'reset leaves activity filters alone')
assert(AzerothRouteProgress.Override('Kalimdor',2) == 'done', 'reset preserves route progress')
command('filter all')
setLocation('ShattrathCity','Shattrath City');fire('PLAYER_ENTERING_WORLD');assert(tracker:IsShown())
command('filter dungeons')
command('expansion tbc'); command('outland next'); waypointIs('Expansion01', 1); assert(mapFile=='Hellfire')
command('ek 63'); assert(mapFile=='Hellfire', 'Classic dungeon pin hidden under Burning Crusade')
command('expansion classic'); command('outland next')
assert(mapFile=='Expansion01' and AzerothRoutesSettings.expansions.classic and not AzerothRoutesSettings.expansions.tbc)
command('expansion all'); command('filter all'); command('ek 279'); assert(mapFile=='Stormwind' and tracker:IsShown())
setLocation('Dalaran','Dalaran');fire('PLAYER_ENTERING_WORLD');assert(tracker:IsShown())
-- Combat-log listening is scoped to actual instance type and active repeat.
setLocation('Ragefire','Ragefire Chasm','party','Ragefire Chasm');fire('PLAYER_ENTERING_WORLD')
assert(not tracker:IsShown() and not handlers.PLAYER_LOGIN.scripts.OnUpdate)
assert(not handlers.CRITERIA_UPDATE and not handlers.WORLD_MAP_UPDATE and not handlers.COMBAT_LOG_EVENT_UNFILTERED)
local beforeStandby = scans
command('ek 4'); command('show'); fire('ACHIEVEMENT_EARNED',629); tick(200)
assert(mapFile == 'Stormwind' and scans == beforeStandby and not tracker:IsShown())
command('hide'); command('reset')
assert(AzerothRoutesSettings.enabled and not tracker:IsShown() and scans == beforeStandby, 'reset respects instance standby')
command('redo "Ragefire Chasm"')
assert(handlers.COMBAT_LOG_EVENT_UNFILTERED and not tracker:IsShown(), 'redo in standby did not arm listener')
assert(controls.setCurrent('Kalimdor', 2) and not tracker:IsShown(), 'choose an active repeat in standby')
local beforeKill = scans
fire('COMBAT_LOG_EVENT_UNFILTERED', 1, 'PARTY_KILL', '0x0000000000000001', 'Player', 1,
     '0xF130002D00000001', 'Taragaman', 0)
assert(AzerothRouteProgress.Override('Kalimdor',2) == 'done')
assert(not controls.getCurrent(), 'the repeat kill releases the current objective inside the instance')
assert(not handlers.COMBAT_LOG_EVENT_UNFILTERED and not tracker:IsShown() and scans==beforeKill)
setLocation('SilvermoonCity','Silvermoon City');fire('PLAYER_ENTERING_WORLD')
assert(tracker:IsShown() and AzerothRoutesSettings.enabled and handlers.PLAYER_LOGIN.scripts.OnUpdate)
waypointIs('Azeroth', 4)
command('hide');setLocation('BlackwingLair','Blackwing Lair','raid','Blackwing Lair');fire('PLAYER_ENTERING_WORLD')
assert(not tracker:IsShown() and not AzerothRoutesSettings.enabled)
setLocation('SilvermoonCity','Silvermoon City');fire('PLAYER_ENTERING_WORLD')
assert(not tracker:IsShown() and not AzerothRoutesSettings.enabled)
command('show')
local current=AzerothRouteCredit.Azeroth[4][1];unavailable[current]=true;fire('CRITERIA_UPDATE');tick(.3);waypointIs('Azeroth', 4);unavailable[current]=nil
command('ek 4')
local function pinShown(key, number)
    for _, widget in ipairs(objects) do
        if widget.routeKey == key and widget.point and widget.point[1] == number
           and widget:IsShown() and widget.parent:IsShown() then return true end
    end
    return false
end
assert(pinShown('Azeroth', 4), 'unverified exploration is a pending map objective')
allDone=true;tick(21);pointerIs('Eastern Kingdoms route complete');command('next');assert(mapFile=='Azeroth' and AzerothRouteProgress.Next('Azeroth')==nil)
setLocation('Ogrimmar','Orgrimmar');fire('ZONE_CHANGED_NEW_AREA');pointerIs('Kalimdor route complete')
local function openContinent(key)
    local word = ({Azeroth='ek',Kalimdor='kalimdor',Expansion01='outland',Northrend='northrend'})[key]
    command(word)
    return word
end
local function overlayShown(key)
    local path = [[Interface\AddOns\AzerothRoutes\Route]] .. key
    for _, widget in ipairs(objects) do
        if widget.textureFile == path and widget:IsShown() and widget.parent:IsShown() then return true end
    end
    return false
end
for key in pairs(AzerothRouteData) do
    openContinent(key)
    local done, total = AzerothRouteProgress.Counts(key)
    assert(done == total and total > 0)
    local label = AzerothRoutePointer.ContinentNames[key]..' complete  ('..done..'/'..total..')'
    local heading = false
    for _, widget in ipairs(objects) do
        if widget.textValue == label and widget:IsShown() then heading = true end
        assert(not (widget.point and widget:IsShown() and widget.parent:IsShown()), 'completed map has a pin')
    end
    assert(heading and not overlayShown(key), 'completed overview should show its total and hide route traces')
end
allDone, complete, criterionDone = false, {}, {}
command('auto "Ragefire Chasm"')
tick(21)
for _,key in ipairs({'Azeroth','Kalimdor','Expansion01','Northrend'}) do
    local route, word = AzerothRouteData[key], openContinent(key)
    assert(overlayShown(key), 'missing all-pending continent overlay for '..key)
    for i=1,route.numbered do
        local stop = route.stops[i]
        if stop[4] ~= 'deferred' and stop[4] ~= 'start' then command(word..' '..i);assert(mapFile==stop[2]) end
    end
end
command('kalimdor')
assert(pinShown('Kalimdor',3) and not pinShown('Kalimdor',1))
criterionDone[AzerothRouteCredit.Kalimdor[3][2]] = true
fire('MAP_EXPLORATION_UPDATED'); tick(.3)
assert(not pinShown('Kalimdor',3) and pinShown('Kalimdor',4) and not overlayShown('Kalimdor'))
command('ek 3')
assert(mapFile == 'Sunwell' and pinShown('Azeroth', 2) and pinShown('Azeroth', 3))
complete[868] = true
fire('ACHIEVEMENT_EARNED'); tick(.3)
assert(not pinShown('Azeroth', 2) and pinShown('Azeroth', 3), 'earning raid credit removes only the raid pin')
command('ek')
assert(not pinShown('Azeroth', 2) and pinShown('Azeroth', 3))
complete[661] = true
fire('ACHIEVEMENT_EARNED'); tick(.3)
assert(pinShown('Azeroth', 3), 'normal-only dungeon credit keeps the pin')
complete[682] = true
fire('ACHIEVEMENT_EARNED'); tick(.3)
assert(not pinShown('Azeroth', 3), 'earning Heroic credit removes the continent pin')
allDone = true
tick(21)
print('Passed route loading, active numbered map lookups, progress events, raid/dungeon standby, repeat credit while suspended, and automatic resume with per-character visibility.')

-- Reproduce the reported selections through the normal map events and slash commands.
WorldMapFrame:Hide()
setLocation('EversongWoods', 'Eversong Woods')
function GetPlayerMapPosition() return .5, .5 end
function GetPlayerFacing() return 0 end
fire('ZONE_CHANGED_NEW_AREA')
command('expansion classic')
command('continent ek')
command('filter exploration')
command([[redo "Zul'Mashar"]])
local arrow
for _, object in ipairs(objects) do
    if object.parent == tracker and object.textureFile == [[Interface\AddOns\AzerothRoutes\Pointer]] then
        arrow = object
    end
end
local function checkArrow(expectedNumber)
    assert(mapFile == 'EversongWoods' and AzerothRoutesSettings.indices.Azeroth == expectedNumber)
    assert(tracker:IsShown() and arrow and arrow.visible, 'missing arrow to EK pin '..expectedNumber)
end
checkArrow(52)
command('expansion none')
checkArrow(52)
command('filter dungeons')
assert(not tracker:IsShown(), 'dungeons need an expansion')
command('expansion classic')
command('continent none')
command([[redo "Stratholme main gate (west arch)"]])
checkArrow(63)
command('filter exploration')
assert(not tracker:IsShown(), 'exploration needs a continent')
command('continent ek')
command([[redo "Stillwhisper Pond"]])
checkArrow(4) -- a TBC-introduced zone with Classic selected for instances
command('continent kalimdor')
assert(not arrow:IsShown(), 'the EK arrow disappears when only Kalimdor exploration is selected')
print('Passed Eversong navigation to Stratholme and Zul\'Mashar, scoped filters, and TBC starter-zone exploration.')

-- Reopening a local discovery changes automatic guidance. A manual target
-- still wins and only physical crossings change which zone gets priority.
do
    local previousPosition = GetPlayerMapPosition
    function GetPlayerMapPosition()
        if mapFile == 'Mulgore' then return .42, .163 end
        return 0, 0
    end
    setLocation('Mulgore', 'Mulgore')
    fire('ZONE_CHANGED_NEW_AREA')
    command([[redo "Malaka'jin"]])
    waypointIs('Kalimdor', 167)
    command('redo "Red Rocks"')
    waypointIs('Kalimdor', 234)
    assert(controls.setCurrent('Kalimdor', 167))
    waypointIs('Kalimdor', 167)
    controls.resetCurrent()
    waypointIs('Kalimdor', 234)
    setLocation('StonetalonMountains', 'Stonetalon Mountains')
    fire('ZONE_CHANGED_NEW_AREA')
    waypointIs('Kalimdor', 167)
    setLocation('Mulgore', 'Mulgore')
    fire('ZONE_CHANGED_NEW_AREA')
    waypointIs('Kalimdor', 234)
    command('auto "Red Rocks"')
    waypointIs('Kalimdor', 167)
    command([[auto "Malaka'jin"]])
    GetPlayerMapPosition = previousPosition
end

-- Only Outland exploration is active, so all three expansion checkboxes may be off.
command('continent outland'); command('expansion none')
setLocation('Hellfire', 'Hellfire Peninsula'); fire('ZONE_CHANGED_NEW_AREA')
command('redo "Thrallmar"')
local nextOutland = AzerothRoutesSettings.indices.Expansion01
assert(AzerothRouteData.Expansion01.stops[nextOutland][3] == 'Thrallmar')
assert(tracker:IsShown() and arrow.visible, 'Outland-only exploration activates the HUD')
command('done "Thrallmar"')
assert(tracker:IsShown() and not arrow.visible, 'all selected discoveries complete')

-- Enter Netherstorm from the south. Area 52 is closest, but visiting it
-- between Coruu and Ara saves a return trip across the zone.
do
    local previousPosition = GetPlayerMapPosition
    local x, y = .28, .93
    function GetPlayerMapPosition()
        if mapFile == 'Netherstorm' then return x, y end
        return 0, 0
    end
    local names = {'Area 52', 'Manaforge Ara', 'Manaforge Coruu', 'Forge Camp: Anger'}
    for _, name in ipairs(names) do command('redo "'..name..'"') end
    setLocation('Netherstorm', 'Netherstorm')
    fire('ZONE_CHANGED_NEW_AREA')
    for i = 1, 10 do tick(.02) end
    waypointIs('Expansion01', 65)
    command('next')
    assert(mapFile == 'Netherstorm' and AzerothRoutesSettings.indices.Expansion01 == 65)
    mapFile = 'BladesEdgeMountains'
    fire('WORLD_MAP_UPDATE')
    tick(1.1)
    waypointIs('Expansion01', 65)
    assert(mapFile == 'BladesEdgeMountains', 'browsing must not switch the active route')
    setLocation('Expansion01', 'Twisting Nether')
    fire('ZONE_CHANGED_NEW_AREA')
    waypointIs('Expansion01', 65)
    setLocation('BladesEdgeMountains', "Blade's Edge Mountains")
    fire('ZONE_CHANGED_NEW_AREA')
    waypointIs('Expansion01', 40)
    setLocation('Netherstorm', 'Netherstorm')
    mapFile = 'Netherstorm'
    fire('ZONE_CHANGED_NEW_AREA')
    assert(controls.setCurrent('Expansion01', 40))
    tick(1.1)
    waypointIs('Expansion01', 40)
    controls.resetCurrent()
    waypointIs('Expansion01', 65)
    x, y = .478, .836
    command('auto "Manaforge Coruu"')
    waypointIs('Expansion01', 49)
    command('auto "Area 52"')
    waypointIs('Expansion01', 47)
    command('auto "Manaforge Ara"')
    waypointIs('Expansion01', 40)
    command('auto "Forge Camp: Anger"')
    assert(not arrow.visible, 'the last zone has no forced exit')
    WorldMapFrame:Hide()
    GetPlayerMapPosition = previousPosition
end

-- Localized continent detection while the player is browsing an unrelated map.
command('outland')
setLocation('Dragonblight','Drachenöde')
fire('ZONE_CHANGED_NEW_AREA')
command('')
assert(mapFile == 'Northrend', 'localized zone name still selects the physical continent')
command('continent northrend')
WorldMapFrame:Hide()
setLocation('Dragonblight','Dragonblight')
fire('ZONE_CHANGED_NEW_AREA')
local north = AzerothRouteData.Northrend
local n, rule
for number, stop in ipairs(north.stops) do
    if stop[3] == 'Wyrmrest Temple' then n, rule = number, AzerothRouteCredit.Northrend[number] end
end
assert(rule and rule[2])
for _, criterion in ipairs(children[rule[1]]) do criterionDone[criterion] = criterion ~= rule[2] end
local achievementInfo = GetAchievementInfo
function GetAchievementInfo(id)
    if id == rule[1] then return id, 'Dragonblight', 10, false end
    return achievementInfo(id)
end
fire('CRITERIA_UPDATE'); tick(.3)
assert(tracker:IsShown() and arrow.visible and AzerothRoutesSettings.indices.Northrend == n)
command('next'); assert(mapFile == 'Dragonblight')
criterionDone[rule[2]] = true
fire('MAP_EXPLORATION_UPDATED'); tick(.3)
assert(not arrow.visible)
local function trackerText(text)
    for _, item in ipairs(objects) do
        if item.parent == tracker and item.textValue == text then return true end
    end
end
command('filter all'); command('expansion all')
assert(trackerText('Northrend route complete'))
for _, kind in ipairs({'dungeons', 'raids'}) do
    command('filter '..kind)
    assert(trackerText('Selected objectives complete') and not arrow.visible)
    command('northrend next'); assert(mapFile == 'Northrend')
end
print('Passed Northrend map browsing, localized detection, live navigation, discovery credit and activity filtering.')

-- A previously completed Halls of Stone listing must reappear when the
-- client reports that only Heroic is complete, even with an open map.
do
    local hasNormal = false
    function GetAchievementInfo(id)
        if id == 485 then return id, 'Halls of Stone', 10, hasNormal end
        return achievementInfo(id)
    end
    command('filter dungeons')
    openContinent('Northrend')
    fire('CRITERIA_UPDATE'); tick(.3)
    assert(AzerothRouteProgress.Status('Northrend', 137) == 'partial')
    assert(pinShown('Northrend', 137) and AzerothRouteProgress.Next('Northrend') == 137)
    assert(controls.setCurrent('Northrend', 137))
    hasNormal = true
    fire('ACHIEVEMENT_EARNED', 485); tick(.3)
    assert(AzerothRouteProgress.Status('Northrend', 137) == 'done' and not pinShown('Northrend', 137))
    assert(not controls.getCurrent() and not AzerothRouteProgress.Next('Northrend'))
end

-- Explicitly choosing a stop is independent of ordinary map browsing and the
-- saved tracking mix, even when a transfer to another continent is required.
GetAchievementInfo = achievementInfo
allDone, complete, criterionDone, unavailable = false, {}, {}, {}
command('continent all'); command('expansion all')
command('filter dungeons')
command('northrend 146')
assert(mapFile == 'Dalaran' and floor == 1 and pinShown('Northrend',146))
SetDungeonMapLevel(2); fire('WORLD_MAP_UPDATE')
assert(not pinShown('Northrend',146), 'the street entrance must not appear on the sewer map')
command('northrend 146')
assert(floor == 1 and pinShown('Northrend',146))
local function onlyCurrentPin(key, number)
    assert(pinShown(key, number), 'the current objective must stay visible on '..mapFile)
    for _, pin in ipairs(objects) do
        if pin.point and pin:IsShown() and pin.parent:IsShown() then
            assert(pin.routeKey == key and (pin.point.parent or pin.point[1]) == number,
                'an untracked objective leaked onto '..mapFile)
        end
    end
end
for _, case in ipairs({
    {'exploration', 'Kalimdor', 6}, -- Razor Hill
    {'dungeons', 'Azeroth', 63},    -- Stratholme main gate and its alternate door
    {'raids', 'Azeroth', 359},      -- Molten Core
}) do
    local activity, key, number = unpack(case)
    command('filter '..activity)
    openContinent(key)
    assert(pinShown(key, number) and controls.setCurrent(key, number))
    command('filter none') -- All continent and expansion boxes are still checked.
    onlyCurrentPin(key, number)
    command('next')
    assert(mapFile == AzerothRouteData[key].stops[number][2])
    onlyCurrentPin(key, number)
    controls.resetCurrent()
    assert(not pinShown(key, number), 'reset must remove a current pin from an untracked activity')
end

-- Flying between Outland zones with Kirin'Var Village explicitly selected.
do
    local oldPosition, oldHere, oldZone, oldMap = GetPlayerMapPosition, here, currentZone, mapFile
    function GetPlayerMapPosition()
        if mapFile == 'Netherstorm' then return .27, .93 end
        if mapFile == 'Expansion01' then return .65, .36 end -- Outside every zone rectangle.
        return 0, 0
    end
    setLocation('Netherstorm', 'Netherstorm')
    fire('ZONE_CHANGED_NEW_AREA')
    assert(controls.setCurrent('Expansion01', 66))
    command('next')
    assert(WorldMapFrame:IsShown() and mapFile == 'Netherstorm')
    setLocation('Netherstorm', 'Twisting Nether')
    fire('ZONE_CHANGED_NEW_AREA')
    tracker.scripts.OnUpdate(tracker, .3)
    waypointIs('Expansion01', 66)
    assert(mapFile == 'Netherstorm' and arrow:IsShown() and trackerText('Netherstorm  56.8, 87.2   1675 yd'),
        'the Netherstorm map should keep live guidance in the Twisting Nether')

    mapFile = 'Kalimdor'
    setLocation('Expansion01', 'The Twisting Nether')
    fire('ZONE_CHANGED_NEW_AREA')
    tracker.scripts.OnUpdate(tracker, .3)
    assert(mapFile == 'Kalimdor' and trackerText('Netherstorm  56.8, 87.2'),
        'browsing without coordinates should show the destination without a travel prompt or stale distance')
    mapFile = 'Expansion01'
    fire('WORLD_MAP_UPDATE')
    tracker.scripts.OnUpdate(tracker, .3)
    assert(arrow:IsShown() and trackerText('Netherstorm  56.8, 87.2   891 yd'),
        'live continent coordinates should restore guidance between zones')

    setLocation('Orgrimmar', 'Orgrimmar')
    fire('ZONE_CHANGED_NEW_AREA')
    mapFile = 'Netherstorm'
    fire('WORLD_MAP_UPDATE')
    tracker.scripts.OnUpdate(tracker, .3)
    waypointIs('Expansion01', 66)
    assert(not arrow:IsShown() and trackerText('Travel to Outland'), 'browsing Outland cannot imply physical arrival')
    controls.resetCurrent()
    GetPlayerMapPosition = oldPosition
    setLocation(oldHere, oldZone)
    fire('ZONE_CHANGED_NEW_AREA')
    mapFile = oldMap
end
command('filter none'); command('continent none'); command('expansion none'); command('hide')
assert(controls.setCurrent('Azeroth', 359))
assert(not controls.setCurrent('Kalimdor', 1) and not controls.setCurrent('bad', 2))
assert(controls.getCurrent() == 'Azeroth' and tracker:IsShown() and not arrow:IsShown())
waypointIs('Azeroth', 359)
assert(trackerText('Travel to Eastern Kingdoms'))
local raidFile = AzerothRouteData.Azeroth.stops[359][2]
clickPointer()
assert(mapFile == raidFile and pinShown('Azeroth', 359), 'map includes the manually tracked raid')
tick(2); assert(not arrow:IsShown(), 'viewing the destination map must not imply arrival')
command('kalimdor'); assert(mapFile == 'Kalimdor'); waypointIs('Azeroth', 359)
local currentButton
for _, item in ipairs(objects) do
    if item.textValue == 'Current stop' and item.scripts.OnClick then currentButton = item end
end
assert(currentButton and currentButton:IsShown(), 'remote current can be opened from an empty continent map')
currentButton.scripts.OnClick(currentButton); assert(mapFile == raidFile)
command('next'); assert(mapFile == raidFile)
command('outland next'); assert(mapFile == 'Expansion01', 'explicit continent lookup is still local to its map')
setLocation('EversongWoods', 'Eversong Woods'); WorldMapFrame:Hide()
fire('ZONE_CHANGED_NEW_AREA'); tick(.3)
assert(arrow:IsShown(), 'bearing resumes on the destination continent')
complete[686] = true
fire('ACHIEVEMENT_EARNED', 686); tick(.3)
assert(not controls.getCurrent() and controls.setCurrent('Azeroth', 359))
assert(AzerothRouteProgress.Override('Azeroth',359) == 'redo', 'one-click farming reopens an earned raid')
command('next'); assert(pinShown('Azeroth',359))
controls.resetCurrent()
assert(AzerothRouteProgress.Status('Azeroth',359) == 'done' and not AzerothRouteProgress.Override('Azeroth',359))
assert(not tracker:IsShown() and not AzerothRoutesSettings.filter.raids, 'default empty selection restored')

command('expansion classic'); command('filter dungeons')
local expectedHeading = widgetHeading()
assert(controls.setCurrent('Kalimdor', 2))
controls.resetCurrent()
assert(AzerothRoutesSettings.currentObjective == nil and widgetHeading() == expectedHeading)
assert(AzerothRouteProgress.Status('Kalimdor', 2) ~= 'done', 'reset preserves dungeon progress')
assert(controls.setCurrent('Kalimdor', 2))
controls.setStop('Kalimdor', 2, 'done')
assert(not controls.getCurrent() and widgetHeading() == expectedHeading)
assert(controls.setCurrent('Kalimdor', 2) and AzerothRouteProgress.Override('Kalimdor',2) == 'redo',
    'a manually completed dungeon can be farmed directly')
assert(controls.setCurrent('Expansion01', 17)) -- The Eye, unearned and outside the dungeon filter.
assert(AzerothRouteProgress.Override('Kalimdor',2) == 'done', 'switching away restores the original manual completion')
complete[696] = true
command('next') -- No achievement event delivered yet; the navigation request scans credit.
assert(not controls.getCurrent() and AzerothRouteData.Azeroth.zones[mapFile], 'next immediately returns to the physical continent')

WorldMapFrame:Hide(); setLocation('Dragonblight', 'Dragonblight'); fire('ZONE_CHANGED_NEW_AREA')
command('filter none')
local discovery = north.stops[n]
local x, y = discovery[5] / 100, discovery[6] / 100
function GetPlayerMapPosition() return x, y end
unavailable[rule[1]] = true
fire('CRITERIA_UPDATE'); tick(.3)
assert(AzerothRouteProgress.Status('Northrend', n) == 'unknown' and controls.setCurrent('Northrend', n))
tick(2); assert(controls.getCurrent() == 'Northrend', 'arrival alone cannot finish an unverified area')
unavailable[rule[1]] = nil
command('redo "Wyrmrest Temple"')
tick(2); assert(controls.getCurrent() == 'Northrend', 'first discovery requires game credit')
criterionDone[rule[2]] = true
fire('MAP_EXPLORATION_UPDATED'); tick(.3)
assert(not controls.getCurrent() and AzerothRouteProgress.Override('Northrend', n) == nil)
assert(not controls.setCurrent('Northrend', n), 'a completed exploration area still requires an explicit redo')
command('redo "Wyrmrest Temple"')
x, y = .2, .2
assert(controls.setCurrent('Northrend', n))
tick(2); assert(controls.getCurrent() == 'Northrend', 'historical credit does not finish the revisit')
x, y = discovery[5] / 100, discovery[6] / 100
tick(2)
assert(not controls.getCurrent() and AzerothRouteProgress.Status('Northrend', n) == 'done')
print('Passed current destination, cross-continent travel, reset, repeat encounters and exploration revisits.')

-- From the config browser, farm a previously earned Heroic instance while inside.
controls.resetAll()
setLocation('HellfireRamparts', 'Hellfire Ramparts', 'party', 'Hellfire Ramparts')
fire('PLAYER_ENTERING_WORLD')
complete[647], complete[667] = true, true
controls.refreshBrowserCredit()
assert(AzerothRouteProgress.Status('Expansion01',1) == 'done')
assert(controls.setCurrent('Expansion01',1) and handlers.COMBAT_LOG_EVENT_UNFILTERED)
local function killRampartsBosses()
    for _, npc in ipairs({17308,17536,17537}) do
        fire('COMBAT_LOG_EVENT_UNFILTERED', 1, 'PARTY_KILL', 'player', 'Player', 1,
            ('0xF130%06X000001'):format(npc), 'Boss', 0)
    end
end
killRampartsBosses()
assert(controls.getCurrent() == 'Expansion01', 'a Normal clear cannot finish a Heroic farm')
difficulty = 2
fire('PLAYER_ENTERING_WORLD')
killRampartsBosses()
assert(not controls.getCurrent() and not handlers.COMBAT_LOG_EVENT_UNFILTERED)
assert(not AzerothRouteProgress.Override('Expansion01',1), 'a successful farm resumes native Heroic tracking')
difficulty = 1

-- In both reported cases the character is in Orgrimmar and the destination is on
-- Kalimdor. Opening a different map must preserve both the viewed map and bearing.
WorldMapFrame:Hide()
setLocation('Ogrimmar', 'Orgrimmar')
function GetPlayerMapPosition()
    if mapFile == 'Ogrimmar' then return .35, .70 end
    return 0, 0
end
fire('ZONE_CHANGED_NEW_AREA')
for _, scenario in ipairs({{288, 'ek', 'Azeroth'}, {93, 'kalimdor 93', 'Ashenvale'}}) do
    assert(controls.setCurrent('Kalimdor', scenario[1]))
    command(scenario[2])
    fire('WORLD_MAP_UPDATE')
    tick(1.1)
    tracker.scripts.OnUpdate(tracker, .3)
    assert(arrow:IsShown() and tracker:IsShown(), 'missing arrow while browsing '..scenario[3])
    assert(mapFile == scenario[3], 'navigation changed the viewed map')
end
assert(loginMessages == 1, 'zone, map and instance changes never repeat the login message')

-- Drive the indoor guide through real frame scripts and the route event handler.
-- The WoW map remains open while switching between the two views.
do
    local menu, buildMenu, entries, lootMenu
    -- Stock 3.3.5a restores the map button to POI level minus ten when
    -- changing modes. Simulate children losing their relative levels.
    WORLDMAP_POI_FRAMELEVEL = 100
    WorldMapButton:SetFrameLevel(90)
    local onReset
    function WorldMapFrame_ResetFrameLevels()
        WorldMapButton:SetFrameLevel(90)
        if onReset then onReset() end
    end
    function hooksecurefunc(name, callback)
        assert(name == 'WorldMapFrame_ResetFrameLevels')
        onReset = callback
    end
    function UIDropDownMenu_Initialize(widget, callback)
        if widget.widgetName == 'AzerothRoutesFloorMenu' then menu, buildMenu = widget, callback end
        if widget.widgetName == 'AzerothRoutesLootBossMenu' then lootMenu = widget end
    end
    function SetRaidTargetIconTexture(texture, index) texture.raidIcon = index end
    function methods:SetVertexColor(...) self.tint = {...} end
    function methods:SetTexCoord(...) self.uv = {...} end
    function methods:ClearLines() self.lines, self.colors, self.range = {}, {}, nil end
    function methods:AddDoubleLine(name, range) self:AddLine(name); self.range = range end
    function methods:SetOwner(owner) self.owner = owner end
    function methods:IsOwned(owner) return self.owner == owner end
    function methods:EnableMouse(value) self.mouse = value end
    function methods:Disable() self.disabled = true end
    function methods:Enable() self.disabled = false end
    function methods:GetStringWidth() return #(self.textValue or '') * 6.25 end
    function methods:GetParent() return self.parent end
    function GetItemInfo() end
    function GetItemIcon() end
    function GetItemQualityColor() return 1, 1, 1 end
    local loads, loadData = 0, assert(AzerothRouteLoadLootData)
    function AzerothRouteLoadLootData(...)
        loads = loads + 1
        return loadData(...)
    end
    function LoadAddOn() error("Loot is bundled with AzerothRoutes") end
    function methods:AddLine(s,r,g,b)
        self.lines, self.colors = self.lines or {}, self.colors or {}
        table.insert(self.lines,s)
        self.colors[s] = {r,g,b}
    end
    function UIDropDownMenu_SetWidth(widget, width) widget.menuWidth = width end
    function UIDropDownMenu_SetText(widget, value) widget:SetText(value) end
    function UIDropDownMenu_CreateInfo() return {} end
    function UIDropDownMenu_AddButton(info) entries[#entries+1] = info end
    local function button(label)
        for _, o in ipairs(objects) do
            if o.kind == 'Button' and o.textValue == label and o:IsShown() then return o end
        end
        error('Missing button '..label)
    end
    local function click(b, mouse) b.scripts.OnClick(b, mouse or 'LeftButton') end
    local function checkPortrait(path)
        for _, obj in ipairs(objects) do
            if obj.kind == 'PlayerModel' and obj.parent.parent == GameTooltip then
                local box = obj.parent
                assert(box:IsVisible() and box.cover:IsVisible() and box.icon.textureFile == path)
                return
            end
        end
        error("No portrait on hovered tooltip")
    end
    local function pin(name)
        for _, o in ipairs(objects) do
            if o.kind == 'Button' and o.boss and o.boss[1] == name and o.width == 30 and o:IsShown() then return o end
        end
        error('Missing pin '..name)
    end
    local function checkAccess(p)
        local boss = p.boss
        assert(boss.access and not boss.summon and not (p.quest and p.quest:IsShown()), boss[1])
        local lines = table.concat(GameTooltip.lines, ' ')
        local _, last = lines:find(boss[2], 1, true)
        assert(last and not lines:find(boss[2], last+1, true), 'expected one access hint for '..boss[1])
        return lines
    end
    local function kill(id)
        fire('COMBAT_LOG_EVENT_UNFILTERED', 1, 'PARTY_KILL', 'player', 'player', 1,
             ('0xF130%06X000001'):format(id), 'Boss', 0)
    end
    local guide = AzerothRouteInstances
    assert(not controls.getInternalMaps())
    local function outdoorPin(key, number)
        for _, p in ipairs(objects) do
            if p.routeKey == key and p.point == AzerothRouteData[key].stops[number] and p:IsVisible() then return p end
        end
        error("Missing outdoor pin "..key.." "..number)
    end
    -- The unfinished Temple pin used to sit under the Continent button
    -- when opening Silithus. Keep the destination and exact dot untouched.
    do
        local filter, expansions = controls.getFilter(), controls.getExpansions()
        local continents = controls.getContinents()
        local previousCredit, previousCriteria = complete, criterionDone
        complete, criterionDone = {}, {}
        command('filter raids')
        controls.setStop('Kalimdor', 287, 'done')
        command('kalimdor')
        click(outdoorPin('Kalimdor',288))
        assert(mapFile == 'Silithus' and not pinShown('Kalimdor',287))
        local temple = outdoorPin('Kalimdor',288)
        local canvas, toolbar = temple.parent, button('Continent').parent
        local x, y = .153 * canvas:GetWidth(), .978 * canvas:GetHeight()
        local function clearOfControls(p)
            local _, _, _, px, py = unpack(p.lastAnchor)
            local margin = toolbar:GetHeight() + toolbar.lastAnchor[5]
            assert(-py + p:GetHeight()/2 < canvas:GetHeight() - margin, p.point[3]..' under toolbar')
            assert(-py >= p:GetHeight()/2 and px >= p:GetWidth()/2 and px+p:GetWidth()/2 <= canvas:GetWidth())
        end
        clearOfControls(temple)
        local dot
        for _, obj in ipairs(objects) do
            if obj.parent == canvas and obj.layer == 'ARTWORK' and obj:IsVisible()
                and math.abs(obj.lastAnchor[4] + 2 - x) < .01 and math.abs(2 - obj.lastAnchor[5] - y) < .01 then
                dot = obj
            end
        end
        assert(dot and temple.previewID == 531)
        click(temple, 'MiddleButton')
        assert(AzerothRouteInstanceMap:Previewing())
        click(button('World map'))
        assert(mapFile == 'Silithus' and outdoorPin('Kalimdor',288):IsVisible())
        controls.setStop('Kalimdor', 287, 'auto')
        command('filter all')
        command('expansion all')
        command('continent all')
        -- Include every tracked instance and alternate door with its
        -- neighboring exploration labels visible, even on smaller maps.
        for _, size in ipairs({{1002,668},{960,640},{668,445}}) do
            canvas:SetWidth(size[1]); canvas:SetHeight(size[2])
            local count = 0
            for key, route in pairs(AzerothRouteData) do
                for index, point in ipairs(route.stops) do
                    if point[4] == 'portal' or point[4] == 'raid' or point[4] == 'alternate' then
                        SetMapByID(route.zones[point[2]][2])
                        SetDungeonMapLevel(point.floor or 0)
                        fire('WORLD_MAP_UPDATE')
                        local marker = outdoorPin(key,index)
                        assert(not marker.continent and marker.clicks[3] == 'MiddleButtonUp', point[3])
                        clearOfControls(marker)
                        for _, other in ipairs(objects) do
                            if other.point and other ~= marker and other:IsVisible() then
                                local dx = math.abs(marker.lastAnchor[4] - other.lastAnchor[4])
                                local dy = math.abs(marker.lastAnchor[5] - other.lastAnchor[5])
                                assert(dx >= (marker:GetWidth()+other:GetWidth())/2 or dy >= marker:GetHeight(),
                                    point[3]..' overlaps '..other.point[3])
                            end
                        end
                        count = count + 1
                    end
                end
            end
            assert(count == 87)
        end
        canvas:SetWidth(1002); canvas:SetHeight(668)
        complete, criterionDone = previousCredit, previousCriteria
        controls.setContinents(continents)
        controls.setExpansions(expansions)
        controls.setFilter(filter)
        command('kalimdor 93')
        waypointIs('Kalimdor',93)
    end
    -- The screenshot shows Blackfathom Deeps on the Ashenvale zone map.
    -- Opening it from outside must not start a visit or move the tracker.
    do
        local view = AzerothRouteInstanceMap
        local floors = AzerothRouteInteriors[48].floors
        assert(not rawget(floors[1], 'bosses') and not rawget(floors[2], 'bosses'))
        local original = AzerothRouteLoadIndoorPaths
        function AzerothRouteLoadIndoorPaths() error('preview must not build a walking graph') end
        local p = outdoorPin('Kalimdor',93)
        assert(p.clicks[3] == 'MiddleButtonUp')
        GameTooltip:ClearLines()
        p.scripts.OnEnter(p)
        assert(table.concat(GameTooltip.lines):find('Middle%-click to preview'))
        local before = AzerothRoutesSettings.currentObjective
        click(p,'MiddleButton')
        assert(view:Previewing() and menu.parent:IsVisible() and menu.textValue == 'The pools')
        assert(menu.lastAnchor[1] == 'TOPRIGHT' and menu.menuWidth == 116)
        assert(not guide:Active() and not handlers.COMBAT_LOG_EVENT_UNFILTERED and not handlers.MINIMAP_PING)
        local first = pin('Ghamoo-ra')
        local weak = setmetatable({first.boss}, {__mode = 'v'})
        assert(rawget(floors[1], 'bosses') and not rawget(floors[2], 'bosses'))
        assert(not first.parent.scripts.OnUpdate)
        first.scripts.OnEnter(first)
        checkPortrait([[Interface\Icons\Ability_Hunter_Pet_Turtle]])
        local tip = table.concat(GameTooltip.lines)
        assert(tip:find('Health') and not tip:find('Left%-click to route') and not GameTooltip.range)
        click(first)
        click(first.parent)
        entries = {}
        buildMenu()
        assert(#entries == 2)
        entries[2].func()
        assert(not menu.textValue:find('pools') and pin('Lorgus Jett'):IsVisible())
        weak[2] = pin('Lorgus Jett').boss
        fire('WORLD_MAP_UPDATE')
        assert(not p:IsVisible() and view:Previewing() and menu.parent:IsVisible())
        click(first.parent, 'RightButton')
        assert(view:Previewing() and menu.textValue == 'The pools' and pin('Ghamoo-ra'):IsVisible())
        click(first.parent, 'RightButton')
        assert(not view:Previewing() and p:IsVisible() and mapFile == 'Ashenvale')
        collectgarbage('collect')
        assert(not next(weak), 'preview pins must release encounters on return to the world map')
        assert(not controls.getInternalMaps() and not AzerothRoutesSettings.instanceRun and loads == 0)
        assert(AzerothRoutesSettings.currentObjective == before)
        waypointIs('Kalimdor',93)
        command('kalimdor')
        click(outdoorPin('Kalimdor',93),'MiddleButton')
        assert(view:Previewing() and mapFile == 'Kalimdor')
        click(button('World map'))
        assert(not view:Previewing() and mapFile == 'Kalimdor')
        click(outdoorPin('Kalimdor',93),'MiddleButton')
        assert(view:Previewing())
        WorldMapFrame:Hide()
        WorldMapFrame.scripts.OnHide(WorldMapFrame)
        assert(not view:Previewing())
        assert(not rawget(floors[1], 'bosses') and not rawget(floors[2], 'bosses'))
        AzerothRouteLoadIndoorPaths = original
        ShowUIPanel(WorldMapFrame)
        assert(not menu.parent:IsShown() and outdoorPin('Kalimdor',93))
    end
    local speed, pingX, pingY = 0, .1, .2
    Minimap = object('Minimap')
    function Minimap:GetPingPosition() return pingX, pingY end
    function Minimap:GetZoom() return 0 end
    function GetCVar(k) return ({rotateMinimap='0', minimapInsideZoom='0', minimapZoom='1'})[k] end
    function GetUnitSpeed() return speed end
    WorldMapFrame:Hide()
    controls.setInternalMaps(true)
    local outdoor = widgetHeading()
    setLocation('Ragefire', 'Ragefire Chasm', 'party', 'Ragefire Chasm')
    fire('PLAYER_ENTERING_WORLD')
    pointerIs('Taragaman')
    assert(tracker:IsShown() and arrow:IsShown() and handlers.COMBAT_LOG_EVENT_UNFILTERED)
    assert(not handlers.WORLD_MAP_UPDATE and not handlers.PLAYER_LOGIN.scripts.OnUpdate)
    ShowUIPanel(WorldMapFrame)
    local panel = menu.parent
    assert(panel:IsShown() and not menu:IsShown())
    local single
    for _, o in ipairs(objects) do
        if o.parent == panel and o.textValue == 'Main Floor' then single = o end
    end
    assert(single and single.kind == 'Font' and single:IsShown())
    assert(single.lastAnchor[4] >= 840 and single.lastAnchor[5] >= -10)
    local switch = button('World map')
    local plan = pin('Oggleflint').parent
    local caption
    for _, o in ipairs(objects) do
        if o.parent == panel and o.textValue == 'Ragefire Chasm' then caption = o end
    end
    assert(caption and caption.template == 'GameFontNormalLarge' and caption.lastAnchor[2] == panel)
    assert(caption:GetHeight() - caption.lastAnchor[5] <= -plan.lastAnchor[5], 'title crosses the plan')
    assert(plan.clicks[1] == 'LeftButtonUp' and plan.clicks[2] == 'RightButtonUp')
    local scaleBar
    for _, o in ipairs(objects) do
        if o.parent == plan then
            assert(o.textureFile ~= [[Interface\AddOns\AzerothRoutes\Compass]] and o.textValue ~= 'N',
                'the instance map should leave the upper-right corner free')
        elseif o.parent and o.parent.parent == plan and o.kind == 'Font' and (o.textValue or ''):match('^%d+ yd$') then
            scaleBar = o.parent
        end
    end
    assert(scaleBar and scaleBar:IsShown(), 'Ragefire Chasm should still show its yard scale')
    local function checkLayers()
        assert(panel:GetFrameLevel() > WORLDMAP_POI_FRAMELEVEL and panel:GetFrameLevel() < 120,
            'leave space for map controls above the panel on legacy clients')
        assert(switch:GetFrameLevel() > panel:GetFrameLevel())
        for _, o in ipairs(objects) do
            if (o.parent == panel or o.parent == plan) and (o.kind == 'Button' or o.kind == 'Frame') and o:IsShown() then
                assert(o:GetFrameLevel() > o.parent:GetFrameLevel() and o:GetFrameLevel() < 128,
                    'covered map child: '..(o.textValue or (o.boss and o.boss[1]) or o.kind))
            end
        end
    end
    local terrain, backdrop
    local function checkRagefire(done)
        checkLayers()
        local art, counter, objective, rowCount, pinCount, dotCount = false, false, false, 0, 0, 0
        for _, o in ipairs(objects) do
            if o:IsShown() and o.parent == panel then
                if o.textureFile == [[Interface\AddOns\AzerothRoutes\Interiors\389-1.tga]] then
                    terrain = o
                    art = o.allPoints == plan and o.layer == 'ARTWORK'
                elseif o.textureFile == [[Interface\AddOns\AzerothRoutes\SceneEmber]] then
                    backdrop = o
                elseif o.kind == 'Font' and o.lastAnchor and o.lastAnchor[1] == 'CENTER' and o.lastAnchor[3] == 'TOP' then
                    objective = o.textValue == (guide:Entrance() and 'Entrance' or guide.boss and guide.boss[1] or '')
                elseif o.boss then
                    rowCount = rowCount + 1
                elseif o.textValue == ('%d / 4 defeated'):format(done) then
                    counter = true
                end
            elseif o:IsShown() and o.parent == plan then
                if o.boss then pinCount = pinCount + 1
                elseif o.layer == 'ARTWORK' then dotCount = dotCount + 1 end
            end
        end
        assert(backdrop and backdrop.layer == "BORDER" and backdrop.allPoints == plan)
        assert(plan.width == 990 and plan.height == 580)
        assert(objective, 'the center label must show the current name only')
        assert(art and counter and rowCount == 0 and pinCount == 5 and button('Reset run'))
        assert(button('Reset run').disabled == (done > 0))
        if guide.boss then assert(dotCount > 0, 'no route for '..guide.boss[1])
        else assert(guide:Entrance() and trackerText('Entrance')) end
    end
    local function outside()
        setLocation('Ogrimmar', 'Orgrimmar')
        fire('PLAYER_ENTERING_WORLD')
        assert(not guide:Active() and not AzerothRoutesSettings.instanceRun)
    end
    local function newRagefireVisit()
        outside()
        setLocation('Ragefire', 'Ragefire Chasm', 'party', 'Ragefire Chasm')
        fire('PLAYER_ENTERING_WORLD')
        checkRagefire(0)
        pointerIs('Taragaman')
    end
    checkRagefire(0)
    local portal, focus, legend, gate
    for _, obj in ipairs(objects) do
        if obj.parent == plan and obj.kind == 'Button' and obj.index == 0 then portal = obj end
        if obj.parent == panel and obj.textValue == 'Taragaman the Hungerer' then focus = obj end
        if obj.parent == panel and obj.textValue == 'Entrance' and obj.kind == 'Font' then legend = obj end
        if obj.parent == panel and obj.textureFile == [[Interface\AddOns\AzerothRoutes\Entrance]] then gate = obj end
    end
    assert(focus and focus.kind == 'Font' and focus.template == 'GameFontNormalLarge')
    assert(not focus.scripts.OnClick and portal and portal:IsShown())
    assert(legend and gate and gate.lastAnchor[4] > 395 and legend.lastAnchor[4] > gate.lastAnchor[4])
    portal.scripts.OnEnter(portal)
    assert(#GameTooltip.lines == 1 and GameTooltip.lines[1] == 'Entrance 0yd')
    click(portal)
    assert(guide:Entrance() and trackerText("Entrance") and portal.selected:IsShown() and focus.textValue == "Entrance")
    click(button('Reset run'))
    pointerIs('Taragaman')
    local summon = pin('Zelemar the Wrathful')
    assert(summon.quest and summon.quest:IsShown() and summon.quest.textValue == '!')
    summon.scripts.OnEnter(summon)
    local questColor = GameTooltip.colors[summon.boss.summon]
    assert(questColor[3] == 1 and questColor[1] > questColor[2], 'violet quest instructions')
    click(summon)
    pointerIs('Zelemar')
    assert(not guide:Entrance() and not portal.selected:IsShown())
    -- Choosing a later boss works mid-run. Only combat events mark defeats.
    local tara, oggle = pin('Taragaman the Hungerer'), pin('Oggleflint')
    assert(not tara.number and tara.icon.raidIcon == 8 and tara.icon.tint[2] < .2)
    assert(oggle.icon.raidIcon == 8 and oggle.icon.tint[2] == 1)
    tara.scripts.OnEnter(tara)
    checkPortrait([[Interface\Icons\Spell_Shadow_SummonFelGuard]])
    assert(GameTooltip.lines[2]:find('achievement'))
    local lines = table.concat(GameTooltip.lines, ' ')
    assert(lines:find('Health  1%.9k') and not lines:find('Mana') and not lines:find(tara.boss[2],1,true))
    assert(not lines:find('~') and not lines:find('Estimated') and GameTooltip.range == guide:Distance(1,2)..'yd')
    assert(lines:find('Right%-click') and #tara.clicks == 2 and tara.clicks[2] == 'RightButtonUp')
    assert(loads == 0 and AzerothRouteLoot, 'a hover must use the availability index alone')
    oggle.scripts.OnEnter(oggle)
    assert(table.concat(GameTooltip.lines):find('Optional'))
    local disabled = GameTooltip.lines[#GameTooltip.lines]
    local color = GameTooltip.colors[disabled]
    assert(disabled:find('Right%-click disabled') and color[1] == 1 and color[2] < .5)
    assert(#oggle.clicks == 1 and oggle.clicks[1] == 'LeftButtonUp')
    click(oggle, 'RightButton')
    assert(loads == 0 and guide.boss == summon.boss, 'no action for a boss without qualifying loot')
    click(tara)
    pointerIs('Taragaman')
    assert(tara.selected:IsShown() and not oggle.selected:IsShown())
    checkRagefire(0)
    click(tara, 'RightButton')
    assert(loads == 1 and AzerothRouteLoot)
    local loot
    for _, obj in ipairs(objects) do
        if obj.item == 14148 then loot = obj.parent end
    end
    assert(loot and loot:IsVisible() and loot.parent == WorldMapFrame and loot.movable and loot.clamped)
    assert(panel:IsVisible(), 'right-clicking a boss must not go back')
    click(plan, 'RightButton')
    panel.scripts.OnHide(panel)
    assert(not panel:IsShown() and loot:IsShown() and switch.textValue == 'Instance map')
    assert(guide.boss == tara.boss and guide:Active() and WorldMapFrame:IsShown())
    SetMapZoom(2)
    WorldMapFrame_ResetFrameLevels()
    assert(loot:IsVisible() and loot:GetFrameLevel() > WorldMapButton:GetFrameLevel(), 'world map hid the loot')
    WorldMapFrame:Hide()
    UIParent:Hide()
    WorldMapFrame.blockWorldMapUpdate = true
    ShowUIPanel(WorldMapFrame)
    WorldMapFrame.blockWorldMapUpdate = nil
    assert(loot:IsVisible() and not panel:IsShown(), 'fullscreen resize lost the loot or switched views')
    click(switch)
    assert(loot:IsVisible() and panel:IsShown())
    WorldMapFrame:Hide()
    WorldMapFrame.scripts.OnHide(WorldMapFrame)
    UIParent:Show()
    assert(not loot:IsShown(), 'closing the whole map should dismiss loot')
    ShowUIPanel(WorldMapFrame)
    assert(not loot:IsShown(), 'a new map session must not reopen old loot')
    checkRagefire(0)
    pointerIs('Taragaman')
    assert(not guide:Done(tara.boss) and guide:Origin().index == 0)
    tara.scripts.OnEnter(tara)
    assert(table.concat(GameTooltip.lines):find('Left%-click to route'))
    kill(11520)
    checkRagefire(1)
    pointerIs('Entrance')
    assert(portal.selected:IsShown() and focus.textValue == 'Entrance')
    assert(guide:Origin().index == 0 and tara.icon.raidIcon == 7 and tara.icon.width >= 36)
    assert(GameTooltip:IsOwned(tara) and GameTooltip:IsShown() and not table.concat(GameTooltip.lines):find('Left%-click to route'),
        'a kill must refresh the hovered boss without moving the cursor')
    assert(not table.concat(GameTooltip.lines):find('Defeated') and not table.concat(GameTooltip.lines):find('reopen'))
    click(tara, 'RightButton')
    assert(loads == 2 and loot:IsShown(), 'reopening loot after closing the map loads the selected boss again')
    click(button('Reset run'))
    assert(guide:Entrance() and loot:IsShown(), 'disabled reset must leave the destination and loot alone')
    click(tara)
    assert(not loot:IsShown())
    assert(tara.icon.raidIcon == 7 and guide:Done(tara.boss))
    checkRagefire(1)
    pointerIs('Entrance')
    click(oggle)
    pointerIs('Oggleflint')
    kill(11517)
    checkRagefire(2)
    pointerIs('Entrance')
    assert(guide:Origin().index == 0 and oggle.icon.raidIcon == 7)
    click(button('Reset run'))
    checkRagefire(2)
    newRagefireVisit()
    click(switch)
    assert(not panel:IsShown() and WorldMapFrame:IsShown() and switch.textValue == 'Instance map')
    click(switch)
    assert(panel:IsShown())
    click(switch)
    WorldMapFrame:Hide()
    clickPointer()
    assert(panel:IsShown() and switch.textValue == 'World map')
    checkRagefire(0)
    local b = pin('Jergosh the Invoker')
    b.scripts.OnEnter(b)
    assert(GameTooltip:IsShown())
    assert(table.concat(GameTooltip.lines):find('Mana  1%.7k'))
    b.scripts.OnLeave(b)
    assert(not GameTooltip:IsShown())
    click(b)
    pointerIs('Jergosh')
    click(b, 'RightButton')
    assert(not guide:Done(b.boss))
    GameTooltip:ClearLines()
    tracker.scripts.OnEnter(tracker)
    local detail = table.concat(GameTooltip.lines)
    checkPortrait([[Interface\AddOns\AzerothRoutes\Jergosh]])
    assert(detail:find('Jergosh') and detail:find('Mana  1%.7k') and not detail:find(b.boss[2],1,true))
    assert(not detail:find('~') and not detail:find('estimate'))
    tracker.scripts.OnLeave(tracker)
    kill(11518)
    assert(guide:Done(b.boss))
    pointerIs('Taragaman')
    checkRagefire(1)
    newRagefireVisit()
    assert(plan == b.parent)
    local player
    for _, o in ipairs(objects) do
        if o.parent and o.parent.parent == plan and o.kind == 'Texture' and
           o.textureFile and type(o.textureFile) == 'string' and o.textureFile:find('Pointer') then
            player = o.parent
        end
    end
    assert(player and player:IsShown() and guide:Automatic() and handlers.MINIMAP_PING)
    -- Simulate opening the map right against the wall near Oggleflint.
    -- The short bearing should replace every cyan dot from the old loop.
    do
        click(pin('Oggleflint'))
        local position, view = AzerothRouteIndoorPosition, AzerothRouteInstanceMap
        local get, trail = position.Get, position.Trail
        local f, b = guide.map.floors[1], guide.boss
        position.Get = function() return f.west-b[3]*f.size-12, f.north-b[4]*f.size-12, 1 end
        position.Trail = function() end
        AzerothRouteIndoorRouting.Clear()
        view:Refresh()
        local count, hint = 0, false
        for _, o in ipairs(objects) do
            if o.parent == plan and o.layer == 'ARTWORK' and o:IsShown() then
                assert(o.tint[1] == 1 and o.tint[2] == .75)
                count = count + 1
            elseif o.parent == panel and o.textValue == 'Check level. Walkways overlap here.' then
                hint = true
            end
        end
        assert(hint and count > 0 and count <= 3 and guide:Distance(1,1) == 17)
        position.Get, position.Trail = get, trail
        AzerothRouteIndoorRouting.Clear()
        view:Refresh()
    end
    for _, o in ipairs(objects) do
        if o.parent == panel or o.parent == plan then o.level = 1 end
    end
    WorldMapFrame_ResetFrameLevels()
    checkRagefire(0)
    assert(player:GetFrameLevel() > pin('Oggleflint'):GetFrameLevel())
    for _, scale in ipairs({.573, 1}) do
        WorldMapButton:SetWidth(1002 * scale)
        WorldMapButton:SetHeight(668 * scale)
        WorldMapButton.scripts.OnSizeChanged(WorldMapButton)
        assert(math.abs(panel.scale - scale) < .001)
        checkRagefire(0)
    end
    local priorX = player.lastAnchor[4]
    speed, pingX = 7, pingX - .7 / 300
    local sampler = handlers.MINIMAP_PING
    sampler.scripts.OnUpdate(sampler, .1)
    plan.scripts.OnUpdate(plan, .2)
    local firstDot
    for _, o in ipairs(objects) do
        if o.parent == plan and o.layer == 'ARTWORK' and o:IsShown() then firstDot = o; break end
    end
    assert(firstDot and math.abs(firstDot.lastAnchor[4] - player.lastAnchor[4]) < .01,
        'route should follow the player marker')
    speed = 0
    assert(player.lastAnchor[4] > priorX and tracker:IsShown(), 'passive movement drives the map arrow')
    click(plan)
    assert(guide:Origin().index == 0 and not trackerText('Floor 1  •  From checkpoint'))
    -- Walk the estimate off the floor, then correct it without selecting
    -- a new boss or granting credit. A plain click still does nothing.
    do
        local cursor, shift = GetCursorPosition, IsShiftKeyDown
        local left, top, scale = plan.GetLeft, plan.GetTop, plan.GetEffectiveScale
        speed = 7
        for i = 1,100 do
            pingX = pingX - .7/300
            sampler.scripts.OnUpdate(sampler, .1)
        end
        speed = 0
        plan.scripts.OnUpdate(plan, .2)
        tracker.scripts.OnUpdate(tracker, .3)
        assert(not player:IsShown() and not arrow:IsShown() and not firstDot:IsShown())
        assert(not guide:Direction() and not guide:Distance(1,2) and trackerText(guide:CorrectionHint()))
        assert(guide:CorrectionHint() == 'Locating your position...')
        function plan:GetLeft() return 0 end
        function plan:GetTop() return 580 end
        function plan:GetEffectiveScale() return 1 end
        function IsShiftKeyDown() return true end
        local art, cx, cy = AzerothRouteFloorArt[389][1], .01, .01
        function GetCursorPosition() return art[1]+art[3]*cx, 580-art[2]-art[3]*cy end
        click(plan)
        assert(guide:Origin().index == 0, "ignored empty space beyond walkable terrain")
        cx,cy = .6759,.2053
        click(plan)
        plan.scripts.OnUpdate(plan, .2)
        tracker.scripts.OnUpdate(tracker, .3)
        assert(math.abs(guide:Origin().x-cx) < .001 and player:IsShown() and arrow:IsShown())
        assert(guide:Distance(1,2) and guide:Direction())
        checkRagefire(0)
        GetCursorPosition, IsShiftKeyDown = cursor, shift
        plan.GetLeft, plan.GetTop, plan.GetEffectiveScale = left, top, scale
    end
    kill(guide.boss[5][1])
    pointerIs('Taragaman')
    checkRagefire(1)
    -- Finish the four non-quest bosses with no click on the portal.
    for index, id in ipairs({11518, 11519, 11520}) do
        kill(id)
        checkRagefire(index + 1)
    end
    assert(guide:Entrance() and focus.textValue == 'Entrance' and portal.selected:IsShown())
    click(switch)
    panel.scripts.OnHide(panel)
    assert(terrain.textureFile == nil and backdrop.textureFile == nil)
    click(switch)
    checkRagefire(4)
    WorldMapFrame:Hide()
    panel.scripts.OnHide(panel)
    ShowUIPanel(WorldMapFrame)
    checkRagefire(4)
    assert(guide:Entrance() and trackerText("Entrance"), 'return after clearing')
    click(button('Reset run'))
    checkRagefire(4)
    newRagefireVisit()
    assert(guide:Origin().index == 0)
    -- A second area event for this visit must not restart a running fix.
    local before = AzerothRoutesSettings.instanceRun.indoor
    fire('ZONE_CHANGED_NEW_AREA')
    assert(before == AzerothRoutesSettings.instanceRun.indoor and player:IsShown() and arrow:IsShown())
    kill(11518)
    guide:Target(1, 1)
    command('hide'); assert(not tracker:IsShown())
    command('show'); assert(tracker:IsShown())
    local previousVisit = setmetatable({guide.boss, guide.map.floors[1].bosses,
        AzerothRouteIndoorFloors.Rows(389, 1)}, {__mode = 'v'})
    controls.setInternalMaps(false)
    assert(not switch:IsShown() and not panel:IsShown() and not tracker:IsShown())
    assert(not handlers.COMBAT_LOG_EVENT_UNFILTERED and not handlers.MINIMAP_PING and not sampler.scripts.OnUpdate)
    collectgarbage('collect')
    assert(not next(previousVisit), 'disabling maps kept the active encounter or terrain in memory')
    controls.setInternalMaps(true)
    assert(panel:IsShown() and tracker:IsShown() and handlers.MINIMAP_PING)
    assert(guide:Locating() and trackerText('Locating your position...') and not player:IsShown()
        and not arrow:IsShown() and not firstDot:IsShown() and not guide:Distance(1,1))
    assert(guide:Done(pin('Jergosh the Invoker').boss) and guide.targetIndex == 1, 're-enable lost visit progress')
    do
        -- A summon across a loading screen can start anywhere in the instance.
        -- The motion module consumes the acceptance exactly once.
        outside()
        local consume = AzerothRouteIndoorMotion.ConsumeArrival
        local accepted = true
        function AzerothRouteIndoorMotion.ConsumeArrival()
            local result = accepted
            accepted = false
            return result
        end
        setLocation('Ragefire', 'Ragefire Chasm', 'party', 'Ragefire Chasm')
        fire('PLAYER_ENTERING_WORLD')
        AzerothRouteIndoorMotion.ConsumeArrival = consume
        assert(not accepted and guide:Locating() and not player:IsShown() and not arrow:IsShown())
        assert(not guide:Distance(1,2) and trackerText('Locating your position...'))
        fire('ZONE_CHANGED_NEW_AREA')
        assert(guide:Locating() and pin('Taragaman the Hungerer'):IsVisible())
        newRagefireVisit()
    end
    previousVisit[1] = guide.boss
    previousVisit[2] = AzerothRouteIndoorFloors.Rows(389, 1)
    -- Non-pilot maps retain the existing scaled checkpoint click.
    setLocation('ShadowfangKeep', 'Shadowfang Keep', 'party', 'Shadowfang Keep')
    fire('PLAYER_ENTERING_WORLD')
    assert(not guide:Automatic() and guide:Locating() and not player:IsShown() and handlers.MINIMAP_PING)
    collectgarbage('collect')
    assert(not next(previousVisit), 'a direct instance change must release the old visit')
    function GetCursorPosition()
        local art = AzerothRouteFloorArt[33][1]
        return 2 * (40 + art[1] + art[3]*.25), 2 * (650 - art[2] - art[3]*.5)
    end
    function plan:GetLeft() return 40 end
    function plan:GetTop() return 650 end
    function plan:GetEffectiveScale() return 2 end
    click(plan)
    assert(math.abs(guide:Origin().x-.25)<.001 and math.abs(guide:Origin().y-.5)<.001)
    local _, label = guide:Direction()
    assert(label:match('^Prison and courtyard    %d+yd$') and trackerText(label))
    -- Black Temple (#8). With Outland on the stock map, a teleport gives
    -- us a new room but no X/Y or continuous walk from Karabor Sewers.
    do
        local oldRoom, oldCursor, oldMap = GetMinimapZoneText, GetCursorPosition, mapFile
        outside()
        local room = 'Karabor Sewers'
        function GetMinimapZoneText() return room end
        setLocation('Expansion01', 'Black Temple', 'raid', 'Black Temple')
        SetMapZoom(3)
        fire('PLAYER_ENTERING_WORLD')
        local function dotsVisible()
            for _, o in ipairs(objects) do
                if o.parent == plan and o.layer == 'ARTWORK' and o:IsVisible() then return true end
            end
        end
        local function update()
            sampler.scripts.OnUpdate(sampler, .1)
            plan.scripts.OnUpdate(plan, .2)
            tracker.scripts.OnUpdate(tracker, .3)
        end
        local function teleport(name, fi, target)
            room = name
            for _ = 1, 10 do update() end
            local here, x, y = guide:PlayerPosition()
            assert(here == fi and guide.floor == fi and menu.textValue == name, 'lost player floor in '..name)
            assert(not x and not y and not player:IsShown() and not dotsVisible(), 'stale route in '..name)
            assert(guide.targetFloor == target and not guide:Distance(target, 1))
            local bearing, detail = guide:Direction()
            assert(not bearing and not arrow:IsShown(), 'stale bearing in '..name)
            assert(trackerText(detail) and not detail:find('%d+yd'), 'stale tracker distance in '..name)
            assert(detail == 'Locating your position...', 'missing tracker recovery status')
            for _, o in ipairs(objects) do
                if o.parent == panel and o.textValue == detail and o:IsVisible() then return end
            end
            error('missing position recovery status on map')
        end
        local function checkpoint(fi, x, y)
            local art = AzerothRouteFloorArt[564][fi]
            function GetCursorPosition()
                return 2 * (40 + art[1] + art[3]*x), 2 * (650 - art[2] - art[3]*y)
            end
            click(plan)
            update()
            local here, px, py = guide:PlayerPosition()
            assert(here == fi and math.abs(px-x) < .001 and math.abs(py-y) < .001)
            assert(player:IsShown() and dotsVisible(), 'checkpoint failed to restore dots')
        end
        guide:Target(6, 1)
        assert(mapFile == 'Expansion01' and guide.floor == 1 and player:IsShown() and dotsVisible())
        teleport('Halls of Anguish', 5, 6)
        pointerIs('Mother Shahraz')
        entries = {}
        buildMenu()
        entries[1].func()
        update()
        assert(guide.floor == 1 and guide:PlayerPosition() == 5 and not player:IsShown())
        click(button('Follow player'))
        assert(guide.floor == 5 and not dotsVisible())
        checkpoint(5, .5641, .2366)
        guide:Target(8, 1)
        teleport('Chamber of Command', 7, 8)
        teleport('Temple Summit', 8, 8)
        pointerIs('Illidan Stormrage')
        assert(pin('Illidan Stormrage'):IsVisible())
        checkpoint(8, .6792, .4373)
        assert(guide:Distance(8, 1) and guide:Direction() and arrow:IsShown())
        GetMinimapZoneText, GetCursorPosition, mapFile = oldRoom, oldCursor, oldMap
    end
    -- The basement route is easy to miss while standing above Jandice.
    -- Show the same action on the skull and the tracker after selection.
    do
        outside()
        setLocation('Scholomance', 'Scholomance', 'party', 'Scholomance')
        fire('PLAYER_ENTERING_WORLD')
        local jandice = pin('Jandice Barov')
        jandice.scripts.OnEnter(jandice)
        local tip = checkAccess(jandice)
        assert(tip:find('side stairs') and tip:find('Viewing Room') and tip:find('Left%-click to route'))
        jandice.scripts.OnLeave(jandice)
        click(jandice)
        pointerIs('Jandice')
        tracker.scripts.OnEnter(tracker)
        assert(checkAccess(jandice):find('Jandice Barov'))
        tracker.scripts.OnLeave(tracker)
        -- The purple rug and the basement share one plan. The recent
        -- approach matters even with the map closed until the last step.
        local position, routing = AzerothRouteIndoorPosition, AzerothRouteIndoorRouting
        local get, trail = position.Get, position.Trail
        local f, b = guide.map.floors[1], guide.boss
        local w, n = f.west-b[3]*f.size, f.north-b[4]*f.size
        local dx, dy = 0, 7
        position.Get = function() return w-dx, n-dy, 1 end
        position.Trail = function() return {floor=1, {w-27,n-5}, {w-17,n-6}, {w-9,n-7}} end
        routing.Clear()
        local arrow, message = guide:Direction()
        assert(arrow and message:find('Boss below') and guide:Distance(1,3) > 300, message)
        AzerothRouteInstanceMap:Refresh()
        local dots, hint = 0, false
        for _, o in ipairs(objects) do
            if o.parent == plan and o.layer == 'ARTWORK' and o:IsShown() then
                assert(o.tint[1] < .5, 'lost the cyan path upstairs')
                dots = dots + 1
            elseif o.parent == panel and o.textValue == 'Boss below. Follow the cyan dots.' then
                hint = true
            end
        end
        assert(hint and dots > 30)
        dy = 0
        assert(guide:Direction() and guide:Distance(1,3) > 300, 'arrow disappeared directly over Jandice')
        -- The basement approach from the other side must still end at the skull.
        routing.Clear()
        position.Trail = function() return {floor=1, {w+22,n+7}, {w+10,n}, {w-3,n}} end
        assert(not guide:Direction() and guide:Distance(1,3) == 0)
        -- Head upstairs from the lower study. The longer instruction
        -- can wrap inside its own footer space without covering the controls.
        position.Trail = trail
        local room = guide.map.floors[4]
        local boss = room.bosses[1]
        position.Get = function() return room.west-boss[3]*room.size, room.north-boss[4]*room.size, 4 end
        guide:Target(3, 1)
        local hint
        for _, o in ipairs(objects) do
            if o.parent == panel and o.textValue == "Continue to Headmaster's Study • upper" then hint = o end
        end
        assert(hint and hint:IsVisible() and hint.fontSize >= 14)
        assert(hint.textColor[2] >= .94 and hint.textColor[3] == 1 and hint.textColor[1] < .5)
        assert(hint.height >= 2 * hint.fontSize + 4 and hint.width >= 280)
        assert(hint.lastAnchor[4] >= legend.lastAnchor[4] + legend.width)
        assert(hint.lastAnchor[4] + hint.width < button('Reset run').lastAnchor[4])
        position.Get = get
        routing.Clear()
    end
    -- The Sethekk passage extends past the visible plan. Retain the
    -- marker at the edge, then follow the player onto the upper floor.
    do
        outside()
        setLocation('SethekkHalls', 'Sethekk Halls', 'party', 'Sethekk Halls')
        fire('PLAYER_ENTERING_WORLD')
        guide:Target(2,2)
        local dir = arg[0]:match("^(.*[/\\])") or ""
        local read = dofile(dir.."support/calibrate.lua")
        local trace = read(dir)[556]["4:5"]
        local p = AzerothRoutesSettings.instanceRun.indoor
        local function arrive(w,n)
            p.west,p.north = w,n
            sampler.scripts.OnUpdate(sampler,.1)
            plan.scripts.OnUpdate(plan,.2)
            tracker.scripts.OnUpdate(tracker,.3)
            assert(player:IsShown() and guide.floor==p.floor, "player disappeared on the Sethekk stairs")
            if w>160 and w<210 then
                assert(guide:Direction() and tracker:IsShown())
                previousVisit[1] = assert(AzerothRouteIndoorTravel.Current(556,w,n))
                previousVisit[2] = assert(previousVisit[1].points)
            end
        end
        arrive(trace[4],trace[5])
        for i=7,#trace-2,3 do
            local w,n = trace[i-3],trace[i-2]
            local u,v = trace[i]-w,trace[i+1]-n
            local steps = math.ceil(math.sqrt(u*u+v*v)/2)
            for j=1,steps do arrive(w+u*j/steps,n+v*j/steps) end
        end
        assert(guide.floor==2 and previousVisit[1], "missing Sethekk crossing")
        arrive(trace[#trace-2]+10,trace[#trace-1])
        arrive(trace[#trace-2]+11,trace[#trace-1])
        collectgarbage('collect')
        assert(previousVisit[1] and not previousVisit[2], "finished crossing retained every bend")
    end
    outside()
    setLocation('Karazhan', 'Karazhan', 'raid', 'Karazhan')
    fire('PLAYER_ENTERING_WORLD')
    collectgarbage('collect')
    assert(not next(previousVisit), 'the previous instance kept its decoded paths')
    assert(menu:IsShown() and not single:IsShown())
    assert(menu.textValue == "Stables and Servants' Quarters" and menu.menuWidth >= 250)
    pointerIs('Moroes')
    local karaWidth = menu.menuWidth
    entries = {}
    buildMenu()
    assert(#entries == 10 and entries[10].text:find('Netherspace'))
    do
        -- An optional detour can be selected or left via the existing
        -- skulls. A room change must update the open map and tracker.
        for _, name in ipairs({'Attumen the Huntsman', 'Hyakiss the Lurker', 'Shadikith the Glider', 'Rokad the Ravager'}) do
            local p = pin(name)
            p.scripts.OnEnter(p)
            local tip = table.concat(GameTooltip.lines)
            assert(tip:find('Optional') and tip:find('raid progression'), name)
            assert((tip:find('three beasts') ~= nil) == (p.boss.alternatives ~= nil))
            if p.boss.alternatives then
                assert(checkAccess(p):find("Servants' Quarters", 1, true))
                local _, count = tip:gsub('three beasts', '')
                assert(count == 1, 'duplicated animal encounter instructions')
            end
            p.scripts.OnLeave(p)
        end
        click(pin('Attumen the Huntsman'))
        pointerIs('Attumen')
        entries[2].func()
        local follow = button('Follow player')
        assert(not player:IsShown())
        click(pin('Moroes'))
        assert(player:IsShown() and not follow:IsShown() and guide.floor == 1)
        pointerIs('Moroes')
        assert(guide:CanReset() and not guide:Done(pin('Attumen the Huntsman').boss))
        local oldZone = GetMinimapZoneText
        local p = AzerothRoutesSettings.instanceRun.indoor
        local startW, startN = p.west, p.north
        local function arrive(w, n, room)
            p.west, p.north = w, n
            function GetMinimapZoneText() return room end
            sampler.scripts.OnUpdate(sampler, .1)
            plan.scripts.OnUpdate(plan, .2)
            tracker.scripts.OnUpdate(tracker, .3)
        end
        arrive(-1977.01, -11081.17, 'The Gatehouse')
        assert(guide.floor == 1 and math.abs(guide:Distance(2,1) - 230) <= 1)
        local hint
        for _, o in ipairs(objects) do
            if o.parent == panel and o.textValue == 'Take the stairs up to Banquet Hall' then hint = o end
        end
        assert(hint and hint:IsVisible())
        -- Returning the dropdown to our own floor must not pin it in
        -- place when we subsequently climb into the Grand Ballroom.
        entries[1].func()
        assert(not follow:IsShown() and player:IsShown())
        -- Replay the straight climb in the walkthrough. At the pillars
        -- the client says only "Karazhan", then reports Grand Ballroom
        -- while the player is still ascending. The arrow should guide
        -- north through both flights instead of pointing through a wall.
        local previous
        arrive(-1980, -11036, 'Karazhan')
        for north = -11034, -10988, 2 do
            arrive(-1980, north, north < -11002 and 'Karazhan' or 'The Grand Ballroom')
            local remaining = guide:Distance(2, 1)
            assert(remaining and remaining < 200 and (not previous or remaining <= previous), north)
            assert(guide:Direction() == 0 and player:IsShown() and not follow:IsShown(), north)
            assert(hint.textValue == 'Climb the stairs to the Grand Ballroom', north)
            previous = remaining
        end
        arrive(-1980.56, -10981.68, 'The Grand Ballroom')
        assert(guide.floor == 2 and menu.textValue == 'Banquet Hall' and player:IsShown())
        assert(guide:Distance(2,1) == 103 and trackerText('Banquet Hall    103yd'))
        assert(pin('Moroes'):IsVisible() and not hint.textValue:find('stairs up'))
        click(plan, 'RightButton')
        plan.scripts.OnUpdate(plan, .2)
        assert(guide.floor == 1 and follow:IsShown() and not player:IsShown())
        assert(hint.textValue == 'Player on Banquet Hall')
        click(follow)
        assert(guide.floor == 2 and player:IsShown() and not follow:IsShown())
        -- Descend with the entrance selected. The floor change must
        -- preserve a southbound arrow and the Gatehouse instruction.
        guide:TargetEntrance()
        for north = -10988, -11034, -2 do
            arrive(-1980, north, north > -11008 and 'The Grand Ballroom' or 'Karazhan')
            assert(player:IsShown() and guide:Direction() == 8, north)
            assert(hint.textValue == 'Go down the stairs to the Gatehouse', north)
        end
        guide:Target(2, 1)
        arrive(-1980.56, -10981.68, 'The Grand Ballroom')
        -- Reaching a floor we were browsing also resumes following.
        entries[1].func()
        arrive(startW, startN, 'The Gatehouse')
        GetMinimapZoneText = oldZone
        assert(guide.floor == 1 and player:IsShown() and not follow:IsShown())
    end
    do
        -- A lockout update must repaint an already open map and retarget
        -- the tracker without a click, map toggle or position correction.
        local attumen = pin('Attumen the Huntsman')
        click(attumen)
        pointerIs('Attumen')
        assert(attumen.icon.raidIcon == 8 and not button('Reset run').disabled)
        function GetInstanceLockTimeRemaining() return 55, false, 2, 1 end
        function GetInstanceLockTimeRemainingEncounter(i)
            if i == 1 then return 'Moroes', 16152, false end
            return 'Attumen the Huntsman', 0, true
        end
        fire('INSTANCE_LOCK_START')
        GetInstanceLockTimeRemaining, GetInstanceLockTimeRemainingEncounter = nil, nil
        pointerIs('Moroes')
        assert(attumen.icon.raidIcon == 7 and not attumen.selected:IsShown() and button('Reset run').disabled)
        local count
        for _, o in ipairs(objects) do
            if o.parent == panel and o:IsVisible() and o.textValue == '1 / 2 defeated' then count = true end
        end
        assert(count and player:IsShown() and guide.floor == 1 and focus.textValue == 'Moroes')
        -- Reproduce the screenshot with Hyakiss selected and Rokad dead.
        click(pin('Hyakiss the Lurker'))
        pointerIs('Hyakiss')
        kill(16181)
        pointerIs('Moroes')
        assert(pin('Rokad the Ravager').icon.raidIcon == 7)
        assert(not pcall(pin, 'Hyakiss the Lurker') and not pcall(pin, 'Shadikith the Glider'))
        assert(pin('Attumen the Huntsman').icon.raidIcon == 7)
        count = false
        for _, o in ipairs(objects) do
            if o.parent == panel and o:IsVisible() and o.textValue == '2 / 2 defeated' then count = true end
        end
        assert(count and player:IsShown())
    end
    do
        -- The top walkable row of the Repository extends beyond the
        -- cropped plan. Keep the arrow in view only on mapped ground.
        local f, position = guide.map.floors[6], AzerothRouteIndoorPosition
        local get, y = position.Get, .001
        position.Get = function() return f.west - .5*f.size, f.north - y*f.size, 6 end
        plan.scripts.OnUpdate(plan, .2)
        assert(guide.floor == 6 and player:IsShown() and -player.lastAnchor[5] >= player:GetHeight()/2)
        y = -.1
        plan.scripts.OnUpdate(plan, .2)
        assert(not player:IsShown())
        position.Get = get
        plan.scripts.OnUpdate(plan, .2)
        assert(guide.floor == 1 and player:IsShown())
    end
    entries[10].func()
    plan.scripts.OnUpdate(plan, .1)
    assert(guide.floor == 10 and not player:IsShown() and not portal:IsShown() and focus.textValue == guide.boss[1])
    click(button('Entrance'))
    assert(guide:Entrance() and guide.floor == 1 and portal.selected:IsShown())
    entries[10].func()
    assert(menu.textValue == guide.map.floors[10].name and menu.menuWidth == karaWidth)
    for _, o in ipairs(objects) do
        if o.parent == plan and o.boss and o:IsShown() then
            assert(o.boss == guide.map.floors[10].bosses[o.index], 'skull leaked from a different floor')
        end
    end
    click(pin('Prince Malchezaar'))
    pointerIs('Prince Malchezaar')
    assert(guide.floor == 1 and player:IsShown() and guide.targetFloor == 10)
    assert(focus.textValue == 'Prince Malchezaar' and not focus.scripts.OnClick and not focus.mouse)
    entries[10].func()
    assert(guide.floor == 10 and menu.textValue == guide:FloorLabel(10))
    do
        local origin = guide:Origin()
        for fi = 9, 1, -1 do
            if fi == 8 then panel.scripts.OnMouseUp(panel, 'RightButton')
            else click(plan, 'RightButton') end
            plan.scripts.OnUpdate(plan, .2)
            assert(guide.floor == fi and menu.textValue == guide:FloorLabel(fi))
            assert(guide:Origin() == origin and guide.targetFloor == 10 and guide.boss[1] == 'Prince Malchezaar')
        end
        click(plan, 'RightButton')
        assert(not panel:IsShown() and WorldMapFrame:IsShown() and guide.targetFloor == 10)
        click(switch)
        assert(panel:IsShown() and player:IsShown() and not portal.selected:IsShown())
    end
    -- Reuse the panel through every layout and verify that even clustered
    -- encounters keep distinct hit targets inside the texture.
    local layouts, currentZoneMap = 0, SetMapToCurrentZone
    SetMapToCurrentZone = noop -- exercise add-on plans on a client without stock maps
    difficulty = 2
    for id, map in pairs(AzerothRouteInteriors) do
        setLocation(map.file, map.name, 'party', map.name)
        fire('PLAYER_ENTERING_WORLD')
        for fi, floor in ipairs(map.floors) do
            guide:Browse(fi)
            assert(caption:IsVisible() and caption.textValue == map.name)
            assert(menu:IsShown() == (#map.floors > 1) and single:IsShown() == (#map.floors == 1))
            if menu:IsShown() then
                assert(menu.textValue == floor.name and menu.textValue == guide:FloorLabel(fi))
                local longest = 0
                for _, f in ipairs(map.floors) do longest = math.max(longest, #f.name * 6.25) end
                assert(menu.menuWidth - 25 >= longest, map.name)
                if not floor.entry then
                    local back = button('Entrance')
                    local edge = back.lastAnchor[4]
                    assert(edge + back:GetWidth() <= panel:GetWidth() + 5 - menu.menuWidth - 50, map.name)
                    assert(edge >= (panel:GetWidth() + focus:GetWidth()) / 2 + 6, map.name)
                end
                if id == 43 and fi == 2 then assert(menu.textValue == "Serpent's Overlook") end
                entries = {}
                buildMenu()
                assert(#entries == #map.floors and entries[fi].checked and entries[fi].text == floor.name)
            else assert(guide:FloorLabel(fi) == single.textValue) end
            checkLayers()
            assert(terrain.textureFile == ([[Interface\AddOns\AzerothRoutes\Interiors\%d-%d.tga]]):format(id,fi))
            local art = AzerothRouteFloorArt[id][fi]
            assert(scaleBar:IsShown() == art[5], floor.name)
            assert(backdrop.textureFile == [[Interface\AddOns\AzerothRoutes\Scene]]..art[4])
            assert(portal:IsShown() == (floor.entry ~= nil), floor.name)
            local placed = {}
            for _, boss in ipairs(floor.bosses) do
                local p = pin(boss[1])
                assert((p.clicks[2] == 'RightButtonUp') == AzerothRouteLoot:HasLoot(boss))
                assert(p.boss == boss and p.x >= 15 and p.x <= plan:GetWidth()-15 and p.y >= 15 and p.y <= plan:GetHeight()-15)
                if floor.entry then
                    assert(math.abs(p.x-portal.lastAnchor[4]) >= 34 or math.abs(p.y+portal.lastAnchor[5]) >= 34, 'boss overlaps entrance')
                end
                for _, other in ipairs(placed) do
                    assert(math.abs(p.x-other.x) >= 30 or math.abs(p.y-other.y) >= 30, boss[1])
                end
                placed[#placed+1] = p
            end
            if id == 429 and fi == 3 then
                local boss, origin = guide.boss, guide:Origin()
                click(plan, 'RightButton')
                assert(guide.floor == 2 and guide:ExitFloor() == 3 and guide.boss == boss and guide:Origin() == origin,
                    'backing into another wing must preserve the current route and entrance')
            end
            layouts = layouts + 1
        end
    end
    assert(layouts == 163)
    SetMapToCurrentZone = currentZoneMap
    -- Run the actual map frame with client floors distinct from atlas order.
    -- Bosses on shared Blizzard art need their own floor for click handling.
    do
        local seen, count, views = {}, 0, 0
        local function checkOverlay(id, map, level, displayed)
            function DungeonUsesTerrainMap() return id == 603 or id == 595 end
            floor = level + (DungeonUsesTerrainMap() and 1 or 0)
            fire('WORLD_MAP_UPDATE')
            assert(guide.NativeLevel() == level)
            assert(panel:IsVisible() and plan:GetWidth() == 1002 and plan:GetHeight() == 668, map.name)
            assert(panel.mouse == false and plan.mouse == false and not menu:IsShown())
            assert(not player:IsShown() and not terrain:IsShown() and not switch:IsShown() and not caption:IsShown())
            local b, active = map.bounds[level], 0
            if type(displayed) == 'number' then displayed = {displayed} end
            for _, fi in ipairs(displayed) do
                local f = map.floors[fi]
                for _, boss in ipairs(f.bosses) do
                    local px = (b[1]-f.west+boss[3]*f.size)/b[3]*1002
                    local py = (b[2]-f.north+boss[4]*f.size)/b[4]*668
                    if px >= 0 and px <= 1002 and py >= 0 and py <= 668 then
                        local p = pin(boss[1])
                        assert(p:IsVisible() and p.floor == fi and p.boss == boss, boss[1])
                        assert(math.abs(p.x-px)<.1 and math.abs(p.y-py)<.1, 'wrong projection '..boss[1])
                        active = active + 1
                        if not seen[boss] then seen[boss], count = true, count + 1 end
                    end
                end
            end
            for _, o in ipairs(objects) do
                if o.parent == plan and o.boss and o:IsVisible() then active = active - 1 end
            end
            assert(active == 0, 'stale skull on '..map.name)
            if id == 649 and level == 1 then
                -- No Champions victory spell or speech reached this client.
                guide:ImportDefeats({'Northrend Beasts', 'Lord Jaraxxus'})
                local champions = pin('Faction Champions')
                click(champions)
                assert(champions.selected:IsVisible())
                kill(35350)
                assert(champions.selected:IsVisible() and not guide:Done(champions.boss))
                kill(35347)
                assert(guide.boss[1] == "Anub'arak" and guide.targetFloor == 2)
                assert(not champions.selected:IsVisible())
                for _, boss in ipairs(map.floors[1].bosses) do
                    assert(pin(boss[1]).icon.raidIcon == 7, boss[1])
                end
                click(champions, 'RightButton')
                assert(loot:IsVisible() and guide.boss[1] == "Anub'arak")
                AzerothRouteLoot:Close()
            elseif id == 631 and level == 1 then
                click(pin('Lady Deathwhisper'))
                assert(guide.boss[1] == 'Lady Deathwhisper')
                local n = 0
                for _, o in ipairs(objects) do
                    if o.parent == plan and o.layer == 'ARTWORK' and o:IsVisible() then
                        local x, y = o.lastAnchor[4], -o.lastAnchor[5]
                        assert(x >= 0 and x <= 1002 and y >= 0 and y <= 668)
                        n = n + 1
                    end
                end
                assert(n > 10, 'missing Icecrown route dots')
                local lady = pin('Lady Deathwhisper')
                lady.scripts.OnEnter(lady)
                floor = 8 -- Frostmourne has native art but no separate boss plan.
                fire('WORLD_MAP_UPDATE')
                fire('WORLD_MAP_UPDATE')
                assert(not plan:IsVisible() and not plan.scripts.OnUpdate and not GameTooltip:IsShown())
                assert(not switch:IsVisible() and not menu:IsVisible() and not terrain:IsVisible())
                assert(not lady:IsVisible() and guide.boss[1] == 'Lady Deathwhisper')
                floor = 1
                fire('WORLD_MAP_UPDATE')
                assert(plan:IsVisible() and plan.scripts.OnUpdate and not plan.mouse)
                assert(pin('Lady Deathwhisper').selected:IsVisible())
                kill(36612)
                assert(pin('Lord Marrowgar').icon.raidIcon == 7, 'missing native kill marker')
            elseif id == 631 and level == 5 then
                local stock = SetMapToCurrentZone
                function SetMapToCurrentZone() floor = 1 end
                click(pin('Sister Svalna'))
                SetMapToCurrentZone = stock
                assert(guide.targetFloor == 6 and guide.boss[1] == 'Sister Svalna')
                assert(floor == 1 and pin('Lord Marrowgar'):IsVisible(), 'show the start of the route')
            end
            views = views + 1
        end
        for id, map in pairs(AzerothRouteInteriors) do
            if map.wrath then
                if id == 631 then outside() end -- ICC checks the route from an observed entrance.
                mapFile, floor = map.file, 0
                setLocation(map.file, map.name, id == 649 and 'raid' or 'party', map.name)
                fire('PLAYER_ENTERING_WORLD')
                for level, displayed in pairs(map.native) do checkOverlay(id, map, level, displayed) end
                if id == 533 then checkOverlay(id, map, 5, {1,2,3,4}) end
                if id == 595 then checkOverlay(id, map, 0, 1) end
                if id == 649 then
                    floor = 2
                    local getPosition, b = GetPlayerMapPosition, map.bounds[2]
                    function GetPlayerMapPosition() return (b[1]-133.42)/b[3], (b[2]-785.91)/b[4] end
                    sampler.scripts.OnUpdate(sampler, .1)
                    fire('WORLD_MAP_UPDATE')
                    assert(not portal:IsVisible() and guide.boss[1] == "Anub'arak")
                    kill(34564)
                    pointerIs('Portal to Dalaran')
                    assert(guide.targetFloor == 2 and portal:IsVisible() and portal.selected:IsVisible())
                    assert(math.abs(guide:Distance(2, 0) - 120) < 2)
                    assert(math.abs(portal.x-(b[1]-134.57)*1002/b[3]) < .1)
                    assert(math.abs(portal.y-(b[2]-668.15)*668/b[4]) < .1)
                    portal.scripts.OnEnter(portal)
                    assert(table.concat(GameTooltip.lines):find('Portal to Dalaran', 1, true))
                    click(portal)
                    assert(guide.targetFloor == 2 and not guide.boss)
                    assert(pin("Anub'arak").icon.raidIcon == 7)
                    -- The arena is still browsable after the floor collapses.
                    -- Its entrance must not be highlighted as the way out.
                    floor = 1
                    function GetPlayerMapPosition() return 0, 0 end
                    fire('WORLD_MAP_UPDATE')
                    pointerIs('Portal to Dalaran')
                    assert(guide.targetFloor == 2 and not portal.selected:IsVisible())
                    local hint
                    for _, o in ipairs(objects) do
                        if o.textValue == 'Portal to Dalaran on The Icy Depths' then hint = o end
                        assert(o.parent ~= plan or o.layer ~= 'ARTWORK' or not o:IsVisible(), 'route on the wrong floor')
                    end
                    assert(hint and hint:IsVisible(), 'missing lower-floor portal hint')
                    floor = 2
                    function GetPlayerMapPosition() return (b[1]-134.57)/b[3], (b[2]-668.15)/b[4] end
                    sampler.scripts.OnUpdate(sampler, .1)
                    fire('WORLD_MAP_UPDATE')
                    assert(guide:Distance(2, 0) == 0, 'no detour at the web door')
                    GetPlayerMapPosition = getPosition
                end
                local before = guide.boss
                floor = 99
                fire('WORLD_MAP_UPDATE')
                assert(not terrain:IsVisible() and not switch:IsVisible() and not plan:IsVisible() and not panel.mouse, map.name)
                assert(guide.boss == before and plan:GetWidth() == 1002)
            end
        end
        assert(count == 125 and views == 51)
        print('Checked 125 projected skulls, native floor changes and Frostmourne.')
        DungeonUsesTerrainMap = nil
        mapFile, floor = 'Ogrimmar', 0
    end
    local function filter(name)
        for _, obj in ipairs(objects) do
            if obj.widgetName == 'AzerothRoutesLoot' .. name then return obj end
        end
        error('Missing filter '..name)
    end
    local heroic, large = filter('Heroic'), filter('LargeRaid')
    do
        local stock = GetInstanceInfo
        local size, mode, dynamic = 10, 1, true
        function GetInstanceInfo() return instanceName, instanceType, difficulty, '', size, mode, dynamic end
        mapFile, floor, difficulty = 'Northrend', 1, 1
        setLocation('IcecrownCitadel', 'Icecrown Citadel', 'raid', 'Icecrown Citadel')
        fire('PLAYER_ENTERING_WORLD')
        assert(mapFile == 'IcecrownCitadel' and not menu:IsVisible())
        assert(not switch:IsVisible() and guide:Difficulty() == 3 and guide:LockoutDifficulty() == 1)
        assert(not guide:LiveDifficulty('The Ruby Sanctum'))
        local lady = pin('Lady Deathwhisper')
        lady.scripts.OnEnter(lady)
        local line = table.concat(GameTooltip.lines)
        assert(line:find('Health  6.7m', 1, true) and line:find('Mana  3.3m', 1, true), line)
        click(lady, 'RightButton')
        assert(heroic:GetChecked() and not large:GetChecked())
        large:SetChecked(true)
        click(large)
        local before = loads
        fire('UPDATE_INSTANCE_INFO')
        assert(large:GetChecked() and loads == before, 'an unchanged save erased a manual filter')
        click(pin('Lord Marrowgar'), 'RightButton')
        assert(large:GetChecked() and heroic:GetChecked())
        kill(36612)
        lady.scripts.OnEnter(lady)
        mode = 0
        fire('PLAYER_DIFFICULTY_CHANGED')
        assert(not large:GetChecked() and not heroic:GetChecked())
        assert(table.concat(GameTooltip.lines):find('Health  3.3m', 1, true))
        assert(guide:Difficulty() == 1 and pin('Lord Marrowgar').icon.raidIcon == 7)
        size, mode = 25, 1
        fire('UPDATE_INSTANCE_INFO')
        assert(guide:Difficulty() == 4 and large:GetChecked() and heroic:GetChecked())
        assert(table.concat(GameTooltip.lines):find('Health  26.8m', 1, true))
        assert(guide:LockoutDifficulty() == 1 and AzerothRoutesSettings.instanceRun.difficulty == 1)
        mode, difficulty = 0, 4
        assert(guide:Difficulty() == 2, 'live Normal beats a stale Heroic flag')
        dynamic, size = 0, nil
        assert(guide:Difficulty() == 4)
        GetInstanceInfo = stock
        mapFile, floor, difficulty = 'HellfireRamparts', 0, 2
        setLocation(mapFile, 'Hellfire Ramparts', 'party', 'Hellfire Ramparts')
        fire('PLAYER_ENTERING_WORLD')
        guide:Browse(2)
        local omor = pin('Omor the Unscarred')
        omor.scripts.OnEnter(omor)
        line = table.concat(GameTooltip.lines)
        assert(line:find('Health  82.6k', 1, true) and line:find('Mana  16.5k', 1, true))
        click(omor, 'RightButton')
        assert(heroic:GetChecked() and not large:IsVisible())
        print('Checked live ICC and Heroic Ramparts defaults, manual filters and dynamic changes.')
    end
    difficulty = 1
    setLocation('Ulduar77', 'Halls of Stone', 'party', 'Halls of Stone')
    SetMapToCurrentZone = noop
    fire('PLAYER_ENTERING_WORLD')
    SetMapToCurrentZone = currentZoneMap
    assert(guide.id == 599 and guide:Active() and panel:IsShown())
    assert(guide.boss[1] == 'Tribunal of the Ages')
    click(pin('Krystallus'), 'RightButton')
    assert(heroic:IsVisible() and not large:IsVisible() and not heroic:GetChecked())
    heroic:SetChecked(true)
    click(heroic)
    click(pin('Maiden of Grief'), 'RightButton')
    assert(heroic:GetChecked())
    click(switch)
    assert(not heroic:GetChecked(), 'live return to the world map resets Heroic')
    mapFile, floor = 'Ulduar77', 1
    fire('WORLD_MAP_UPDATE')
    assert(not terrain:IsVisible() and not plan.mouse and not switch:IsShown())
    click(pin('Krystallus'), 'RightButton')
    heroic:SetChecked(true)
    click(heroic)
    click(pin('Maiden of Grief'), 'RightButton')
    assert(heroic:GetChecked())
    mapFile = 'Northrend'
    fire('WORLD_MAP_UPDATE')
    assert(not heroic:GetChecked() and not panel:IsShown() and guide:Active())
    assert(guide.boss[1] == 'Tribunal of the Ages')
    assert(not switch:IsShown())
    SetMapToCurrentZone()
    fire('WORLD_MAP_UPDATE')
    assert(mapFile == 'Ulduar77' and panel:IsShown() and not terrain:IsShown())
    controls.setInternalMaps(false)
    assert(not guide:Active() and not switch:IsShown() and not panel:IsShown() and not tracker:IsShown())
    assert(not handlers.COMBAT_LOG_EVENT_UNFILTERED and not handlers.MINIMAP_PING)
    SetMapToCurrentZone()
    fire('WORLD_MAP_UPDATE')
    difficulty = 2
    click(button('Boss loot'))
    assert(loot:IsVisible() and lootMenu:IsVisible() and lootMenu.textValue == 'Krystallus')
    assert(heroic:GetChecked() and not large:IsVisible(), 'the stock picker needs the live mode without a guide')
    difficulty = 1
    assert(not guide:Active() and not handlers.PLAYER_LOGIN.scripts.OnUpdate)
    AzerothRouteLoot:Close()
    WorldMapFrame:Hide()
    setLocation('Ogrimmar', 'Orgrimmar')
    fire('PLAYER_ENTERING_WORLD')
    controls.setInternalMaps(true)
    assert(handlers.WORLD_MAP_UPDATE and tracker:IsShown() and widgetHeading() == outdoor)
    ShowUIPanel(WorldMapFrame)
    assert(not panel:IsShown() and not switch:IsShown() and not AzerothRoutesSettings.instanceRun)
    -- Reuse a previously live panel to preview a raid. Keep player and
    -- progress controls out of the preview, even on fullscreen transitions.
    command('filter all')
    command('expansion all')
    -- Every atlas map is reachable. Shift still opens the stock Wrath map.
    -- Several exploration pins have the same name as an instance.
    do
        local atlas, native, found = 0, 0, {}
        command('continent all')
        for key, route in pairs(AzerothRouteData) do
            openContinent(key)
            for _, p in ipairs(route.stops) do
                local id, fi = guide:PreviewFor(p)
                if id then
                    atlas, found[id] = atlas + 1, true
                    assert(AzerothRouteInteriors[id].floors[fi].entry, p[3])
                end
                if p[4] == 'portal' or p[4] == 'raid' or p[4] == 'alternate' then
                    assert(id, p[3])
                    if AzerothRouteInteriors[id].wrath then
                        native = native + 1
                        local marker = outdoorPin(key, p[1])
                        assert(marker.nativeMap and marker.clicks[3] == 'MiddleButtonUp', p[3])
                        local old, beforeLoads = SetMapByID, loads
                        function DungeonUsesTerrainMap() return id == 603 or id == 595 end
                        function GetNumDungeonMapLevels() return 8 end
                        function SetMapByID(area)
                            assert(area == marker.nativeMap[1])
                            mapFile = marker.nativeMap[2]
                            floor = 0
                        end
                        click(marker, 'MiddleButton')
                        assert(AzerothRouteInstanceMap:Previewing() and not guide:Active())
                        assert(not panel.mouse and not plan.mouse and not caption:IsShown(), p[3])
                        assert(AzerothRouteInteriors[id].native[guide.NativeLevel()] == fi, 'wrong preview '..p[3])
                        assert(not plan.scripts.OnUpdate and loads == beforeLoads)
                        if id == 631 then
                            assert(math.abs(pin('Lord Marrowgar').x/1002-.390) < .002)
                            assert(math.abs(pin('Lord Marrowgar').y/668-.598) < .002)
                            local marrowgar = pin('Lord Marrowgar')
                            marrowgar.scripts.OnEnter(marrowgar)
                            assert(table.concat(GameTooltip.lines):find('Health  7m (10n)', 1, true))
                            click(pin('Lord Marrowgar'), 'RightButton')
                            assert(large:IsVisible() and heroic:IsVisible())
                            large:SetChecked(true)
                            heroic:SetChecked(true)
                            click(heroic)
                            AzerothRouteLoot:Close()
                            local lady = pin('Lady Deathwhisper')
                            lady.scripts.OnEnter(lady)
                            assert(table.concat(GameTooltip.lines):find('Health  26.8m (25h)', 1, true))
                            click(pin('Lady Deathwhisper'), 'RightButton')
                            assert(large:GetChecked() and heroic:GetChecked())
                            floor = 8
                            fire('WORLD_MAP_UPDATE')
                            assert(AzerothRouteInstanceMap:Previewing() and not plan:IsVisible())
                            assert(not caption:IsVisible() and not menu:IsVisible() and switch.textValue == 'World map')
                            floor = 5
                            fire('WORLD_MAP_UPDATE')
                            click(pin('Sister Svalna'), 'RightButton')
                            assert(large:GetChecked() and heroic:GetChecked())
                            assert(not guide:Active() and not AzerothRoutesSettings.instanceRun)
                            -- The stock resize hides first, blocks while opening
                            -- the player's zone, then restores the previous map.
                            function WorldMapFrame_ToggleWindowSize()
                                WorldMapFrame:Hide()
                                panel.scripts.OnHide(panel)
                                WorldMapFrame.scripts.OnHide(WorldMapFrame)
                                WorldMapFrame.blockWorldMapUpdate = true
                                mapFile, floor = 'Ogrimmar', 0
                                ShowUIPanel(WorldMapFrame)
                                mapFile, floor = 'IcecrownCitadel', 5
                                WorldMapFrame.blockWorldMapUpdate = nil
                            end
                            WorldMapFrame_ToggleWindowSize()
                            WorldMapFrame_ToggleWindowSize = nil
                            local timer = objects[#objects]
                            timer.scripts.OnUpdate(timer, .05)
                            assert(not timer.scripts.OnUpdate and pin('Sister Svalna'):IsVisible())
                            assert(not caption:IsShown() and large:GetChecked() and heroic:GetChecked())
                            openContinent(key)
                            assert(not AzerothRouteInstanceMap:Previewing() and not panel:IsShown())
                        else
                            click(switch)
                        end
                        assert(mapFile == key)
                        DungeonUsesTerrainMap, GetNumDungeonMapLevels = nil, nil
                        assert(not large:GetChecked() and not heroic:GetChecked())
                        beforeLoads = loads
                        function IsShiftKeyDown() return true end
                        click(marker, 'MiddleButton')
                        IsShiftKeyDown = nil
                        SetMapByID = old
                        local lootButton = button('Boss loot')
                        assert(loads == beforeLoads and lootButton:GetFrameLevel() > WorldMapButton:GetFrameLevel())
                        click(lootButton)
                        assert(loads == beforeLoads + 1 and loot:IsVisible() and lootMenu:IsVisible(), p[3])
                        assert(AzerothRouteLootData.wrath[p[3]]:find('\n'..lootMenu.textValue..'|', 1, true), p[3])
                        if heroic:IsVisible() then heroic:SetChecked(true); click(heroic) end
                        AzerothRouteLoot:Close()
                        openContinent(key)
                        assert(not lootButton:IsShown())
                        assert(not heroic:GetChecked(), 'native zoom-out must reset Heroic')
                    end
                else assert(not id) end
            end
        end
        for id in pairs(AzerothRouteInteriors) do assert(found[id], id) end
        assert(atlas == 87 and native == 24)
        command('ek')
        click(outdoorPin('Azeroth',75),'MiddleButton')
        local jandice = pin('Jandice Barov')
        jandice.scripts.OnEnter(jandice)
        local tip = checkAccess(jandice)
        assert(tip:find('side stairs') and not tip:find('Left%-click to route') and not GameTooltip.range)
        jandice.scripts.OnLeave(jandice)
        click(switch)
        click(outdoorPin('Azeroth',92),'MiddleButton')
        assert(menu.textValue == 'Armory' and pin('Herod'):IsVisible())
        click(switch)
        command('kalimdor')
        click(outdoorPin('Kalimdor',200),'MiddleButton')
        assert(menu.textValue == 'West • capital gardens', 'Dire Maul West starts on the third floor')
        click(switch)
        click(outdoorPin('Kalimdor',18),'MiddleButton')
        entries = {}
        buildMenu()
        local width = menu.menuWidth
        entries[2].func()
        assert(menu.textValue == "Serpent's Overlook" and width == menu.menuWidth and width > 116)
        click(switch)
        command('northrend')
        local landmark = outdoorPin('Northrend',131)
        assert(not landmark.previewID and not landmark.nativeMap and #landmark.clicks == 2)
        local previous, old = GetMapInfo(), SetMapByID
        local before = AzerothRoutesSettings.currentObjective
        click(landmark,'MiddleButton')
        assert(mapFile == previous and AzerothRoutesSettings.currentObjective == before)
        local selected
        function GetCurrentMapAreaID() return 486 end
        function SetMapByID(id)
            selected = id
            if id == 543 or id == 544 then mapFile = 'TheArgentColiseum'
            elseif id == 527 then mapFile = 'Ulduar77'
            else old(id) end
        end
        function GetNumDungeonMapLevels() return selected == 543 and 1 or 2 end
        function IsShiftKeyDown() return true end
        click(outdoorPin('Northrend',141),'MiddleButton')
        assert(mapFile == 'TheArgentColiseum' and selected == 544 and floor == 1)
        checkBossLoot(button('Boss loot'), 'Trial of the Crusader')
        command('northrend')
        click(outdoorPin('Northrend',140),'MiddleButton')
        assert(mapFile == 'TheArgentColiseum' and selected == 543 and floor == 1)
        checkBossLoot(button('Boss loot'), 'Trial of the Champion')
        command('northrend')
        function GetCurrentMapAreaID() return 485 end
        click(outdoorPin('Northrend',141),'MiddleButton')
        assert(selected == 544, 'Trials share artwork, verify floor count before accepting')
        function GetCurrentMapAreaID() return 486 end
        command('northrend 137')
        click(outdoorPin('Northrend',137),'MiddleButton')
        assert(mapFile == 'Ulduar77' and not guide:Active() and not AzerothRouteInstanceMap:Previewing())
        SetMapByID, GetCurrentMapAreaID, GetNumDungeonMapLevels = old, nil, nil
        command('northrend 146')
        click(outdoorPin('Northrend',146),'MiddleButton')
        assert(mapFile == 'Dalaran' and floor == 1 and DEFAULT_CHAT_FRAME.lastMessage:find('Violet Hold'))
        IsShiftKeyDown = nil
        -- With no matching client map the ordinary preview still works.
        click(outdoorPin('Northrend',146),'MiddleButton')
        assert(AzerothRouteInstanceMap:Previewing() and terrain:IsVisible() and caption:IsVisible())
        assert(pin('Cyanigosa'):IsVisible() and not guide:Active())
        click(switch)
        assert(mapFile == 'Dalaran' and floor == 1)
        assert(before == AzerothRoutesSettings.currentObjective and not AzerothRoutesSettings.instanceRun)
    end
    command('ek')
    click(outdoorPin('Azeroth',362),'MiddleButton')
    assert(AzerothRouteInstanceMap:Previewing() and not player:IsShown() and not plan.scripts.OnUpdate)
    entries = {}
    buildMenu()
    entries[10].func()
    local beforeLoot = loads
    click(pin('Prince Malchezaar'),'RightButton')
    assert(loot:IsVisible() and loads == beforeLoot + 1 and not guide:Active())
    WorldMapFrame.blockWorldMapUpdate = true
    WorldMapFrame:Hide()
    WorldMapFrame.scripts.OnHide(WorldMapFrame)
    ShowUIPanel(WorldMapFrame)
    WorldMapFrame.blockWorldMapUpdate = nil
    assert(AzerothRouteInstanceMap:Previewing() and loot:IsVisible() and menu.textValue == 'Netherspace')
    click(switch)
    assert(loot:IsVisible() and not panel:IsShown() and not switch:IsShown() and mapFile == 'Azeroth')
    command('kalimdor 93')
    click(outdoorPin('Kalimdor',93),'MiddleButton')
    assert(not loot:IsShown())
    setLocation('Ragefire', 'Ragefire Chasm', 'party', 'Ragefire Chasm')
    fire('PLAYER_ENTERING_WORLD')
    assert(not AzerothRouteInstanceMap:Previewing() and guide.id == 389 and guide:Active())
    assert(button('Reset run'):IsVisible() and plan.scripts.OnUpdate)
    print('Passed zone and continent previews, floor switching, raid loot and live instance handoff.')
    print('Passed indoor map controls, boss targeting, checkpoint scaling, toggles and outdoor route restoration.')

    -- Rebuild the event coordinator like a UI reload. Neither a blank zone
    -- at login nor an unready world event is proof of entering at a portal.
    kill(11518)
    guide:Target(1, 1)
    local visit = AzerothRoutesSettings.instanceRun
    assert(visit.indoor.west and visit.done[11518])
    WorldMapFrame:Hide()
    controls.setInternalMaps(false)
    AzerothRoutesSettings.internalMaps = true
    setLocation(nil, '')
    dofile(parent..'Map.lua')
    fire('PLAYER_LOGIN')
    fire('PLAYER_ENTERING_WORLD')
    setLocation(nil, '', 'party')
    fire('ZONE_CHANGED_NEW_AREA')
    assert(AzerothRoutesSettings.instanceRun == visit)
    setLocation('Ragefire', 'Ragefire Chasm', 'party', 'Ragefire Chasm')
    fire('ZONE_CHANGED_NEW_AREA')
    assert(guide:Locating() and not visit.indoor.west and not guide:Distance(1,1))
    assert(AzerothRoutesSettings.instanceRun == visit and visit.done[11518] and guide.targetIndex == 1)
    local stock = IsInInstance
    function IsInInstance() return nil end
    outside()
    IsInInstance = stock
    setLocation('Ragefire', 'Ragefire Chasm', 'party', 'Ragefire Chasm')
    fire('PLAYER_ENTERING_WORLD')
    assert(not guide:Locating() and guide:Distance(1,0) == 0 and guide:CanReset())
    print('Passed reload, summon, delayed zone data and observed outdoor entry checks.')
end
