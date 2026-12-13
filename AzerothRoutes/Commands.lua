local commands = {}
AzerothRouteCommands = commands
local bindings
local continents = {ek = "Azeroth", kalimdor = "Kalimdor", outland = "Expansion01"}
local actions = {redo = true, done = true, auto = true}
-- The client and players use several names for the same entrance.
commands.NameAliases = {
    ["magisters' terrace"] = {"magister's terrace", "magistrate's terrace"},
    ["the eye"] = {"tempest keep"},
    ["the battle for mount hyjal"] = {"mount hyjal", "hyjal summit"},
}
local aliasTargets = {}
for name, aliases in pairs(commands.NameAliases) do
    for _, alias in ipairs(aliases) do aliasTargets[alias] = name end
end

local function say(text)
    DEFAULT_CHAT_FRAME:AddMessage(text)
end

local function help()
    say("Azeroth Routes — /aroute (or /kroute). No argument opens your continent map.")
    say("next: open your next stop. [ek|kalimdor|outland] [next|#]: browse a continent or numbered pin.")
    say('redo "name": reopen. done "name": mark complete. auto "name": use achievement credit.')
    say('Example: /aroute redo "Ragefire Chasm". Use a wing name for one wing, or zone "Durotar" for exploration.')
    say("filter all|none|dungeons|raids|exploration: choose a preset. options: combine categories.")
    say("expansion all|none|classic|tbc|wrath: choose expansions to track. Use options to combine them.")
    say("show / hide / toggle: show or hide tracking. help: show these commands.")
end

local function normalize(name)
    return name:lower():gsub("’", "'"):gsub(" · ", " "):gsub("%s+", " "):match("^%s*(.-)%s*$")
end

local function namedStop(key, query, action)
    query = aliasTargets[query] or query
    local full, base, places = {}, {}, {}
    for routeKey, route in pairs(AzerothRouteData) do
        if not key or key == routeKey then
            for n = 1, route.numbered do
                local point = route.stops[n]
                local label = normalize(point[3])
                local bucket
                if point[4] == "portal" or point[4] == "raid" then
                    local dungeon = normalize(point[3]:match("^(.-) · ") or point[3])
                    if query == label then bucket = full
                    elseif query == dungeon or query == dungeon:gsub("^the ", "")
                        or (query == "dire maul" and dungeon:match("^dire maul ")) then bucket = base end
                elseif point[4] == "explore" and query == label then
                    bucket = places
                end
                if bucket then bucket[#bucket + 1] = {routeKey, n, point[3]} end
            end
        end
    end
    -- Prioritize the selected expansions when the same name occurs more than once.
    -- An unambiguous explicit override also works while tracking a different expansion.
    local expansions = bindings.getExpansions()
    local group = #full > 0 and full or (#base > 0 and base or places)
    local matches = group
    for _, bucket in ipairs({full, base, places}) do
        local eligible = {}
        for _, match in ipairs(bucket) do
            local point = AzerothRouteData[match[1]].stops[match[2]]
            if expansions[AzerothRoutePointer:Expansion(match[1], point)] then eligible[#eligible + 1] = match end
        end
        if #eligible > 0 then
            matches, group = eligible, bucket
            break
        end
    end
    if #matches == 1 then
        bindings.setStop(matches[1][1], matches[1][2], action)
    elseif group == base and #matches > 1 then
        -- A dungeon name covers every numbered wing or entrance. A full wing name
        -- above selects just that entrance.
        bindings.setDungeon(matches, action, query)
    elseif #matches == 0 then
        say('No objective named "'..query..'". Use /aroute options to browse names.')
    else
        local names = {}
        for _, match in ipairs(matches) do
            local point = AzerothRouteData[match[1]].stops[match[2]]
            local label = point[3]:gsub(" · ", " ")
            if group == places then label = label.." ("..AzerothRouteData[match[1]].zones[point[2]][1]..")" end
            names[#names + 1] = label
        end
        table.sort(names)
        say("Choose a full name or use /aroute options: "..table.concat(names, ", ")..".")
    end
end

local function namedZone(key, query, action)
    for routeKey, route in pairs(AzerothRouteData) do
        if not key or key == routeKey then
            for file, zone in pairs(route.zones) do
                if normalize(zone[1]) == query or normalize(file) == query then
                    bindings.setZone(routeKey, zone[1], action)
                    return
                end
            end
        end
    end
    say('No route zone named "'..query..'".')
end

local function readName(value)
    return value:match('^"([^"]+)"$') or value:match('^([^"]+)$')
end

function commands.Bind(callbacks)
    bindings = callbacks
end

SLASH_AZEROTHROUTES1 = "/aroute"
SLASH_AZEROTHROUTES2 = "/kroute"
SlashCmdList.AZEROTHROUTES = function(input)
    local arg = normalize(input or "")
    if arg == "help" or not bindings then help(); return end
    if arg == "options" then AzerothRouteOptions.Open(); return end
    if arg == "show" or arg == "hide" or arg == "toggle" then bindings.visibility(arg); return end
    local filter = arg:match("^filter%s+(%a+)$")
    if filter == "all" or filter == "none" or filter == "dungeons" or filter == "raids" or filter == "exploration" then bindings.setFilter(filter); return end

    local expansion = arg:match("^expansion%s+(%a+)$")
    if expansion == "all" or expansion == "none" or expansion == "classic" or expansion == "tbc" or expansion == "wrath" then
        bindings.setExpansions(expansion)
        return
    end

    local word, rest = arg:match("^(%S*)%s*(.-)$")
    local key = continents[word]
    local value = key and rest or arg
    local action, argument = value:match("^(%a+)%s+(.+)$")
    if action and actions[action] then
        local zone = argument:match("^zone%s+(.+)$")
        local name = readName(zone or argument)
        if not name or name == "" then help(); return end
        if zone then namedZone(key, name, action); return end
        if not argument:match("^%d+$") then namedStop(key, name, action); return end
        -- Older macros may still address a pin by continent and number.
        local n = tonumber(argument)
        key = key or bindings.getContinent()
        if key and n >= 1 and n <= AzerothRouteData[key].numbered then
            if AzerothRouteData[key].stops[n][4] == "deferred" then say("This dungeon is skipped in this version."); return end
            bindings.setStop(key, n, action)
        else say("Choose an objective by name or a valid pin on a route continent.") end
        return
    end
    local n = value:match("^%d+$") and tonumber(value)
    if not n and value ~= "" and value ~= "next" then help(); return end
    key = key or bindings.getContinent()
    if not key then say("Use /aroute ek, /aroute kalimdor or /aroute outland to browse from here."); return end
    if n and (n < 1 or n > AzerothRouteData[key].numbered) then help(); return end
    if n and AzerothRouteData[key].stops[n][4] == "deferred" then say("This dungeon is skipped in this version."); return end
    bindings.browse(key, n, value == "next")
end
