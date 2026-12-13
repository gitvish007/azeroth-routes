-- Repeat criteria from the build 12340 Achievement_Criteria table. Entries
-- are creature IDs, except for the spell which grants the Mal'Ganis criterion.
local rules = {
    Kalimdor = {
        [2] = {11520},              -- Taragaman the Hungerer
        [18] = {3654},              -- Mutanus the Devourer
        [93] = {4829},               -- Aku'mai
        [178] = {12201}, [180] = {12201}, -- Princess Theradras, either entrance
        [199] = {11492}, [200] = {11496}, [201] = {11501}, -- Dire Maul wings
        [212] = {4421}, [217] = {7358}, -- Razorfen Kraul and Downs
        [267] = {7267},             -- Chief Ukorz Sandscalp
        [271] = {26529, 26530, 26532, -58630}, -- The Culling of Stratholme
        [286] = {10184}, [287] = {15339}, [288] = {15727}, -- Onyxia, Ossirian, C'Thun
    },
    Azeroth = {
        [63] = {10813}, [64] = {10440}, -- Stratholme wings
        [75] = {10508, 1853},       -- Ras Frostwhisper and Darkmaster Gandling
        [90] = {4543}, [91] = {6487}, [92] = {3975}, [93] = {3976, 3977},
        [118] = {4275}, [215] = {7800}, [236] = {2748}, [244] = {9019},
        [245] = {9568, 10363},      -- Overlord Wyrmthalak and General Drakkisath
        [279] = {1716}, [290] = {639}, [321] = {5709},
        [359] = {11502}, [360] = {11583}, [361] = {14834}, -- Ragnaros, Nefarian, Hakkar
    },
}

local byCriterion = {}
for key, stops in pairs(rules) do
    for n, required in pairs(stops) do
        local stop = {key = key, number = n, required = required}
        local instanceType = AzerothRouteData[key].stops[n][4] == 'raid' and 'raid' or 'party'
        for _, criterion in ipairs(required) do
            local affected = byCriterion[criterion] or {instanceType = instanceType}
            affected[#affected + 1] = stop
            byCriterion[criterion] = affected
        end
    end
end

local progress = AzerothRouteProgress
local function record(criterion)
    local completed = false
    for _, stop in ipairs(byCriterion[criterion]) do
        local attempt = progress.DungeonAttempt(stop.key, stop.number)
        if attempt then
            attempt[criterion] = true
            local all = true
            for _, needed in ipairs(stop.required) do
                if not attempt[needed] then all = false; break end
            end
            if all then
                progress.SetOverride(stop.key, stop.number, 'done')
                completed = true
            end
        end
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

local function creatureID(guid)
    -- Wrath's creature GUID is 0xF130 + 24-bit entry + 24-bit spawn counter.
    if type(guid) == 'string' and #guid == 18 and guid:sub(1, 6):upper() == '0XF130' then
        local id = tonumber(guid:sub(7, 12), 16)
        -- Some cores expose the difficulty template in the 25-player GUID.
        return id == 36538 and 10184 or id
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
