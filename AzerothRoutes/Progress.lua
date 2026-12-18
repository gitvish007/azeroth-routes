-- Query the logged-in character, independently of the inspected character or map.
local progress = {}
AzerothRouteProgress = progress
local results = {}
local unknown = 'unknown'
local overrides, dungeonRepeats
local instanceTypes = {portal = 'party', raid = 'raid'}
local instanceKeys = {}

-- Keep a saved choice attached to its objective if a route is renumbered.
local function objectiveKey(key, number)
    local route = AzerothRouteData[key]
    if not route or type(number) ~= 'number' or number < 1 or number > route.numbered then return end
    local point = route.stops[number]
    if point and (point[4] == 'explore' or instanceTypes[point[4]]) then
        return table.concat({key, point[2], point[4], point[3]}, '|')
    end
end
progress.ObjectiveKey = objectiveKey

-- Only active instances participate, including when older saves still contain
-- overrides for a deferred expansion dungeon.
for key, route in pairs(AzerothRouteData) do
    for n = 1, route.numbered do
        local kind = instanceTypes[route.stops[n][4]]
        if kind then instanceKeys[objectiveKey(key, n)] = kind end
    end
end

function progress.HasInstanceRepeats(instanceType)
    if overrides then
        for id, kind in pairs(instanceKeys) do
            if (not instanceType or kind == instanceType) and overrides[id] == 'redo' then return true end
        end
    end
    return false
end

function progress.BindOverrides(settings)
    if type(settings.overrides) ~= 'table' then settings.overrides = {} end
    if type(settings.dungeonRepeats) ~= 'table' then settings.dungeonRepeats = {} end
    overrides, dungeonRepeats = settings.overrides, settings.dungeonRepeats
    results = {}
end

function progress.ClearOverrides()
    for id in pairs(overrides) do overrides[id] = nil end
    for id in pairs(dungeonRepeats) do dungeonRepeats[id] = nil end
end

function progress.Override(key, number)
    local id = objectiveKey(key, number)
    local choice = id and overrides and overrides[id]
    if choice == 'redo' or choice == 'done' then return choice end
end

-- A character may complete the two Blackrock Spire wings on separate visits.
function progress.DungeonAttempt(key, number)
    local id = objectiveKey(key, number)
    if not id or not overrides or overrides[id] ~= 'redo'
       or not instanceKeys[id] then return end
    local attempt = dungeonRepeats[id]
    local rule = AzerothRouteCredit[key][number]
    local heroic = rule and rule.heroic ~= nil
    if type(attempt) ~= 'table' or (heroic and attempt.heroic ~= true) then
        -- Older attempts may contain Normal kills and a Normal achievement baseline.
        dungeonRepeats[id] = {heroic = heroic or nil}
    end
    return dungeonRepeats[id]
end

local function readAchievement(cache, id)
    if cache[id] then return cache[id] end
    local entry = {state = unknown}
    cache[id] = entry
    if type(GetAchievementInfo) == 'function' then
        local returned, _, _, completed = GetAchievementInfo(id)
        if returned == id then entry.state = completed and 'done' or 'open' end
    end
    return entry
end

local function readTest(cache, test)
    local id, criterion = test[1], test[2]
    local entry = readAchievement(cache, id)
    if not criterion or entry.state ~= 'open' then return entry.state end
    if not entry.criteria then
        entry.criteria = {}
        if type(GetAchievementNumCriteria) == 'function' and type(GetAchievementCriteriaInfo) == 'function' then
            for i = 1, GetAchievementNumCriteria(id) or 0 do
                local _, _, done, _, _, _, _, _, _, criteriaID = GetAchievementCriteriaInfo(id, i)
                if criteriaID then entry.criteria[criteriaID] = done and 'done' or 'open' end
            end
        end
    end
    return entry.criteria[criterion] or unknown
end

local function anyTest(cache, alternatives)
    local state = 'open'
    for _, test in ipairs(alternatives) do
        local result = readTest(cache, test)
        if result == 'done' then return result end
        if result == unknown then state = unknown end
    end
    return state
end

local function evaluate(cache, rule)
    if not rule then return unknown end
    if rule.Horde then
        local faction = UnitFactionGroup and UnitFactionGroup('player')
        if rule[faction] then return readTest(cache, rule[faction]) end
        return anyTest(cache, {rule.Horde, rule.Alliance})
    end
    if not rule.groups then return readTest(cache, rule) end
    local state = 'done'
    for _, alternatives in ipairs(rule.groups) do
        local result = anyTest(cache, alternatives)
        if result == 'open' then return result end
        if result == unknown then state = unknown end
    end
    return state
end

local function difficultyStatus(cache, rule, previous)
    local state = evaluate(cache, rule)
    if state == unknown and previous == 'done' then return 'done' end
    return state
end

local function characterStatus(cache, key, number, old)
    local rule = AzerothRouteCredit[key][number]
    local heroicRule = rule and rule.heroic
    if heroicRule and AzerothRouteData[key].stops[number][4] == 'portal' then
        local normal = difficultyStatus(cache, rule.normal, old and old.normal[number])
        local heroic = difficultyStatus(cache, heroicRule, old and old.heroic[number])
        if normal == unknown or heroic == unknown then return unknown, normal, heroic end
        if normal == heroic then return normal, normal, heroic end
        return 'partial', normal, heroic
    end
    local previous = old and old.native[number]
    local state = difficultyStatus(cache, heroicRule or rule, previous)
    if heroicRule and state == 'open' then
        local normal = evaluate(cache, rule.normal)
        if normal == 'done' or (normal == unknown and previous == 'partial') then return 'partial' end
    end
    return state
end

local function checkClearStatistic(key, number, attempt)
    local runs = AzerothRouteDungeonRuns
    return runs and runs.CheckClearStatistic and runs.CheckClearStatistic(key, number, attempt)
end

function progress.SetOverride(key, number, mode)
    if not overrides or (mode ~= 'redo' and mode ~= 'done' and mode ~= 'auto') then return false end
    local id = objectiveKey(key, number)
    if not id then return false end
    dungeonRepeats[id] = nil
    if mode == 'auto' then overrides[id] = nil else overrides[id] = mode end
    if mode == 'redo' and instanceKeys[id] then
        -- Standby may defer the next full scan until leaving the instance.
        -- Snapshot just this objective so a newly awarded clear is distinguishable
        -- from one the character had already earned when the repeat began.
        local baseline = characterStatus({}, key, number, results[key])
        local attempt = progress.DungeonAttempt(key, number)
        if baseline ~= unknown then attempt.startedOpen = baseline ~= 'done' end
        checkClearStatistic(key, number, attempt)
    end
    return true
end

-- A repeat kill on Heroic does not prove the separate Normal achievement.
-- Check just this dungeon during standby, including repeats saved by older versions.
function progress.FinishInstanceRepeat(key, number)
    local rule = AzerothRouteCredit[key][number]
    if rule.heroic and AzerothRouteData[key].stops[number][4] == 'portal'
       and characterStatus({}, key, number, results[key]) ~= 'done' then return false end
    return progress.SetOverride(key, number, 'done')
end

function progress.Refresh()
    local cache, changed = {}, false
    for key, route in pairs(AzerothRouteData) do
        local old = results[key]
        local row = {done = 0, total = 0, unknown = 0, native = {}, normal = {}, heroic = {}}
        for n = 1, route.numbered do
            local kind = route.stops[n][4]
            if kind == 'start' or kind == 'deferred' then
                row[n] = kind
            else
                local state, normal, heroic = characterStatus(cache, key, n, old)
                row.native[n] = state
                if normal then
                    row.normal[n], row.heroic[n] = normal, heroic
                    if old and (normal ~= old.normal[n] or heroic ~= old.heroic[n]) then changed = true end
                end
                local choice = progress.Override(key, n)
                if choice == 'redo' and instanceTypes[kind] then
                    local attempt = progress.DungeonAttempt(key, n)
                    local freshClear = checkClearStatistic(key, n, attempt)
                    if normal and (state == 'partial' or state == 'open') then
                        -- A saved Heroic-only baseline may still need Normal.
                        attempt.startedOpen = true
                    elseif attempt.startedOpen == nil and state ~= unknown then
                        attempt.startedOpen = state ~= 'done'
                    end
                    if state == 'done' and (attempt.startedOpen or freshClear) then
                        progress.SetOverride(key, n, 'auto')
                        choice = nil
                    end
                end
                if choice == 'redo' then state = 'open'
                elseif choice == 'done' then state = 'done' end
                if not old or old[n] ~= state then changed = true end
                row[n] = state
                row.total = row.total + 1
                if state == 'done' then
                    row.done = row.done + 1
                else
                    if not row.first then row.first = n end
                    if state == unknown then row.unknown = row.unknown + 1 end
                end
            end
        end
        results[key] = row
    end
    return changed
end

function progress.DungeonDifficulties(key, number)
    local row = results[key]
    if row then return row.normal[number], row.heroic[number] end
end

function progress.Status(key, number)
    if number == 0 then return 'alternate' end
    local row = results[key]
    return row and row[number] or unknown
end

function progress.CanMakeCurrent(key, number)
    local id = objectiveKey(key, number)
    if not id then return false end
    if instanceKeys[id] then return true end
    local choice = progress.Override(key, number)
    return choice == 'redo' or (choice ~= 'done' and progress.Status(key, number) ~= 'done')
end

-- Character credit before manual overrides. An unavailable response stays unknown.
function progress.HasEarnedCredit(key, number)
    local row = results[key]
    local state = row and row.native[number]
    if state and state ~= unknown then return state == 'done' end
end

function progress.Next(key)
    local row = results[key]
    return row and row.first
end

function progress.Counts(key)
    local row = results[key]
    if row then return row.done, row.total, row.unknown end
    return 0, 0, 0
end
