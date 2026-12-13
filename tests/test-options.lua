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
function methods:GetStringWidth() return #self.text * 6 end
function methods:SetHitRectInsets(_, right) self.hitRight = right end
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
dofile(addon .. 'Options.lua')
local p = AzerothRouteProgress
local filter = {dungeons = true, raids = true, exploration = true}
local expansions = {classic = true, tbc = true, wrath = true}
local changes = {}
p.BindOverrides({})
p.Refresh()
local widgetCount = #widgets
AzerothRouteOptions.Initialize({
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
local buttons, rows, search = {}, {}, nil
for _, w in ipairs(widgets) do
    if w.kind == 'EditBox' then search = w end
    if w.kind == 'CheckButton' then
        assert(w.hitRight == -w.caption:GetStringWidth(), 'label is clickable')
        buttons[w.caption.text] = w
    end
    if w.kind == 'Button' then
        if w.text then buttons[w.text] = w elseif w.title then rows[#rows+1] = w end
    end
end
assert(#rows == 5 and buttons.Dungeons.checked and buttons.Raids.checked and buttons.Exploration.checked)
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

local originalFilter = filter
buttons.Raids:click()
buttons.Exploration:click()
assert(originalFilter.raids and originalFilter.exploration, 'saved selection was not mutated')
assert(filter.dungeons and not filter.raids and not filter.exploration)
assert(buttons.Dungeons.checked and not buttons['Whole zones'].enabled)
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
local originalExpansions = expansions
buttons.Classic:click()
buttons.Wrath:click()
assert(originalExpansions.classic and originalExpansions.wrath, 'keeps previous expansion table intact')
assert(expansions.tbc and not expansions.classic and not expansions.wrath)
assert(not rows[1]:IsVisible(), 'Classic dungeon hidden by TBC filter')
search:SetText("magister's terrace")
assert(rows[1]:IsVisible() and rows[1].item.key == 'Azeroth' and rows[1].item.number == 3)
search:SetText('old hillsbrad')
assert(rows[1]:IsVisible() and rows[1].item.key == 'Kalimdor')
search:SetText('ramparts')
local ramparts = assert(visibleRow('Hellfire Ramparts'))
assert(ramparts.item.key == 'Expansion01' and ramparts.item.info:find('Outland • Burning Crusade', 1, true))
ramparts:click()
buttons['Mark done']:click()
assert(ramparts.state.text == 'Marked done')
search:SetText('karazhan')
assert(not rows[1]:IsVisible(), 'TBC raid hidden by Dungeons selection')
buttons.Raids:click()
assert(visibleRow('Karazhan').item.key == 'Azeroth')
search:SetText('tempest keep')
assert(visibleRow('The Eye').item.key == 'Expansion01')
buttons['Burning Crusade']:click()
assert(not rows[1]:IsVisible() and not buttons['Mark done'].enabled)
expansions = originalExpansions
AzerothRouteOptions.Refresh()
assert(buttons.Classic.checked and buttons['Burning Crusade'].checked and buttons.Wrath.checked)
buttons.Raids:click()
search:SetText('molten core')
assert(not rows[1]:IsVisible(), 'raids stay hidden in dungeons mode')
buttons.Raids:click()
assert(filter.dungeons and filter.raids and not filter.exploration, 'dungeons and raids together')
local raid = assert(visibleRow('Molten Core'))
assert(raid.item.key == 'Azeroth' and raid.item.info:match('^Raid'))
raid:click()
buttons['Reset / redo']:click(); assert(raid.state.text == 'Redo')
buttons['Mark done']:click(); assert(raid.state.text == 'Marked done')
buttons['Use achievement']:click(); assert(raid.state.text ~= 'Marked done')
buttons.Dungeons:click()
assert(visibleRow('Molten Core') and filter.raids and not filter.dungeons)
buttons.Raids:click()
assert(not (filter.dungeons or filter.raids or filter.exploration))
assert(not rows[1]:IsVisible() and not buttons['Mark done'].enabled and not buttons['Whole zones'].enabled)
search:SetText('valley of trials')
assert(not rows[1]:IsVisible())
buttons.Exploration:click()
assert(filter.exploration and visibleRow('Valley of Trials'))
buttons.Raids:click()
assert(filter.raids and filter.exploration and not filter.dungeons)
buttons['Whole zones']:click()
search:SetText('durotar')
assert(visibleRow('Durotar').item.numbers)
buttons.Classic:click()
assert(not rows[1]:IsVisible(), 'whole zones respect expansion checks')
buttons.Classic:click()
assert(visibleRow('Durotar'))
visibleRow('Durotar'):click()
buttons['Mark done']:click()
local last = changes[#changes]
assert(last[1] == 'Kalimdor' and last[2] == 'Durotar' and last[3] == 'done')
filter.exploration = false
AzerothRouteOptions.Refresh()
assert(buttons.Raids.checked and not buttons.Exploration.checked)
assert(buttons['Individual stops'].highlighted and not buttons['Mark done'].enabled)
category:Hide()
for _, row in ipairs(rows) do assert(not row.item, 'release catalog references on close') end
filter = {dungeons = true, raids = true, exploration = true}
AzerothRouteOptions.Open()
search:SetText('ragefire')
assert(visibleRow('Ragefire Chasm'), 'reopen and rebuild the catalog')
print('Passed lightweight Interface Options registration, native category checkboxes and mixed selections, raid actions, zone management and activity/expansion intersections on all three continents.')
