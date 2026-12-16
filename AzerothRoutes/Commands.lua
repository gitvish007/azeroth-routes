local commands = {}
AzerothRouteCommands = commands
local bindings
local continents = {ek = "Azeroth", kalimdor = "Kalimdor", outland = "Expansion01", northrend = "Northrend"}
local actions = {redo = true, done = true, auto = true}
-- The client and players use several names for the same entrance.
commands.NameAliases = {
    ["magisters' terrace"] = {"magister's terrace", "magistrate's terrace"},
    ["the eye"] = {"tempest keep"},
    ["the battle for mount hyjal"] = {"mount hyjal", "hyjal summit"},
    ["trial of the crusader"] = {"trial of the grand crusader"},
}
local aliasTargets = {}
for name, aliases in pairs(commands.NameAliases) do
    for _, alias in ipairs(aliases) do aliasTargets[alias] = name end
end

local function say(text)
    DEFAULT_CHAT_FRAME:AddMessage(text)
end

local function help()
    say("Azeroth Routes commands")
    say("• /aroute — Open your continent map.")
    say("• /aroute next — Open your current destination on the map.")
    say("• /aroute ek — Open the Eastern Kingdoms map.")
    say("• /aroute kalimdor — Open the Kalimdor map.")
    say("• /aroute outland — Open the Outland map.")
    say("• /aroute northrend — Open the Northrend map.")
    say("• /aroute ek next — Add next or a pin number after any continent to open that stop.")
    say("• /aroute 42 — Open pin 42 if it is tracked and unfinished.")
    say("• /aroute options — Open the route window to choose a destination or change tracking.")
    say("• /aroute filter <preset> — Track dungeons, raids, exploration, all or none.")
    say("• /aroute expansion <preset> — Select classic, tbc, wrath, all or none for instances.")
    say("• /aroute continent <preset> — Select ek, kalimdor, outland, northrend, all or none for exploration.")
    say('• /aroute redo "name" — Reopen a stop, e.g. "Ragefire Chasm".')
    say('• /aroute done "name" — Mark a stop complete.')
    say('• /aroute auto "name" — Restore achievement tracking for a stop.')
    say('• /aroute redo zone "name" — Reopen a zone’s exploration stops.')
    say('• /aroute done zone "name" — Mark a zone’s exploration complete.')
    say('• /aroute auto zone "name" — Use achievement credit for a zone.')
    say("• /aroute show — Show tracking.")
    say("• /aroute hide — Hide tracking.")
    say("• /aroute toggle — Switch tracking on or off.")
    say("• /aroute lock — Prevent dragging the tracker.")
    say("• /aroute unlock — Allow dragging the tracker.")
    say("• /aroute reset — Show the tracker at its default position.")
    say("• /aroute help — List these commands.")
end

local function normalize(name)
    return name:lower():gsub("’", "'"):gsub(" · ", " "):gsub("%s+", " "):match("^%s*(.-)%s*$")
end

local function namedStop(key, query, action)
    -- Tempest Keep is both a raid alias and an Outland exploration criterion.
    local instanceName = aliasTargets[query] or query
    local full, base, places = {}, {}, {}
    for routeKey, route in pairs(AzerothRouteData) do
        if not key or key == routeKey then
            for n = 1, route.numbered do
                local point = route.stops[n]
                local label = normalize(point[3])
                local bucket
                if point[4] == "portal" or point[4] == "raid" then
                    local dungeon = normalize(point[3]:match("^(.-) · ") or point[3])
                    if instanceName == label then bucket = full
                    elseif instanceName == dungeon or instanceName == dungeon:gsub("^the ", "")
                        or (instanceName == "dire maul" and dungeon:match("^dire maul ")) then bucket = base end
                elseif point[4] == "explore" and query == label then
                    bucket = places
                end
                if bucket then bucket[#bucket + 1] = {routeKey, n, point[3]} end
            end
        end
    end
    -- A place and its instance can share a name. Keep instance-name commands
    -- usable across activity modes; disambiguate by expansion or continent.
    local expansions = bindings.getExpansions()
    local explorationContinents = bindings.getContinents()
    local group = #full > 0 and full or (#base > 0 and base or places)
    local matches = group
    for _, bucket in ipairs({full, base, places}) do
        local eligible = {}
        for _, match in ipairs(bucket) do
            local point = AzerothRouteData[match[1]].stops[match[2]]
            if AzerothRoutePointer:Matches(match[1], point, "all", expansions, explorationContinents) then
                eligible[#eligible + 1] = match
            end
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
SlashCmdList.AZEROTHROUTES = function(input)
    local arg = normalize(input or "")
    if arg == "help" or not bindings then help(); return end
    if arg == "options" then AzerothRouteOptions.Open(); return end
    if arg == "show" or arg == "hide" or arg == "toggle" then bindings.visibility(arg); return end
    if arg == "lock" or arg == "unlock" then bindings.setLocked(arg == "lock"); return end
    if arg == "reset" then bindings.resetPosition(); return end
    local filter = arg:match("^filter%s+(%a+)$")
    if filter == "all" or filter == "none" or filter == "dungeons" or filter == "raids" or filter == "exploration" then bindings.setFilter(filter); return end

    local expansion = arg:match("^expansion%s+(%a+)$")
    if expansion == "all" or expansion == "none" or expansion == "classic" or expansion == "tbc" or expansion == "wrath" then
        bindings.setExpansions(expansion)
        return
    end

    local continent = arg:match("^continent%s+(%a+)$")
    if continent == "all" or continent == "none" or continents[continent] then
        bindings.setContinents(continent)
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
    if not key and value == "next" then bindings.browse(nil, nil, true); return end
    key = key or bindings.getContinent()
    if not key then say("Choose a continent after /aroute (ek, kalimdor, outland or northrend)."); return end
    if n and (n < 1 or n > AzerothRouteData[key].numbered) then help(); return end
    if n and AzerothRouteData[key].stops[n][4] == "deferred" then say("This dungeon is skipped in this version."); return end
    bindings.browse(key, n, value == "next")
end
