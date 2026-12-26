-- Build 12340 repeat credit. Positive IDs are creatures, negative IDs are
-- scripted encounter spells and statistics count the character's clears.
local rules = {
    Expansion01 = {
        [1] = {17308, 17536, 17537}, -- Heroic Ramparts requires Omor, Nazan and Vazruden.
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
        [271] = {26529, 26530, 26532, -58630, statistics = {1515}}, -- The Culling of Stratholme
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
    -- The build 12340 Statistics tab counts these final encounters separately
    -- by difficulty and raid size. The IDs also cover vehicle and scripted fights.
    Northrend = {
        [132] = {15990, statistics = {1377, 1390}}, -- Kel'Thuzad
        [133] = {23980, statistics = {1504}}, -- Ingvar (undead)
        [134] = {26861, statistics = {1514}}, -- King Ymiron
        [135] = {26632, statistics = {1508}}, -- The Prophet Tharon'ja
        [136] = {29306, statistics = {1510}}, -- Gal'darah
        [137] = {27978, statistics = {1511}}, -- Sjonnir the Ironshaper
        [138] = {28923, statistics = {1512}}, -- Loken
        [139] = {33288, statistics = {2869, 2883}}, -- Yogg-Saron
        [140] = {35451, statistics = {4027}}, -- The Black Knight
        [141] = {34564, statistics = {4045, 4047}}, -- Anub'arak (Grand Crusader)
        [142] = {36502, statistics = {4716}}, -- Devourer of Souls
        [143] = {36658, statistics = {4721}}, -- Scourgelord Tyrannus
        [144] = {-72830, statistics = {4727}}, -- Escape from the Lich King
        [145] = {36597, statistics = {4686, 4688}}, -- The Lich King
        [146] = {31134, statistics = {1509}}, -- Cyanigosa
        [147] = {38433, statistics = {4657, 4658}}, -- Toravon the Ice Watcher
        [148] = {29120, statistics = {1506}}, -- Anub'arak (Azjol-Nerub)
        [149] = {29311, statistics = {1507}}, -- Herald Volazj
        [150] = {28860, statistics = {1392, 1393}}, -- Sartharion
        [151] = {39863, statistics = {4822, 4823}}, -- Halion
        [152] = {26723, statistics = {1505}}, -- Keristrasza
        [153] = {27656, statistics = {1513}}, -- Ley-Guardian Eregos
        [154] = {28859, statistics = {1391, 1394}}, -- Malygos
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
local function isHeroic(kind, difficulty, playerDifficulty, isDynamic)
    if kind == 'party' then return difficulty == 2 end
    if kind ~= 'raid' then return false end
    -- The Wrath minimap uses the live mode in dynamically switchable raids.
    if isDynamic and isDynamic ~= 0 and playerDifficulty ~= nil then return playerDifficulty == 1 end
    return difficulty == 3 or difficulty == 4
end

local function heroicInstance()
    local _, kind, difficulty, _, _, playerDifficulty, isDynamic = GetInstanceInfo()
    return isHeroic(kind, difficulty, playerDifficulty, isDynamic)
end

local function recordStop(stop, criterion)
    if AzerothRouteCredit[stop.key][stop.number].heroic and not heroicInstance() then return false end
    local attempt = progress.DungeonAttempt(stop.key, stop.number)
    if not attempt then return false end
    -- A first clear needs the native full achievement, including optional bosses.
    -- Only an already credited Northrend farm run can finish on its final encounter.
    if stop.key == 'Northrend' and attempt.startedOpen ~= false then return false end
    local required = stop.required
    attempt[criterion] = true
    for _, needed in ipairs(required) do
        if not attempt[needed] then return false end
    end
    return progress.FinishInstanceRepeat(stop.key, stop.number)
end

local function record(criterion)
    local completed = false
    for _, stop in ipairs(byCriterion[criterion]) do
        if recordStop(stop, criterion) then completed = true end
    end
    return completed
end

local runs = {IsHeroic = isHeroic}
AzerothRouteDungeonRuns = runs

local function clearCount(id)
    local value = GetStatistic(id)
    if type(value) == 'number' then return value end
    if type(value) ~= 'string' then return end
    if value:match('^%d+$') then return tonumber(value) end
    -- The client may format large counters with a localized thousands separator.
    -- Use its numeric criterion for those values. An empty or unavailable counter
    -- supplies no baseline and cannot finish a repeat.
    if not value:find('%d') or not GetAchievementNumCriteria or not GetAchievementCriteriaInfo then return end
    local count
    for i = 1, GetAchievementNumCriteria(id) or 0 do
        local _, _, _, quantity = GetAchievementCriteriaInfo(id, i)
        if type(quantity) == 'number' then count = math.max(count or 0, quantity) end
    end
    return count
end

function runs.CheckClearStatistic(key, number, attempt)
    local rule = rules[key] and rules[key][number]
    if not rule or not rule.statistics or type(GetStatistic) ~= 'function' then return false end
    if type(attempt.statistics) ~= 'table' then attempt.statistics = {} end
    for _, id in ipairs(rule.statistics) do
        local count = clearCount(id)
        if count then
            local before = attempt.statistics[id]
            if type(before) == 'number' and count > before then return true end
            if before == nil then attempt.statistics[id] = count end
        end
    end
    return false
end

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
    [31211] = 26529, [31212] = 26530, [31215] = 26532, [31217] = 26533,
    [30061] = 15990, [31674] = 23980, [30788] = 26861, [31360] = 26632,
    [31368] = 29306, [31386] = 27978, [31538] = 28923, [33955] = 33288,
    [35490] = 35451, [35615] = 34564, [35616] = 34564, [37677] = 36502,
    [36938] = 36658, [39167] = 36597, [39168] = 36597, [31506] = 31134,
    [38462] = 38433, [31610] = 29120, [31464] = 29311, [31311] = 28860,
    [39944] = 39863, [39945] = 39863, [30540] = 26723, [31561] = 27656,
    [31734] = 28859,
}

local function creatureID(guid)
    -- Wrath's creature GUID is 0xF130 + 24-bit entry + 24-bit spawn counter.
    if type(guid) == 'string' and #guid == 18 and guid:sub(1, 6):upper() == '0XF130' then
        local id = tonumber(guid:sub(7, 12), 16)
        return normalEntry[id] or id
    end
end

-- The indoor guide uses the same build 12340 event format, but tracks
-- encounter deaths separately from permanent achievement and redo credit.
runs.CreatureID = creatureID
runs.DamageEvents = damageEvents

-- Highlight every encounter contributing to a clear, including shared pins
-- and separate wings. A required boss need not be the last boss on a map.
function runs.IsCreditBoss(instanceID, boss)
    local map = AzerothRouteInteriors[instanceID]
    if not map then return false end
    for _, npc in ipairs(boss[5]) do
        local entry = map.variants[npc] or normalEntry[npc] or npc
        if entry > 0 and byCriterion[entry] then return true end
    end
    return false
end

local function inInstance(expected)
    local inside, kind = IsInInstance()
    return inside and kind == expected
end

-- Wrath passes combat arguments directly to OnEvent, without hideCaster or raid flags.
function runs.CombatLog(_, event, source, sourceName, sourceFlags, dest, destName, destFlags, spell)
    if event == 'SPELL_CAST_SUCCESS' and spell == 72830 then
        -- In Halls of Reflection the faction escort casts this on the gunship
        -- after the party escapes. Jaina and Sylvanas have separate escort IDs.
        local leader = creatureID(source)
        if (leader == 36955 or leader == 37554) and inInstance('party') then return record(-72830) end
        return false
    end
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
