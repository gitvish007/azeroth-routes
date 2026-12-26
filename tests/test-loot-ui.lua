-- Lua 5.1 fixture for the indoor loot browser with a small lazy catalog.
local objects, cache, queries, reads = {}, {}, {}, 0
local methods = {}
local noop = function() end
for _, name in ipairs({"ClearAllPoints", "SetAllPoints", "SetBackdrop", "SetBackdropColor",
    "SetBackdropBorderColor", "SetHighlightTexture", "SetTexCoord", "EnableMouseWheel",
    "SetJustifyH", "SetTextColor", "SetHitRectInsets"}) do methods[name] = noop end
local function object(kind, parent, template)
    local o = setmetatable({kind=kind,parent=parent,template=template,scripts={},shown=true}, {__index=methods})
    objects[#objects+1] = o
    return o
end
function CreateFrame(kind, name, parent, template)
    local o = object(kind, parent, template)
    if name then _G[name] = o end
    return o
end
function methods:CreateFontString() return object("Text", self) end
function methods:CreateTexture() return object("Texture", self) end
function methods:SetWidth(w) self.width = w end
function methods:SetHeight(h) self.height = h end
function methods:GetWidth() return self.width end
function methods:GetHeight() return self.height end
function methods:GetCenter() return self.left + self.width/2 end
function methods:GetEffectiveScale() return self.scale or 1 end
function methods:SetScale(s) self.scale = s end
function methods:GetLeft() return self.left end
function methods:GetRight() return self.left + self.width end
function methods:GetTop() return self.top end
function methods:EnableMouse(b) self.mouse = b end
function methods:SetClampedToScreen(b) self.clamped = b end
function methods:SetMovable(b) self.movable = b end
function methods:RegisterForDrag(key) self.dragKey = key end
function methods:StartMoving() assert(self.movable); self.moving = true end
function methods:StopMovingOrSizing() self.moving = false end
function methods:SetUserPlaced(b) self.userPlaced = b end
function methods:SetFrameStrata(s) self.strata = s end
function methods:SetFrameLevel(n) self.level = n end
function methods:GetFrameLevel() return self.level end
function methods:GetParent() return self.parent end
function methods:SetParent(parent) self.parent = parent end
function methods:SetScript(event, fn) self.scripts[event] = fn end
function methods:HookScript(event, fn)
    local before = self.scripts[event]
    self.scripts[event] = function(o)
        if before then before(o) end
        fn(o)
    end
end
function methods:SetPoint(anchor, relative, _, x, y)
    self.anchor, self.relative = anchor, relative
    if relative == UIParent then self.left, self.top = x, UIParent.height + y end
end
function methods:SetText(text) self.text = text end
function methods:SetTexture(tex) self.texture = tex end
function methods:Enable() self.enabled = true end
function methods:Disable() self.enabled = false end
function methods:SetChecked(value) self.checked = value and 1 or nil end
function methods:GetChecked() return self.checked end
function UIDropDownMenu_Initialize(widget, populate) widget.populate = populate end
function UIDropDownMenu_SetWidth(widget, width) widget.width = width end
function UIDropDownMenu_SetText(widget, text) widget.text = text end
local menu = {}
function UIDropDownMenu_CreateInfo() return {} end
function UIDropDownMenu_AddButton(item) menu[#menu+1] = item end
function methods:Show() self.shown = true end
function methods:IsShown() return self.shown end
function methods:IsVisible() return self.shown and (not self.parent or self.parent:IsVisible()) end
function methods:Hide()
    self.shown = false
    if self.scripts.OnHide then self.scripts.OnHide(self) end
end
function methods:SetOwner(row, anchor) self.owner, self.anchor = row, anchor end
function methods:IsOwned(row) return self.owner == row end
function methods:ClearLines() self.lines, self.link = {}, nil end
function methods:AddLine(v) self.lines[#self.lines+1] = v end
function methods:SetHyperlink(link) queries[#queries+1], self.link = link, link end
local function find(key, value)
    for _, o in ipairs(objects) do if o[key] == value then return o end end
    error("Missing " .. key .. " " .. value)
end
local function click(b)
    if b.kind == "CheckButton" then assert(b.shown); b:SetChecked(not b:GetChecked()) end
    b.scripts.OnClick(b)
end
WorldMapTooltip = object("Tip")
WorldMapFrame = object("Frame")
UIParent = object("UIParent")
UIParent.width, UIParent.height = 1800, 900
DressUpFrame = object("Frame", UIParent)
DressUpFrame.left, DressUpFrame.width = 10, 380
DressUpFrame:Hide()
INVTYPE_WRIST = "Wrist"
function GetItemInfo(id)
    reads = reads + 1
    if cache[id] then
        return "Cached "..id, "item:"..id, 4, 90, 70, "Armor", "Cloth", 1, "INVTYPE_WRIST", "Gloves"
    end
end
function GetItemIcon() return nil end
function GetItemQualityColor(quality) return 1, quality*.1, .1 end
local clicked, modifier, equipped, panelsAllowed
function IsModifiedClick(name) return modifier == name end
function IsDressableItem(link) return link ~= "item:2" end
function CanOpenPanels() return panelsAllowed end
function UnitIsDead() return false end
function HideUIPanel(frame)
    assert(frame == WorldMapFrame)
    frame:Hide()
    UIParent:Show()
end
function HandleModifiedItemClick(link)
    clicked = link
    if not IsModifiedClick("DRESSUP") or not IsDressableItem(link) or not CanOpenPanels() then return end
    assert(UIParent:IsShown(), "fullscreen map blocks the dressing room")
    -- The windowed map is replaced with a new side panel on a narrow screen.
    if WorldMapFrame:IsShown() then HideUIPanel(WorldMapFrame) end
    DressUpFrame:Show()
    equipped = link
end
local records = {}
for id = 1, 12 do
    local rarity = id == 12 and "3H" or "3"
    records[id] = "@"..id.."|Fallback "..id.."|"..rarity.."|1|Cape|18|12|"..(id == 1 and "Timed chest" or "")
end
AzerothRouteInstances = {AtlasFor=noop}
local currentInstance, currentDifficulty
function AzerothRouteInstances:LiveDifficulty(name)
    if name == currentInstance then return currentDifficulty end
end
AzerothRouteLootData = {categories={"Back"}, wrath={
    Raid = [[H
First|555
Second|556
]],
    Dungeon = [[D
Exclusive|789*
Other|999
]],
    NormalRaid = [[R
First|555
]],
}, bosses={
    [555]="1 2 3 4 5 6 7 8 9|10|11|12", [556]="2|3|4|5",
    [123]="1 2 3 4 5 6 7 8|11",
    [456]="2 9|12 11",
    [789]="|10",
    [999]="3 4|",
}, groups={["123 456"]="1 2 3 4 5 6 7 8 9|11 12"}, items={[0]=table.concat(records, "\n")},
rates={[555]="5% 6% 7% 8% 9% 10% 11% 12% 13%|20%|30%|40%", [556]="7%|8%|9%|10%",
       ["123 456"]="12.5%c 20% 1% 2% 3% 4% 5% 6% <0.01%q|20–25%v 100%",
       [789]="|4%", [999]="3% 4%|"}}
local panel = object("Panel")
panel:SetFrameLevel(105)
panel.scale, panel.left, panel.width = .75, 400, 1002
local guide = {map={variants={}}, id=389, difficulty=1}
function guide:Difficulty() return self.difficulty end
local encounter = {"Shared boss", nil, .3, .7, {123,456}}
local before = #objects
dofile((arg[1] or "AzerothRoutes/").."Loot.lua")
local loot = AzerothRouteLoot
-- An instance preview ends when its map closes, except during resize.
WorldMapFrame:HookScript("OnHide", function()
    if not WorldMapFrame.blockWorldMapUpdate then loot:ResetFilters() end
end)
local loads, decoded, loadList, itemInfo = 0, 0, AzerothRouteLoadLootData, loot.ItemInfo
local live = setmetatable({}, {__mode="v"})
function AzerothRouteLoadLootData(npcs, mode)
    loads = loads + 1
    local list = loadList(npcs, mode)
    live[loads] = list
    return list
end
function loot:ItemInfo(id)
    decoded = decoded + 1
    return itemInfo(self, id)
end
local function checkPreview(context, expected, suffix)
    local before = loads
    local mode, label = loot:PreviewDifficulty(context, encounter)
    assert(mode == expected and label == suffix and loads == before)
end
local noLoot = {"Oggleflint", nil, .3, .7, {11517}}
assert(not loot:HasLoot(noLoot))
assert(loot:HasLoot({"Shared",nil,nil,nil,{15,456}}))
assert(not loot:Open(panel, guide, noLoot, {x=0}))
assert(#objects == before and reads == 0 and loads == 0 and decoded == 0, "empty boss loaded the loot catalog or UI")
loot:Open(panel, guide, encounter, {x=30})
local win, row = AzerothRoutesLootWindow, find("item", 1)
local tip = AzerothRoutesLootTooltip
local large, heroic = AzerothRoutesLootLargeRaid, AzerothRoutesLootHeroic
assert(loads == 1 and win.shown and win.width > 350 and win.height < 580)
assert(win.parent == WorldMapFrame and win.relative == UIParent and win.clamped and win.movable and win.mouse)
assert(win.left > panel:GetRight()*panel.scale and win.left + win.width <= UIParent.width)
assert(win.strata == "FULLSCREEN_DIALOG" and tip.strata == "TOOLTIP" and not tip.mouse)
assert(tip.parent == WorldMapFrame and tip.level > row.level and not tip.shown)
assert(win.level > 109 and row.level > win.level)
assert(reads == 8 and decoded == 8 and #queries == 0 and find("text","9 items"), "duplicate drops or eager cache requests")
assert(not large.shown and not heroic.shown and not win.prev.enabled and win.next.enabled)
assert(row.title.text == "Fallback 1" and row.icon.texture == "Interface\\Icons\\Cape" and row.rank.text == "iLvl 18")
row.scripts.OnEnter(row)
assert(tip.anchor == "ANCHOR_LEFT" and #queries == 1 and table.concat(tip.lines):find("Requires Level 12"))
assert(table.concat(tip.lines):find("Estimated drop rate  12.5%",1,true))
cache[1] = true
win.scripts.OnUpdate(win,.25)
assert(not win.scripts.OnUpdate and tip.link == "item:1" and row.title.text == "Cached 1")
assert(tip.lines[1] == "Timed chest")
assert(tip.lines[2] == "Estimated drop rate  12.5%" and tip.lines[3] == "Per eligible chest")
assert(row.info.text:find("Wrist") and row.info.text:find("Cloth") and row.icon.texture == "Gloves")
click(row)
assert(clicked == "item:1")
local second = find("item",2)
row.scripts.OnMouseWheel(row, -1)
assert(row.item == 9 and win.prev.enabled and not win.next.enabled and not second.shown)
assert(not second.item and not second.name and not second.icon.texture and second.title.text == "")
assert(loads == 1 and decoded == 10, "paging should decode just the next page")
local sent = #queries
for i = 1, 16 do win.scripts.OnUpdate(win,.25) end
assert(not win.scripts.OnUpdate and sent == #queries and table.concat(tip.lines):find("retry"))
assert(table.concat(tip.lines):find("<0.01%",1,true) and table.concat(tip.lines):find("quest eligibility"))
click(win.prev)
assert(row.item == 1 and not tip.shown)
local allocated = #objects
local header = find("dragKey","LeftButton")
assert(header.parent == win and header.height <= 44 and header.width < win.width)
header.scripts.OnDragStart(header)
assert(win.moving)
win.left, win.top = 35, 730
header.scripts.OnDragStop(header)
assert(not win.moving and not win.userPlaced and win.left == 35 and win.top == 730)
guide.id, guide.map.variants, guide.difficulty = 543, {[777]=123}, 2
loot:Open(panel, guide, encounter, {x=899})
assert(#objects == allocated and loads == 2 and heroic.shown and not large.shown)
assert(not heroic.checked and row.item == 1 and find("text","Normal"), "a preview starts on Normal")
click(heroic)
assert(heroic.checked and loads == 3)
checkPreview(guide, 2, "h")
collectgarbage("collect")
assert(not live[1] and not live[2] and live[3], "switching difficulty retained the previous list")
assert(win.left == 35 and win.top == 730)
assert(row.item == 11 and find("item",12) and find("text","2 items") and not win.next.shown)
row.scripts.OnEnter(row)
assert(tip.anchor == "ANCHOR_RIGHT" and win.scripts.OnUpdate)
assert(table.concat(tip.lines):find("20–25%",1,true) and table.concat(tip.lines):find("loot source"))
panel:Hide()
WorldMapTooltip:Hide()
UIParent:Hide()
UIParent.scale = .75
win.level, row.level, tip.level, win.strata = 1, 1, 1, "MEDIUM"
loot:Layout()
assert(win.scale == .75 and tip.scale == .75 and win.parent.shown and tip.parent.shown)
UIParent:Show()
assert(win.shown and tip.shown and win.strata == "FULLSCREEN_DIALOG")
assert(win.level > 109 and row.level > win.level and tip.level > row.level)
assert(win.left == 35 and win.top == 730 and tip.owner == row)
click(heroic)
assert(not heroic.checked and not win.scripts.OnUpdate and not tip.shown and row.item == 1)

-- A modified click can replace the map with the stock dressing room.
modifier, panelsAllowed, cache[9], cache[11], cache[12] = "DRESSUP", true, true, true, true
click(win.next)
assert(row.item == 9)
row.scripts.OnEnter(row)
click(row)
assert(equipped == "item:9" and not WorldMapFrame:IsShown() and DressUpFrame:IsVisible())
assert(win:IsVisible() and win.parent == UIParent and tip.parent == UIParent and not tip.shown)
assert(win.left > DressUpFrame:GetRight() and win.scale == 1 and win.top == 730)
assert(not heroic.checked and row.item == 9 and win.prev.enabled and not win.next.enabled)
click(heroic)
row.scripts.OnEnter(row)
assert(tip:IsVisible() and tip.link == "item:11")
assert(tip.lines[1] == "Estimated drop rate  20–25%")
click(row)
click(find("item",12))
assert(equipped == "item:12" and win:IsVisible() and heroic.checked)
DressUpFrame:Hide()
assert(not win.shown and not tip.shown and win.parent == WorldMapFrame and tip.parent == WorldMapFrame)
collectgarbage("collect")
assert(not next(live) and not row.item and not row.link and not row.icon.texture)
WorldMapFrame:Show()
assert(not win:IsVisible())

-- Fullscreen blocks opening side panels until the map is dismissed.
UIParent:Hide()
cache[2] = true
loot:Open(panel, guide, encounter, {x=600})
assert(not heroic.checked)
click(find("item",2))
assert(WorldMapFrame:IsShown() and win:IsVisible() and not DressUpFrame.shown, "undressable loot dismissed the map")
panelsAllowed = false
click(row)
assert(WorldMapFrame:IsShown() and win:IsVisible() and not DressUpFrame.shown, "blocked panel dismissed the map")
panelsAllowed, modifier = true, "CHATLINK"
click(row)
assert(clicked == "item:1" and WorldMapFrame:IsShown() and win.parent == WorldMapFrame)
modifier = "DRESSUP"
click(row)
assert(equipped == "item:1" and DressUpFrame:IsVisible() and win:IsVisible())
click(find("template","UIPanelCloseButton"))
assert(not win.shown and DressUpFrame:IsVisible() and win.parent == WorldMapFrame)
DressUpFrame:Hide()
WorldMapFrame:Show()
modifier, cache[2] = nil, nil
loot:Open(panel, guide, {"Heroic boss",nil,nil,nil,{789},heroic=true}, {x=600})
assert(not row.shown and find("text","This boss appears only on Heroic."))
click(heroic)
assert(row.item == 10)
loot:Open(panel, guide, {"Normal drops",nil,nil,nil,{999}}, {x=50})
assert(heroic.checked and not row.shown and find("text","No loot listed for this difficulty."))
loot:Close()
loot:Open(panel, guide, encounter, {x=50})
assert(heroic.checked and row.item == 11, "closing loot must not leave the current dungeon")
click(heroic)
loot:Open(panel, guide, {"Normal drops",nil,nil,nil,{999}}, {x=50})
assert(not heroic.checked and find("text", "2 items") and row.shown and row.item == 3)
click(heroic)
loot:Close()
local beforeReset = loads
loot:ResetFilters()
assert(loads == beforeReset, "resetting hidden loot must not decode items")
loot:Open(panel, guide, encounter, {x=50})
assert(not heroic.checked and row.item == 1)
guide.id = 249
loot:Open(panel, guide, encounter, {x=25})
assert(large.shown and not heroic.shown and not large.checked and row.item == 1)
click(large)
assert(large.checked and find("text","25-player Normal") and row.item == 11)
checkPreview(guide, 2, "25")
guide.id, guide.map.variants = 389, {}
assert(not loot:Open(panel, guide, noLoot, {x=50}) and win.shown and row.item == 11)
loot:Open(panel, guide, encounter, {x=500})
local row2 = find("item",2)
row2.scripts.OnEnter(row2)
tip:SetOwner({}, "ANCHOR_LEFT")
win.scripts.OnUpdate(win,.25)
assert(not win.scripts.OnUpdate and tip.shown, "stole another tooltip")
row2.scripts.OnEnter(row2)
header.scripts.OnDragStart(header)
click(find("template","UIPanelCloseButton"))
assert(not win.shown and not tip.shown and not win.scripts.OnUpdate and not win.moving)
collectgarbage("collect")
assert(not next(live) and #objects == allocated, "subsequent clicks retained lists or recreated frames")
-- Closing the world map must immediately release data. A fullscreen
-- transition briefly hides the map and must keep the current selection.
loot:Open(panel, guide, encounter, {x=500})
WorldMapFrame.blockWorldMapUpdate = true
WorldMapFrame:Hide()
WorldMapFrame:Show()
WorldMapFrame.blockWorldMapUpdate = nil
assert(win:IsVisible() and row.item == 1)
row2.scripts.OnEnter(row2)
WorldMapFrame:Hide()
collectgarbage("collect")
assert(not next(live) and not win.shown and not row2.item and not win.scripts.OnUpdate)
assert(not row2.icon.texture and not tip.shown and not tip.link and #tip.lines == 0)
-- Browse from options without a map, change both toggles and switch bosses.
local raid = {id=631, map={name="Raid"}}
assert(not loot:CanBrowse("Unknown") and not loot:Browse(panel, "Unknown"))
assert(loot:CanBrowse("Raid") and loot:Browse(panel, "Raid"))
local picker = AzerothRoutesLootBossMenu
assert(win.parent == UIParent and tip.parent == UIParent and picker.text == "First")
assert(large.shown and heroic.shown and not large.checked and not heroic.checked)
assert(row.item == 1 and find("text", "10-player Normal"))
checkPreview(raid, 1, "10n")
click(win.next)
assert(row.item == 9)
row.scripts.OnEnter(row)
click(large)
assert(row.item == 10 and not win.next.shown and not tip.shown and not win.scripts.OnUpdate)
checkPreview(raid, 2, "25n")
click(heroic)
assert(row.item == 12 and find("text", "25-player Heroic"))
checkPreview(raid, 4, "25h")
assert(row.info.text:find("Horde"))
row.scripts.OnEnter(row)
assert(table.concat(tip.lines):find("Estimated drop rate  40%",1,true))
picker.populate()
assert(menu[1].checked and not menu[2].checked)
menu[2].func(nil, menu[2].arg1)
assert(picker.text == "Second" and large.checked and heroic.checked and row.item == 5 and not tip.shown)
click(large)
assert(row.item == 4 and find("text", "10-player Heroic"))
checkPreview(raid, 3, "10h")
click(heroic)
assert(row.item == 2 and find("text", "10-player Normal"))
local mapPanel = object("Panel")
local allocatedPicker = #objects
click(large)
click(heroic)
loot:Close()
assert(loot:Browse(panel, "Raid") and large.checked and heroic.checked and row.item == 12)
loot:Close()
WorldMapFrame:Show()
-- The Wrath atlas and boss menu share one instance. A grouped pin uses the
-- first NPC's premerged loot, even when the other member has its own drops.
checkPreview(raid, 4, "25h")
assert(loot:Open(mapPanel, raid, {"Second",nil,nil,nil,{556}}, {x=30}) and win.parent == WorldMapFrame)
assert(not picker.shown and large.checked and heroic.checked and row.item == 5)
loot:ResetFilters(panel)
assert(large.checked and heroic.checked and row.item == 5, "an unrelated settings change reset the map")
assert(loot:Open(mapPanel, raid, {"First",nil,nil,nil,{555,556}}, {x=30}))
assert(large.checked and heroic.checked and row.item == 12)
assert(loot:Browse(panel, "Raid") and picker.shown and row.item == 12)
beforeReset = loads
loot:ResetFilters()
assert(win:IsVisible() and not large.checked and not heroic.checked and row.item == 1)
checkPreview(raid, 1, "10n")
assert(loads == beforeReset + 1 and find("text", "10-player Normal"))
loot:ResetFilters()
assert(loads == beforeReset + 1, "already-normal loot should not reload")
click(large)
click(heroic)
assert(loot:Browse(panel, "NormalRaid") and large.shown and not heroic.shown)
assert(not large.checked and not heroic.checked and row.item == 1, "filters leaked into another raid")
click(large)
assert(row.item == 10)
assert(loot:Browse(panel, "Dungeon") and not large.shown and heroic.shown and not heroic.checked)
assert(picker.text == "Other" and row.item == 3, "first Normal boss should be shown")
menu = {}
picker.populate()
assert(menu[1].text == "Exclusive (Heroic)")
menu[1].func(nil, menu[1].arg1)
assert(not row.shown and find("text","This boss appears only on Heroic."))
click(heroic)
assert(row.item == 10)
-- The same instance can be previewed first, then entered on Heroic.
currentInstance, currentDifficulty = "Dungeon", 2
click(heroic)
assert(loot:Browse(panel, "Dungeon") and heroic.checked and not large.checked)
menu[1].func(nil, menu[1].arg1)
assert(row.item == 10)
-- A TBC pin must consult the active dungeon, not a preview guide's mode.
local tbc = {id=543, map={name="Hellfire Ramparts", variants={[777]=123}}}
assert(loot:Open(mapPanel, tbc, encounter, {x=30}) and not heroic.checked and row.item == 1)
currentInstance = tbc.map.name
assert(loot:Open(mapPanel, tbc, encounter, {x=30}) and heroic.checked and row.item == 11)
click(heroic)
loot:Close()
assert(loot:Open(mapPanel, tbc, {"Other",nil,nil,nil,{999}}, {x=30}) and not heroic.checked and row.item == 3)
loot:ResetFilters(mapPanel)
assert(loot:Open(mapPanel, tbc, encounter, {x=30}) and heroic.checked and row.item == 11)
-- The Wrath picker and skull pins share manual overrides, including
-- selecting Normal while actually in a 25-player Heroic raid.
currentInstance = "Raid"
assert(loot:Browse(panel, "Raid") and large.checked and not heroic.checked and row.item == 10)
currentDifficulty = 3
menu = {}
picker.populate()
menu[2].func(nil, menu[2].arg1)
assert(not large.checked and heroic.checked and row.item == 4)
currentDifficulty = 4
assert(loot:Open(mapPanel, raid, {"First",nil,nil,nil,{555}}, {x=30}) and row.item == 12)
assert(large.checked and heroic.checked)
click(heroic)
click(large)
assert(loot:Browse(panel, "Raid") and row.item == 1)
menu[2].func(nil, menu[2].arg1)
assert(not large.checked and not heroic.checked and row.item == 2)
currentDifficulty = 1
click(large)
assert(loot:Browse(panel, "Raid") and not large.checked and not heroic.checked and row.item == 1)
currentInstance, currentDifficulty = "NormalRaid", 4
assert(loot:Browse(panel, "NormalRaid") and large.checked and row.item == 10)
assert(not heroic.shown and not heroic.checked, "Normal-only raids cannot select Heroic")
currentInstance, currentDifficulty = nil, nil
assert(loot:Browse(panel, "NormalRaid") and not large.checked and row.item == 1)
loot:Open(panel, guide, encounter, {x=30})
assert(not picker.shown and not large.shown and not heroic.shown and row.item == 1)
loot:Close()
collectgarbage("collect")
assert(not next(live) and #objects == allocatedPicker)
print("Passed live raid and dungeon defaults, Normal previews, boss picker, per-instance filters and zoom-out.")
print("Passed lazy loot loading, eligible bosses, shared drops, paging, map zoom, dragging, tooltips and dressing room.")
