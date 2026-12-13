-- Lua 5.1 test for repeat dungeon credit using 3.3.5a combat log arguments.
local folder = 'AzerothRoutes/'
dofile(folder..'Data.lua')
dofile(folder..'CreditData.lua')
local earned, kind = true, 'party'
function GetAchievementInfo(id) return id, 'Dungeon', 10, earned end
function IsInInstance() return kind ~= 'none', kind end
local character = {}
local function login()
    dofile(folder..'Progress.lua')
    dofile(folder..'DungeonRuns.lua')
    AzerothRouteProgress.BindOverrides(character)
    AzerothRouteProgress.Refresh()
end
local kal, ek = 'Kalimdor', 'Azeroth'
local function mode(key, n, value)
    assert(AzerothRouteProgress.SetOverride(key, n, value))
    AzerothRouteProgress.Refresh()
end
local function guid(id) return ('0xF130%06XABCDEF'):format(id) end
local function combat(event, target, sourceFlags, source, spell)
    return AzerothRouteDungeonRuns.CombatLog(12345, event, source or '0x0000000000123456',
        'party member', sourceFlags, guid(target), 'localized boss', 0x10a48, spell)
end
local function kill(id) return combat('PARTY_KILL', id, 0x514) end
local function active(key, n) return AzerothRouteProgress.Override(key, n) == 'redo' end
login()
mode(kal, 2, 'redo')
assert(active(kal, 2), 'an earned achievement alone must not complete a repeat')
assert(not combat('UNIT_DIED', 11520, nil), 'unattributed death without a group tag')
kind = 'none'
assert(not kill(11520), 'not inside a dungeon')
kind = 'pvp'
assert(not kill(11520), 'not a dungeon encounter')
kind = 'party'
assert(not combat('PARTY_KILL', 11520, 0x548), 'outsider kill')
assert(not kill(11519), 'different NPC')
combat('SPELL_DAMAGE', 11520, 0x512)
AzerothRouteDungeonRuns.ZoneChanged()
assert(not combat('UNIT_DIED', 11520), 'stale group damage after instance change')
combat('SWING_DAMAGE', 11520, 0x511)
assert(combat('UNIT_DIED', 11520), 'player or party damage followed by boss death')
assert(not kill(11520), 'duplicate event')
AzerothRouteProgress.Refresh()
assert(AzerothRouteProgress.Status(kal, 2) == 'done')
assert(not AzerothRouteProgress.Next(kal), 'no completed repeat remains in navigation')

mode(ek, 92, 'redo'); mode(ek, 93, 'redo')
assert(not kill(3977)); assert(active(ek, 92) and active(ek, 93))
login()
assert(kill(3976), 'both Cathedral bosses, persists across reload')
assert(active(ek, 92) and not active(ek, 93), 'wing isolation')
assert(kill(3975))
mode(ek, 75, 'redo')
assert(not kill(10508))
mode(ek, 75, 'redo')
assert(not kill(1853), 'new reset discarded previous run evidence')
assert(kill(10508))
mode(ek, 245, 'redo'); assert(not kill(9568))
AzerothRouteDungeonRuns.ZoneChanged()
assert(kill(10363), 'the shared Spire stop requires both wings')
mode(kal, 178, 'redo'); mode(kal, 180, 'redo'); assert(kill(12201))
assert(not active(kal, 178) and not active(kal, 180), 'one kill through a shared entrance')

mode(kal, 271, 'redo')
for _, boss in ipairs({26529, 26530, 26532}) do assert(not kill(boss)) end
assert(not kill(26533), "Mal'Ganis escapes")
assert(not combat('SPELL_CAST_SUCCESS', 26533, 0, guid(26533), 58630), 'unengaged cast')
combat('SPELL_DAMAGE', 26533, 0x512)
assert(not combat('SPELL_CAST_SUCCESS', 26533, 0, guid(26533), 52720), 'unrelated cast')
assert(combat('SPELL_CAST_SUCCESS', 26533, 0, guid(26533), 58630), 'personal group encounter credit')

earned = false
AzerothRouteProgress.Refresh()
mode(kal, 2, 'redo')
earned = true
AzerothRouteProgress.Refresh()
assert(not active(kal, 2) and AzerothRouteProgress.Status(kal, 2) == 'done', 'new achievement finishes armed dungeon')
mode(kal, 2, 'redo'); login()
assert(active(kal, 2), 'already completed achievement stays open across reload')
mode(kal, 2, 'auto')
assert(not AzerothRouteProgress.HasInstanceRepeats(), 'no repeat listener needed')
for _, stop in ipairs({{ek,359,11502}, {ek,360,11583}, {ek,361,14834},
                       {kal,286,10184}, {kal,286,36538}, {kal,287,15339}, {kal,288,15727}}) do
    local key, n, npc = unpack(stop)
    mode(key, n, 'redo')
    assert(AzerothRouteProgress.HasInstanceRepeats('raid') and not AzerothRouteProgress.HasInstanceRepeats('party'))
    kind = 'party'
    assert(not kill(npc), 'raid boss requires a raid instance')
    kind = 'raid'
    assert(not combat('UNIT_DIED', npc), 'another group has no credit')
    assert(kill(npc), 'group raid kill completes '..npc)
    assert(not AzerothRouteProgress.HasInstanceRepeats('raid'))
    assert(not kill(npc), 'duplicate raid clear')
end
mode(kal, 2, 'redo')
assert(not AzerothRouteProgress.HasInstanceRepeats('raid'))
assert(AzerothRouteProgress.HasInstanceRepeats('party'))
assert(not kill(11520), 'dungeon requires a party instance even when a redo exists')
-- An override set in standby must capture the state at selection time.
earned = false
assert(AzerothRouteProgress.SetOverride(ek, 359, 'redo'))
earned = true
AzerothRouteProgress.Refresh()
assert(AzerothRouteProgress.Override(ek,359) == nil, 'newly earned raid clear recognized at standby exit')
print('Passed automatic boss credit, all six raid repeats, correct instance types, fresh achievements, and scripted completion.')
