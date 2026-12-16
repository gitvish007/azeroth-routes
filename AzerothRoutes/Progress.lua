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
    if type(dungeonRepeats[id]) ~= 'table' then dungeonRepeats[id] = {} end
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
    if not rule.groups then return readTest(cache, rule) end
    local state = 'done'
    for _, alternatives in ipairs(rule.groups) do
        local result = anyTest(cache, alternatives)
        if result == 'open' then return result end
        if result == unknown then state = unknown end
    end
    return state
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
        local baseline = evaluate({}, AzerothRouteCredit[key][number])
        if baseline ~= unknown then dungeonRepeats[id] = {startedOpen = baseline == 'open'} end
    end
    return true
end

function progress.Refresh()
    local cache, changed = {}, false
    for key, route in pairs(AzerothRouteData) do
        local old = results[key]
        local row = {done = 0, total = 0, unknown = 0, credited = {}}
        for n = 1, route.numbered do
            local kind = route.stops[n][4]
            if kind == 'start' or kind == 'deferred' then
                row[n] = kind
            else
                local state = evaluate(cache, AzerothRouteCredit[key][n])
                -- Only a real achievement clear survives a temporarily unavailable response.
                if state == unknown and old and old.credited[n] then state = 'done' end
                if state ~= unknown then row.credited[n] = state == 'done' end
                local choice = progress.Override(key, n)
                if choice == 'redo' and instanceTypes[kind] then
                    local attempt = progress.DungeonAttempt(key, n)
                    if attempt.startedOpen == nil and state ~= unknown then
                        attempt.startedOpen = state == 'open'
                    elseif attempt.startedOpen and state == 'done' then
                        -- The character newly earned the relevant achievement or wing.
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

function progress.Status(key, number)
    if number == 0 then return 'alternate' end
    local row = results[key]
    return row and row[number] or unknown
end

-- Character credit before manual overrides. An unavailable response stays unknown.
function progress.HasEarnedCredit(key, number)
    local row = results[key]
    if row then return row.credited[number] end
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
