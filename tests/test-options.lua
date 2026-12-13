-- Exercise the Wrath Interface Options entry point, its widgets and real route catalog.
local widgets, category = {}, nil
local methods = {}
local function widget(kind)
    local w = setmetatable({kind = kind, scripts = {}, anchors = {}, enabled = true}, {__index = methods})
    widgets[#widgets + 1] = w
    return w
end
function CreateFrame(kind) return widget(kind) end
function methods:SetScript(event, callback) self.scripts[event] = callback end
function methods:SetText(text) self.text = text; if self.scripts.OnTextChanged then self.scripts.OnTextChanged(self) end end
function methods:GetText() return self.text end
function methods:SetPoint(anchor, relative, relativeAnchor, x, y) self.anchors[anchor] = {relativeAnchor, x, y} end
function methods:SetHeight(value) self.height = value end
function methods:SetWidth(value) self.width = value end
function methods:CreateFontString() return widget('FontString') end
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
function methods:IsVisible() return not self.hidden end
function methods:IsShown() return not self.hidden end
function methods:click() assert(self.enabled and self:IsVisible(), self.text); self.scripts.OnClick(self) end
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
dofile(addon .. 'Options.lua')
local p = AzerothRouteProgress
local filter, changes = 'all', {}
p.BindOverrides({})
p.Refresh()
AzerothRouteOptions.Initialize({
    getFilter = function() return filter end,
    setFilter = function(value) filter = value end,
    setStop = function(key, n, mode)
        assert(p.SetOverride(key, n, mode))
        p.Refresh()
        table.insert(changes, {key, n, mode})
    end,
    setZone = function(key, name, mode) table.insert(changes, {key, name, mode}) end,
})
assert(category.name == 'Azeroth Routes' and not category:IsVisible())
AzerothRouteOptions.Open()
category:Hide()
offscreen = true
AzerothRouteOptions.Open()
assert(category:IsVisible())
local buttons, rows, search = {}, {}, nil
for _, w in ipairs(widgets) do
    if w.kind == 'EditBox' then search = w end
    if w.kind == 'Button' then
        if w.text then buttons[w.text] = w elseif w.title then rows[#rows+1] = w end
    end
end
assert(#rows == 6 and buttons.Both.highlighted)
assert(not buttons.Previous.enabled and buttons.Next.enabled)
assert(not buttons['Mark done'].enabled)
local function visibleRow(name)
    for _, row in ipairs(rows) do
        if row:IsVisible() and row.title.text == name then return row end
    end
end
for _, w in ipairs({search, unpack(rows)}) do
    assert(w.anchors.TOPLEFT[3] == w.anchors.TOPRIGHT[3] and w.height > 0, 'consistent top anchors at a fixed height')
end
local before = rows[1].title.text
rows[1].scripts.OnMouseWheel(rows[1], -1)
assert(rows[1].title.text ~= before and buttons.Previous.enabled)
buttons.Previous:click()
assert(rows[1].title.text == before)

buttons.Dungeons:click()
assert(filter == 'dungeons' and buttons.Dungeons.highlighted and not buttons['Whole zones'].enabled)
search:SetText('ragefire')
local ragefire = assert(visibleRow('Ragefire Chasm'))
assert(not buttons.Next.enabled and not rows[2]:IsVisible())
ragefire:click()
buttons['Reset / redo']:click()
assert(changes[1][1] == 'Kalimdor' and changes[1][2] == 2 and changes[1][3] == 'redo')
assert(ragefire.state.text == 'Redo')
buttons['Mark done']:click()
assert(ragefire.state.text == 'Marked done' and changes[2][3] == 'done')
buttons['Use achievement']:click()
assert(ragefire.state.text ~= 'Marked done' and changes[3][3] == 'auto')
search:SetText("magisters' terrace")
assert(visibleRow('Magisters’ Terrace').item.key == 'Azeroth')
search:SetText('valley of trials')
assert(not rows[1]:IsVisible() and not buttons['Mark done'].enabled)
buttons.Exploration:click()
assert(filter == 'exploration' and visibleRow('Valley of Trials'))
buttons['Whole zones']:click()
search:SetText('durotar')
assert(visibleRow('Durotar').item.numbers)
visibleRow('Durotar'):click()
buttons['Mark done']:click()
assert(changes[4][1] == 'Kalimdor' and changes[4][2] == 'Durotar' and changes[4][3] == 'done')
filter = 'dungeons'
AzerothRouteOptions.Refresh()
assert(buttons.Dungeons.highlighted and buttons['Individual stops'].highlighted and not buttons['Mark done'].enabled)
print('Passed Interface Options registration, navigation, filters, search on both continents, individual and whole-zone actions, and status refresh.')
