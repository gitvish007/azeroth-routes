-- Exercise both the stock portrait texture and the delayed creature cache.
local root = arg[1] or 'AzerothRoutes/'
for _, name in ipairs({'Data', 'DungeonRuns', 'InteriorData', 'BossStats', 'BossInfo'}) do
    dofile(root..name..'.lua')
end
local methods, created = {}, {}
local function noop() end
function CreateFrame(kind, _, parent)
    local f = setmetatable({kind=kind, parent=parent, scripts={}}, {__index=methods})
    created[kind] = f
    return f
end
function methods:CreateTexture() return CreateFrame('Texture', nil, self) end
function methods:Show() self.visible = true end
function methods:Hide() self.visible = false end
function methods:SetAlpha(a) self.alpha = a end
function methods:SetScript(event, callback) self.scripts[event] = callback end
function methods:GetScript(event) return self.scripts[event] end
function methods:HookScript(event, callback) assert(not self.scripts[event]); self:SetScript(event, callback) end
function methods:SetCreature(n)
    assert(self.visible and self.parent.visible and self.parent.parent.visible)
    assert(self.parent.alpha == 1 and not self.path, 'request must start on a visible, cleared frame')
    self.npc = n
end
function methods:ClearModel() self.npc, self.path = nil, nil end
function methods:SetCamera(index) self.camera = index end
function methods:GetModel() return self.path end
function methods:SetTexture(path) self.texture = path end
function methods:GetLeft() return self.left end
function methods:SetPoint(anchor) self.anchor = anchor end
function methods:AddLine(text) self.lines[#self.lines+1] = text end
for _, method in ipairs({'EnableMouse','ClearAllPoints','SetWidth','SetHeight','SetBackdrop',
    'SetBackdropColor','SetBackdropBorderColor'}) do methods[method] = noop end
local tip = CreateFrame('GameTooltip')
local guide = {}
function guide:Difficulty() return self.mode end
local function hover(id, mode, name)
    guide.map, guide.mode = AzerothRouteInteriors[id], mode
    if tip.scripts.OnTooltipCleared then tip.scripts.OnTooltipCleared(tip) end
    tip:Hide()
    tip.lines = {}
    for _, floor in ipairs(guide.map.floors) do
        for _, boss in ipairs(floor.bosses) do
            if boss[1] == name then
                AzerothRouteBossInfo.Add(tip,guide,boss)
                tip:Show()
                return table.concat(tip.lines, ' ')
            end
        end
    end
    error(name)
end
local omor = 'Omor the Unscarred'
local line = hover(543, 1, omor)
assert(line:find('Health  59%.8k') and line:find('Mana  12%.8k'))
local box, model = created.Frame, created.PlayerModel
assert(not model.npc, 'a tooltip is still hidden when its text is being added')
model.scripts.OnUpdate(model, .01)
assert(box.parent == tip and box.anchor == 'TOPLEFT' and model.npc == 17308)
model.path = [[Interface\Buttons\TalkToMeQuestionMark.m2]]
model.scripts.OnUpdate(model, .6)
assert(model.npc == 17308 and box.alpha == 0)
model.scripts.OnUpdate(model, .8)
assert(not box.visible and not model.npc and not model.scripts.OnUpdate)
tip.left = 340
line = hover(543, 2, omor)
assert(line:find('Health  82%.6k') and line:find('Mana  16%.5k'))
assert(box.anchor == 'TOPRIGHT' and created.PlayerModel == model)
model.scripts.OnUpdate(model, .01)
assert(model.npc == 17308)
model.scripts.OnUpdate(model, .4)
assert(model.npc == 18433, 'try the heroic variant if only it is cached')
model.path = [[Creature\Demon\Demon.m2]]
model.scripts.OnUpdate(model, .1)
assert(box.visible and model.visible and model.camera == 0 and box.alpha == 1 and not model.scripts.OnUpdate)
tip.scripts.OnHide(tip)
assert(not box.visible and not model.npc)
local camera = methods.SetCamera
function methods:SetCamera() error("missing model camera") end
hover(543, 1, omor)
model.scripts.OnUpdate(model, .01)
model.path = [[Creature\Demon\Demon.m2]]
model.scripts.OnUpdate(model, .1)
assert(not box.visible and not model.scripts.OnUpdate)
methods.SetCamera = camera
-- A rapid hover change can leave a stale mesh until the frame is visible.
hover(389, 1, 'Taragaman the Hungerer')
model.scripts.OnUpdate(model, .01)
assert(model.npc == 11520)
local previous = model.scripts.OnUpdate
hover(389, 1, 'Oggleflint')
model.path = [[Creature\Demon\Demon.m2]]
previous(model, .1)
assert(box.alpha == 0 and model.scripts.OnUpdate ~= previous)
model.scripts.OnUpdate(model, .01)
assert(not model.path and model.npc == 11517 and box.alpha == 0)
model.path = [[Creature\Trogg\Trogg.m2]]
model.scripts.OnUpdate(model, .01)
assert(box.alpha == 1 and not model.scripts.OnUpdate)
line = hover(389, 1, 'Jergosh the Invoker')
assert(box.icon.texture == [[Interface\AddOns\AzerothRoutes\Jergosh]] and box.icon.visible and not model.visible)
assert(line:find('1%.4k') and line:find('1%.7k') and not line:find('~') and not line:find('Estimated'))
local id, hp, mp = 18433, 100, 100
function UnitGUID(unit)
    if unit == 'target' then return '0xF130002D00000001' end -- unrelated target
    if unit == 'focus' then return ('0xF130%06X000001'):format(id) end
end
function UnitHealthMax(unit) assert(unit=='focus'); return hp end
function UnitPowerType() return 0 end
function UnitPowerMax(unit, power) assert(unit=='focus' and power==0); return mp end
function SetPortraitTexture(texture, unit) texture.texture = unit end
line = hover(543, 2, omor)
assert(line:find('82%.6k') and line:find('16%.5k'), 'percentages are not live max values')
hp, mp = 1777333, 54000
line = hover(543, 2, omor)
assert(line:find('Health  1%.8m') and line:find('Mana  54k') and not line:find('~'))
assert(box.visible and box.alpha == 1 and box.icon.visible and box.icon.texture == 'focus' and not model.visible)
id, hp, mp = 11518, 200, 1424
line = hover(389, 1, 'Jergosh the Invoker')
assert(line:find('Health  200') and line:find('Mana  1%.4k') and box.icon.texture == 'focus')
id, hp = 18432, 70001
function UnitPowerType() return 1 end
line = hover(543, 2, 'Vazruden and Nazan')
assert(line:find('Vazruden .*62%.7k.*Nazan .*70k') and not line:find('Mana'))
assert(box.icon.texture == 'focus')
line = hover(532, 1, 'Chess Event')
assert(line == '' and not box.visible and not box.icon.texture, 'event leaked a previous portrait or stats')
print('Passed cached and live portraits, missing models, Heroic variants and paired encounters.')
