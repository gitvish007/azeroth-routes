-- Lua 5.1 fixture for the optional add-on, independent of any installed AtlasLoot.
local objects, cache, queries, reads = {}, {}, {}, 0
local methods = {}
local noop = function() end
for _, name in ipairs({"ClearAllPoints", "SetAllPoints", "SetBackdrop", "SetBackdropColor",
    "SetBackdropBorderColor", "SetHighlightTexture", "SetTexCoord", "EnableMouse", "EnableMouseWheel",
    "SetJustifyH", "SetTextColor"}) do methods[name] = noop end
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
function methods:SetFrameLevel(n) self.level = n end
function methods:GetFrameLevel() return self.level end
function methods:GetParent() return self.parent end
function methods:SetScript(event, fn) self.scripts[event] = fn end
function methods:SetPoint(anchor) self.anchor = anchor end
function methods:SetText(text) self.text = text end
function methods:SetTexture(tex) self.texture = tex end
function methods:Enable() self.enabled = true end
function methods:Disable() self.enabled = false end
function methods:LockHighlight() self.active = true end
function methods:UnlockHighlight() self.active = false end
function methods:Show() self.shown = true end
function methods:IsShown() return self.shown end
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
local function click(b) b.scripts.OnClick(b) end
local tip = object("Tip")
WorldMapTooltip = tip
INVTYPE_WRIST = "Wrist"
function GetItemInfo(id)
    reads = reads + 1
    if cache[id] then
        return "Cached "..id, "item:"..id, 4, 90, 70, "Armor", "Cloth", 1, "INVTYPE_WRIST", "Gloves"
    end
end
function GetItemIcon() return nil end
function GetItemQualityColor(quality) return 1, quality*.1, .1 end
local clicked
function HandleModifiedItemClick(link) clicked = link end
local data = {bosses={
    [123]={normal={1,2,3,4,5,6,7,8},heroic={11}},
    [456]={normal={2,9},heroic={12,11}},
    [789]={heroic={10}},
    [999]={normal={3,4},commonOnly=true},
},items={}}
for id = 1, 12 do data.items[id] = {"Fallback "..id, 3, "Back", "Cape", 18, 12} end
data.items[1][7] = "Timed chest"
AzerothRouteLootData = data
local panel = object("Panel")
panel:SetFrameLevel(105)
local guide = {map={variants={}}, id=389, difficulty=1}
function guide:Difficulty() return self.difficulty end
local encounter = {"Shared boss", nil, .3, .7, {123,456}}
local before = #objects
dofile((arg[1] or "AzerothRoutes/").."../AzerothRoutes_Loot/Loot.lua")
local loot = AzerothRouteLoot
assert(#objects == before and reads == 0, "loaded the loot UI before opening")
loot:Open(panel, guide, encounter, {x=30})
local win, row = AzerothRoutesLootWindow, find("item", 1)
local normal, heroic = find("text","Normal"), find("text","Heroic")
assert(win.shown and win.anchor == "TOPRIGHT" and win.width <= 350 and win.height < 580)
assert(win.level > 109 and row.level > win.level)
assert(reads == 8 and #queries == 0 and find("text","9 items"), "duplicate drops or eager cache requests")
assert(not normal.shown and not heroic.shown and not win.prev.enabled and win.next.enabled)
assert(row.title.text == "Fallback 1" and row.icon.texture == "Cape" and row.rank.text == "iLvl 18")
row.scripts.OnEnter(row)
assert(tip.anchor == "ANCHOR_LEFT" and #queries == 1 and table.concat(tip.lines):find("Requires Level 12"))
cache[1] = true
win.scripts.OnUpdate(win,.25)
assert(not win.scripts.OnUpdate and tip.link == "item:1" and row.title.text == "Cached 1")
assert(tip.lines[1] == "Timed chest")
assert(row.info.text:find("Wrist") and row.info.text:find("Cloth") and row.icon.texture == "Gloves")
click(row)
assert(clicked == "item:1")
row.scripts.OnMouseWheel(row, -1)
assert(row.item == 9 and win.prev.enabled and not win.next.enabled and not find("text", "Fallback 2").parent.shown)
local sent = #queries
for i = 1, 16 do win.scripts.OnUpdate(win,.25) end
assert(not win.scripts.OnUpdate and sent == #queries and table.concat(tip.lines):find("retry"))
click(win.prev)
assert(row.item == 1 and not tip.shown)
local allocated = #objects
guide.id, guide.map.variants, guide.difficulty = 543, {[777]=123}, 2
loot:Open(panel, guide, encounter, {x=899})
assert(#objects == allocated and win.anchor == "TOPLEFT" and heroic.shown and heroic.active)
assert(row.item == 11 and find("item",12) and find("text","2 items") and not win.next.shown)
row.scripts.OnEnter(row)
assert(tip.anchor == "ANCHOR_RIGHT" and win.scripts.OnUpdate)
click(normal)
assert(normal.active and not heroic.active and not win.scripts.OnUpdate and not tip.shown and row.item == 1)
loot:Open(panel, guide, {"Heroic boss",nil,nil,nil,{789},heroic=true}, {x=600})
click(normal)
assert(not row.shown and find("text","This boss appears only on Heroic."))
guide.id = 249
loot:Open(panel, guide, encounter, {x=25})
assert(normal.text == "10-player" and heroic.text == "25-player" and heroic.active)
guide.id, guide.map.variants = 389, {}
loot:Open(panel, guide, {"Unknown",nil,nil,nil,{15}}, {x=50})
assert(not row.shown and find("text","No boss-specific drops recorded.") and not normal.shown)
loot:Open(panel, guide, {"Common",nil,nil,nil,{999}}, {x=50})
assert(find("text", "2 common drops") and row.shown)
loot:Open(panel, guide, encounter, {x=500})
local row2 = find("item",2)
row2.scripts.OnEnter(row2)
tip:SetOwner({}, "ANCHOR_LEFT")
win.scripts.OnUpdate(win,.25)
assert(not win.scripts.OnUpdate and tip.shown, "stole another tooltip")
row2.scripts.OnEnter(row2)
click(find("template","UIPanelCloseButton"))
assert(not win.shown and not tip.shown and not win.scripts.OnUpdate)
print("Passed on-demand boss loot, shared drops, paging, difficulty, live tooltips and bounded item lookup.")
