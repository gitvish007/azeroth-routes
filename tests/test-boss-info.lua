-- Exercise both the stock portrait texture and the delayed creature cache.
local root = arg[1] or 'AzerothRoutes/'
for _, name in ipairs({'Data', 'DungeonRuns', 'InteriorData', 'IndoorTerrain', 'IndoorPaths',
                       'FloorArt', 'TransitionData', 'WrathData', 'BossStats', 'BossInfo'}) do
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
function methods:SetAlpha(a) assert(a == 1, 'model requests must remain visible') end
function methods:SetFrameLevel(level) self.level = level end
function methods:GetFrameLevel() return self.level or 1 end
function methods:SetAllPoints(target) self.allPoints = target or self.parent end
function methods:SetScript(event, callback) self.scripts[event] = callback end
function methods:GetScript(event) return self.scripts[event] end
function methods:HookScript(event, callback) assert(not self.scripts[event]); self:SetScript(event, callback) end
function methods:SetCreature(n)
    assert(self.visible and self.parent.visible and self.parent.parent.visible)
    assert(self.parent.cover.visible, 'conceal the model while loading')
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
    guide.id, guide.map, guide.mode = id, AzerothRouteInteriors[id], mode
    if tip.scripts.OnTooltipCleared then tip.scripts.OnTooltipCleared(tip) end
    tip:Hide()
    tip.lines = {}
    for _, floor in ipairs(guide.map.floors) do
        for _, boss in ipairs(floor.bosses) do
            if boss[1] == name then
                AzerothRouteBossInfo.Add(tip,guide,boss)
                tip:Show()
                return table.concat(tip.lines, ' '), boss
            end
        end
    end
    error(name)
end
local omor = 'Omor the Unscarred'
local line = hover(543, 1, omor)
assert(line:find('Health  59%.8k') and line:find('Mana  12%.8k'))
local model = created.PlayerModel
local box = model.parent
local function tick(elapsed)
    assert(box.visible and tip.visible)
    box.scripts.OnUpdate(box, elapsed)
end
local function fallback(icon)
    assert(box.visible and box.cover.visible and box.cover.level > model:GetFrameLevel())
    assert(box.icon.texture == 'Interface\\Icons\\' .. icon, box.icon.texture)
end
assert(not model.npc, 'a tooltip is still hidden when its text is being added')
tick(.01)
assert(box.parent == tip and box.anchor == 'TOPLEFT' and model.npc == 17308)
model.path = [[Interface\Buttons\TalkToMeQuestionMark.m2]]
tick(.6)
assert(model.npc == 17308)
tick(.8)
assert(not model.visible and not model.npc and not box.scripts.OnUpdate)
fallback("Achievement_Boss_OmarTheUnscarred_01")
tip.left = 340
line = hover(543, 2, omor)
assert(line:find('Health  82%.6k') and line:find('Mana  16%.5k'))
assert(box.anchor == 'TOPRIGHT' and created.PlayerModel == model)
tick(.01)
assert(model.npc == 17308)
tick(.4)
assert(model.npc == 18433, 'try the heroic variant if only it is cached')
model.path = [[Creature\DoomGuardOutland\DoomGuardOutland.m2]]
tick(.1)
assert(box.visible and model.visible and model.camera == 0 and not box.cover.visible and not box.scripts.OnUpdate)
tip.scripts.OnHide(tip)
assert(not box.visible and not model.npc and not box.icon.texture)

-- The live-map and preview examples both need an immediate image, even
-- with a cold cache or when the client cannot set the model camera.
local camera = methods.SetCamera
function methods:SetCamera() error("missing model camera") end
hover(48, 1, 'Ghamoo-ra')
fallback("Ability_Hunter_Pet_Turtle")
tick(.01)
assert(model.npc == 4887)
model.path = [[Creature\SeaTurtle\SeaTurtle.m2]]
tick(.1)
assert(not model.visible and not box.scripts.OnUpdate)
fallback("Ability_Hunter_Pet_Turtle")
methods.SetCamera = camera
local set = methods.SetCreature
function methods:SetCreature() error("creature unavailable") end
hover(389, 1, 'Taragaman the Hungerer')
tick(.01)
fallback("Spell_Shadow_SummonFelGuard")
assert(not box.scripts.OnUpdate and not model.visible)
methods.SetCreature = set
hover(389, 1, 'Taragaman the Hungerer')
tick(.01)
assert(model.npc == 11520)
model.path = [[CREATURE/FELGUARD/FelGuard.M2]]
tick(.01)
assert(not box.cover.visible and model.visible and not box.scripts.OnUpdate)

-- Simulate a late result from an abandoned request and a mesh that
-- survives ClearModel. Neither may hide the new boss's fallback.
hover(48, 1, 'Ghamoo-ra')
tick(.01)
local previous = box.scripts.OnUpdate
local clear = methods.ClearModel
function methods:ClearModel() self.npc = nil end
model.path = [[Creature\SeaTurtle\SeaTurtle.m2]]
hover(389, 1, 'Oggleflint')
previous(box, .1)
assert(box.scripts.OnUpdate ~= previous and not model.npc)
tick(.01)
assert(model.npc == 11517)
tick(.01)
fallback("Ability_Warrior_BattleShout")
methods.ClearModel = clear
model.path = [[Creature\Troglodyte\Troglodyte.mdx]]
tick(.01)
assert(model.visible and not box.cover.visible and not box.scripts.OnUpdate)
line = hover(389, 1, 'Jergosh the Invoker')
assert(box.icon.texture == [[Interface\AddOns\AzerothRoutes\Jergosh]] and box.cover.visible and not model.visible)
assert(line:find('1%.4k') and line:find('1%.7k') and not line:find('~') and not line:find('Estimated'))

-- Before any unit is available the pin must use the current visit's
-- template. In 10 Heroic, Deathwhisper's health doubles but mana stays put.
for mode, pools in ipairs({{'3.3m','3.3m'}, {'13.4m','11.2m'}, {'6.7m','3.3m'}, {'26.8m','14m'}}) do
    line = hover(631, mode, 'Lady Deathwhisper')
    assert(line:find('Health  '..pools[1]..'|r', 1, true) and line:find('Mana  '..pools[2]..'|r', 1, true), line)
end
assert(hover(631, 3, 'Lord Marrowgar'):find('Health  10.5m', 1, true))
line = hover(574, 1, 'Prince Keleseth')
assert(line:find('Health  192.2k', 1, true) and line:find('Mana  49.6k', 1, true))
line = hover(574, 2, 'Prince Keleseth')
assert(line:find('Health  417.1k', 1, true) and line:find('Mana  81.6k', 1, true))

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
assert(box.visible and box.cover.visible and box.icon.texture == 'focus' and not model.visible)
id, hp, mp = 38296, 7100000, 3500000
line = hover(631, 3, 'Lady Deathwhisper')
assert(line:find('Health  7.1m', 1, true) and line:find('Mana  3.5m', 1, true))
id, hp, mp = 11518, 200, 1424
line = hover(389, 1, 'Jergosh the Invoker')
assert(line:find('Health  200') and line:find('Mana  1%.4k') and box.icon.texture == 'focus')
id, hp = 18432, 70001
function UnitPowerType() return 1 end
line = hover(543, 2, 'Vazruden and Nazan')
assert(line:find('Vazruden .*62%.7k.*Nazan .*70k') and not line:find('Mana'))
assert(box.icon.texture == 'focus')
-- A scripted event with no creature stats still needs the start action.
-- Moving on to an ordinary boss must not expose tactics or stale hints.
local action, event = hover(532, 1, 'Chess Event')
assert(event.access and action == event[2] and action:find('king'))
assert(not box.visible and not box.icon.texture, 'event leaked a previous portrait')
local text, ordinary = hover(543, 1, omor)
assert(not ordinary.access and text:find('Health') and not text:find(ordinary[2], 1, true))
assert(not text:find(action, 1, true))
-- A single raid pin has four difficulty templates. A two-template
-- encounter in the same raid still follows raid size on Heroic.
for mode, hpText in ipairs({'17.4m', '61m', '29.5m', '103.2m'}) do
    assert(hover(631, mode, 'The Lich King'):find('Health  '..hpText, 1, true), mode)
    fallback('achievement_boss_lichking')
end
tick(.01)
tick(.4)
assert(model.npc == 39168, 'retry the correct 25 Heroic model')
assert(hover(631, 3, 'Sister Svalna'):find('Health  1.6m',1,true))
assert(hover(631, 4, 'Sister Svalna'):find('Health  4.7m',1,true))
assert(hover(631, 1, 'Gunship Battle'):find('690k') and not model.visible and not box.scripts.OnUpdate)
fallback('achievement_dungeon_hordeairship')
id, hp = 39168, 88888888
assert(hover(631, 4, 'The Lich King'):find('Health  88.9m',1,true) and box.icon.texture == 'focus')
assert(not hover(599, 1, 'Tribunal of the Ages'):find('Health') and not box.visible)

-- Preview a boss before opening loot. A live unit of the same name/ID
-- must not replace the health estimate for the labelled preview mode.
dofile(root..'LootData.lua')
dofile(root..'Loot.lua')
function AzerothRouteLoadLootData() error('hovering a skull loaded loot') end
function guide:Difficulty(boss) return AzerothRouteLoot:PreviewDifficulty(self, boss) end
id = 38296
assert(hover(631, 1, 'Lord Marrowgar'):find('Health  7m (10n)', 1, true))
line = hover(631, 1, 'Lady Deathwhisper')
assert(line:find('Health  3.3m (10n)', 1, true) and line:find('Mana  3.3m', 1, true))
local _, labels = hover(649, 1, "Twin Val'kyr"):gsub('%(10n%)', '')
assert(labels == 2)
assert(hover(603, 1, 'Flame Leviathan'):find(' (10)', 1, true))
assert(hover(249, 1, 'Onyxia'):find(' (10)', 1, true))
assert(hover(543, 1, omor):find('Health  59.8k (n)', 1, true))
assert(hover(574, 1, 'Prince Keleseth'):find('Health  192.2k (n)', 1, true))
assert(hover(556, 1, 'Anzu'):find(' (h)', 1, true))
assert(hover(604, 1, 'Eck the Ferocious'):find(' (h)', 1, true))
assert(hover(389, 1, 'Jergosh the Invoker'):find('Health  1.4k|r', 1, true))
local expected = {n=32, ['10']=6, ['10n']=3, fixed=33}
for mapID, map in pairs(AzerothRouteInteriors) do
    local mode, label = AzerothRouteLoot:PreviewDifficulty({id=mapID, map=map}, {})
    assert(mode == 1)
    label = label or 'fixed'
    expected[label] = expected[label] - 1
end
for label, count in pairs(expected) do assert(count == 0, label) end
print('Passed cached and live portraits, missing models, Heroic variants and paired encounters.')
