-- Run from the repository root with Lua 5.1. Pass the AzerothRoutes directory
-- of another checkout to compare both versions with exactly the same mocks.
-- Values show retained Lua memory after collection. The UI objects are tables.
-- Peak allocation, native frame overhead and GPU textures are outside this test.
assert(_VERSION == "Lua 5.1")
local directory = (arg[1] or "AzerothRoutes") .. "/"
local frames, events, methods = {}, {}, {}
local function noop() end
local meta = {__index = function(_, key)
    return methods[key] or (key:match("^%u") and noop)
end}

-- Retain each UI object through the session, including hidden pool entries.
function CreateFrame(kind, name, parent)
    local frame = setmetatable({kind = kind, parent = parent, scripts = {}}, meta)
    frames[#frames+1] = frame
    if name then _G[name] = frame end
    return frame
end
function methods:CreateTexture() return CreateFrame("Texture", nil, self) end
function methods:CreateFontString() return CreateFrame("FontString", nil, self) end
function methods:GetParent() return self.parent end
function methods:SetWidth(w) self.width = w end
function methods:SetHeight(h) self.height = h end
function methods:GetWidth() return self.width or 1002 end
function methods:GetHeight() return self.height or 668 end
function methods:GetFrameLevel() return 1 end
function methods:GetScale() return 1 end
function methods:SetScript(name, fn) self.scripts[name] = fn end
function methods:HookScript(name, fn)
    local prev = self.scripts[name]
    self.scripts[name] = function(...)
        if prev then prev(...) end
        fn(...)
    end
end
function methods:RegisterEvent(name) events[name] = self end
function methods:UnregisterEvent(name) events[name] = nil end
function methods:IsShown() return not self.hidden end
function methods:IsVisible() return self:IsShown() and (not self.parent or self.parent:IsVisible()) end
function methods:Show()
    if not self.hidden then return end
    self.hidden = nil
    if self.scripts.OnShow then self.scripts.OnShow(self) end
end
function methods:Hide()
    if self.hidden then return end
    self.hidden = true
    if self.scripts.OnHide then self.scripts.OnHide(self) end
end
local function fire(name)
    local frame = assert(events[name], name)
    frame.scripts.OnEvent(frame, name)
end

UIParent = CreateFrame("Frame")
WorldMapFrame = CreateFrame("Frame")
WorldMapButton = CreateFrame("Button", nil, WorldMapFrame)
WorldMapFrame:Hide()
GameTooltip = CreateFrame("GameTooltip")
DEFAULT_CHAT_FRAME = CreateFrame("Frame")
SlashCmdList = {}
STANDARD_TEXT_FONT = "font"
GetMapZones, SetRaidTargetIconTexture, GetItemInfo, GetItemIcon = noop, noop, noop, noop
UIDropDownMenu_Initialize, UIDropDownMenu_SetWidth, UIDropDownMenu_SetText = noop, noop, noop
function GetItemQualityColor() return 1, 1, 1 end
function GetAchievementInfo(id) return id, "Achievement", 10, false end
local area, location, instance = "Ogrimmar", "Ragefire Chasm", "party"
function GetMapInfo() return area end
function GetRealZoneText() return location end
GetZoneText = GetRealZoneText
function IsInInstance() return instance ~= nil, instance end
function GetInstanceInfo() return location, instance, 1 end

local function retained()
    collectgarbage("collect")
    collectgarbage("collect")
    return collectgarbage("count")
end
local base, start = retained(), #frames
local function report(stage)
    print(("%-32s %8.1f KiB  %5d UI objects"):format(stage, retained()-base, #frames-start))
end
for line in io.lines(directory .. "AzerothRoutes.toc") do
    if line:match("%.lua$") then dofile(directory .. line) end
end
report("Add-on loaded")
fire("PLAYER_LOGIN")
assert(not AzerothRouteInstances:Active())
report("Login inside, maps off")
local function visit(name, kind)
    WorldMapFrame:Hide()
    location, instance = name, kind
    fire("PLAYER_ENTERING_WORLD")
end
visit("Orgrimmar")
report("Outdoors")
area = "Kalimdor"
WorldMapFrame:Show()
local count = 0
for _, pin in ipairs(frames) do
    if pin.point and pin:IsVisible() then count = count + 1 end
end
assert(count > 0, "Empty continent map")
report("Kalimdor, " .. count .. " pins")
area = "Ashenvale"
fire("WORLD_MAP_UPDATE")
report("Ashenvale")
for _, pin in ipairs(frames) do
    if pin.point and pin.point[3] == "Blackfathom Deeps" and pin:IsVisible() then
        pin.scripts.OnClick(pin, "MiddleButton")
        break
    end
end
assert(AzerothRouteInstanceMap:Previewing())
report("Blackfathom Deeps preview")
WorldMapFrame:Hide()
assert(not AzerothRouteInstanceMap:Previewing())
report("Preview closed")
visit("Ragefire Chasm", "party")
report("Inside again, maps off")

local function loot(name)
    for _, pin in ipairs(frames) do
        if pin.boss and pin.boss[1] == name and pin:IsVisible() then
            pin.scripts.OnClick(pin, "RightButton")
            assert(AzerothRoutesLootWindow:IsVisible())
            return
        end
    end
    error("No visible boss pin for " .. name)
end
local function run(log)
    visit("Ragefire Chasm", "party")
    assert(AzerothRouteInstances:Active())
    WorldMapFrame:Show()
    log("Ragefire Chasm, maps on")
    loot("Taragaman the Hungerer")
    log("Taragaman loot")
    loot("Jergosh the Invoker")
    log("Jergosh loot")
    AzerothRouteLoot:Close()
    log("Loot closed")
    visit("Orgrimmar")
    visit("Karazhan", "raid")
    WorldMapFrame:Show()
    log("Karazhan")
    loot("Attumen the Huntsman")
    log("Attumen loot")
    visit("Orgrimmar")
    assert(not AzerothRouteInstances:Active())
    assert(not AzerothRoutesLootWindow:IsShown())
    log("Outside again")
end
AzerothRoutesSettings.internalMaps = true
run(report)
for i = 1, 10 do run(noop) end
report("After 10 more cycles")
