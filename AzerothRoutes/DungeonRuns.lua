-- Repeat criteria from the build 12340 Achievement_Criteria table. Entries
-- are creature IDs, except for the spell which grants the Mal'Ganis criterion.
local rules = {
    Expansion01 = {
        -- Normal Ramparts credits Omor; heroic also requires Nazan and Vazruden.
        [1] = {17308, heroic = {17308, 17536, 17537}},
        [2] = {17377}, [3] = {16808}, [4] = {17257}, -- Keli'dan, Kargath, Magtheridon
        [5] = {17942}, [6] = {17882}, [7] = {17798}, [8] = {21212}, -- Coilfang
        [9] = {18344}, [10] = {18373}, [11] = {18473}, [12] = {18708}, -- Auchindoun
        [13] = {22917}, -- Illidan Stormrage
        [14] = {19220}, [15] = {17977}, [16] = {20912}, [17] = {19622}, -- Tempest Keep
        [18] = {19044}, -- Gruul the Dragonkiller
    },
    Kalimdor = {
        [2] = {11520},              -- Taragaman the Hungerer
        [18] = {3654},              -- Mutanus the Devourer
        [93] = {4829},               -- Aku'mai
        [178] = {12201}, [180] = {12201}, -- Princess Theradras, either entrance
        [199] = {11492}, [200] = {11496}, [201] = {11501}, -- Dire Maul wings
        [212] = {4421}, [217] = {7358}, -- Razorfen Kraul and Downs
        [267] = {7267},             -- Chief Ukorz Sandscalp
        [269] = {18096}, [270] = {17881}, -- Epoch Hunter and Aeonus
        [271] = {26529, 26530, 26532, -58630}, -- The Culling of Stratholme
        [286] = {10184}, [287] = {15339}, [288] = {15727}, -- Onyxia, Ossirian, C'Thun
        [289] = {17968}, -- Archimonde
    },
    Azeroth = {
        [3] = {24664}, -- Kael'thas in Magisters' Terrace
        [63] = {10813}, [64] = {10440}, -- Stratholme wings
        [75] = {10508, 1853},       -- Ras Frostwhisper and Darkmaster Gandling
        [90] = {4543}, [91] = {6487}, [92] = {3975}, [93] = {3976, 3977},
        [118] = {4275}, [215] = {7800}, [236] = {2748}, [244] = {9019},
        [245] = {9568, 10363},      -- Overlord Wyrmthalak and General Drakkisath
        [279] = {1716}, [290] = {639}, [321] = {5709},
        [359] = {11502}, [360] = {11583}, [361] = {14834}, -- Ragnaros, Nefarian, Hakkar
        [362] = {15690}, [363] = {23863}, [364] = {25315}, -- Malchezaar, Zul'jin, Kil'jaeden
    },
}

local byCriterion = {}
for key, stops in pairs(rules) do
    for n, required in pairs(stops) do
        local stop = {key = key, number = n, required = required}
        local instanceType = AzerothRouteData[key].stops[n][4] == 'raid' and 'raid' or 'party'
        -- In build 12340 heroic Ramparts is a superset of its normal kill criteria.
        for _, criterion in ipairs(required.heroic or required) do
            local affected = byCriterion[criterion] or {instanceType = instanceType}
            affected[#affected + 1] = stop
            byCriterion[criterion] = affected
        end
    end
end

local progress = AzerothRouteProgress
local function recordStop(stop, criterion)
    local attempt = progress.DungeonAttempt(stop.key, stop.number)
    if not attempt then return false end
    local required = stop.required
    if required.heroic then
        local _, _, difficulty = GetInstanceInfo()
        if difficulty == 2 then required = required.heroic
        elseif criterion ~= required[1] then return false end
    end
    attempt[criterion] = true
    for _, needed in ipairs(required) do
        if not attempt[needed] then return false end
    end
    return progress.SetOverride(stop.key, stop.number, 'done')
end

local function record(criterion)
    local completed = false
    for _, stop in ipairs(byCriterion[criterion]) do
        if recordStop(stop, criterion) then completed = true end
    end
    return completed
end

local runs = {}
AzerothRouteDungeonRuns = runs
local engaged = {}
local damageEvents = {SWING_DAMAGE = true, RANGE_DAMAGE = true, SPELL_DAMAGE = true,
                      SPELL_PERIODIC_DAMAGE = true, DAMAGE_SHIELD = true, DAMAGE_SPLIT = true}

function runs.ZoneChanged()
    engaged = {}
end

-- Wrath cores may report the alternate creature_template.difficulty_entry_1
-- in a heroic creature GUID. Normalize this before checking group kill evidence.
local normalEntry = {
    [36538] = 10184, -- Onyxia (25-player)
    [18433] = 17308, [18432] = 17536, [18434] = 17537, -- Hellfire Ramparts
    [18607] = 17377, [20597] = 16808, [19894] = 17942, [20184] = 17882,
    [20633] = 17798, [20266] = 18344, [20306] = 18373, [20706] = 18473,
    [20657] = 18708, [21537] = 19220, [21582] = 17977, [21601] = 20912,
    [20531] = 18096, [20737] = 17881, [24857] = 24664,
}

local function creatureID(guid)
    -- Wrath's creature GUID is 0xF130 + 24-bit entry + 24-bit spawn counter.
    if type(guid) == 'string' and #guid == 18 and guid:sub(1, 6):upper() == '0XF130' then
        local id = tonumber(guid:sub(7, 12), 16)
        return normalEntry[id] or id
    end
end

local function inInstance(expected)
    local inside, kind = IsInInstance()
    return inside and kind == expected
end

-- Wrath passes combat arguments directly to OnEvent, without hideCaster or raid flags.
function runs.CombatLog(_, event, source, sourceName, sourceFlags, dest, destName, destFlags, spell)
    if event == 'SPELL_CAST_SUCCESS' and spell == 58630 and creatureID(source) == 26533 then
        -- Mal'Ganis escapes. His scripted self-cast supplies the final criterion.
        if engaged[source] and inInstance('party') then return record(-58630) end
        return false
    end
    local damage = damageEvents[event]
    if not damage and event ~= 'PARTY_KILL' and event ~= 'UNIT_DIED' then return false end
    local npc = creatureID(dest)
    if not npc or (not byCriterion[npc] and npc ~= 26533) then return false end
    local expected = byCriterion[npc] and byCriterion[npc].instanceType or 'party'
    if not inInstance(expected) then return false end

    -- The three low affiliation bits identify the player, party, or raid, including pets.
    local groupSource = sourceFlags and sourceFlags % 8 ~= 0
    if damage then
        if groupSource then engaged[dest] = true end
        return false
    end
    local qualified = engaged[dest] or (event == 'PARTY_KILL' and groupSource)
    engaged[dest] = nil
    if qualified and byCriterion[npc] then return record(npc) end
    return false
end
