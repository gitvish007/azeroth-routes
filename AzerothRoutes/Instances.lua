-- A run belongs to one visit to an instance. Never change route overrides or
-- award achievement credit for a checkpoint, a boss click or a floor change.
local guide = {}
AzerothRouteInstances = guide
local atlas, runs = AzerothRouteInteriors, AzerothRouteDungeonRuns
local position = AzerothRouteIndoorPosition
local livePosition
local settings, run, encounters, engaged, lockout
local names = {
    stockades = 34, stormwindstockade = 34, stormwindstockades = 34,
    sunkentemple = 109, lowerblackrockspire = 229, upperblackrockspire = 229,
    ahnqiraj = 531, battleofmounthyjal = 534, hyjalsummit = 534, mounthyjal = 534,
    tempestkeep = 550, tempestkeepeye = 550, tempestkeeptheeye = 550,
    escapefromdurnholde = 560, escapefromdurnholdekeep = 560, oldhillsbrad = 560,
    openingofdarkportal = 269, openingofthedarkportal = 269,
    coilfangreservoirserpentshrinecavern = 548, hyjalpast = 534, sunwell = 580,
    ahnqirajruins = 509, ahnqirajtemple = 531,
}
local function normalize(name)
    return (name or ""):lower():gsub("^the%s+", ""):gsub("[^a-z0-9]", "")
end
for id, map in pairs(atlas) do names[normalize(map.name)] = id end

local function instanceID(name)
    if not name or name == "" then return end
    return names[normalize(name)] or names[normalize((name:gsub(" %- .+$", "")))]
end

-- Physically distinct entrances can share a map ID. Ordinary floors can be
-- inspected freely. Choosing another wing changes the automatic boss order.
local wings = {
    [189] = {1, 2, 3, 4}, [429] = {1, 1, 3, 3, 5}, [329] = {1, 2},
    [229] = {1, 1, 3}, [349] = {1, 2, 0, 0}, -- both paths join at Poison Falls
}
local function wingFor(id, floor)
    return wings[id] and wings[id][floor] or 1
end
local function initialWing(id, stop)
    local name = normalize(stop)
    if id == 189 then
        if name:find("library") then return 2 end
        if name:find("armory") then return 3 end
        if name:find("cathedral") then return 4 end
    elseif id == 429 then
        if name:find("diremaulwest") then return 3 end
        if name:find("diremaulnorth") then return 5 end
    elseif id == 349 and name:find("purple") then return 2
    elseif id == 329 and name:find("service") then return 2
    elseif id == 229 and name:find("upperblackrock") then return 3 end
    return 1
end

-- Resolve the pin's entrance without consulting the player's location or
-- starting a visit. Use the full stop name to select the right wing.
function guide:AtlasFor(title)
    local name = title:match("^(.-) · ") or title
    return name:match("^Dire Maul ") and 429 or instanceID(name)
end

function guide:PreviewFor(stop)
    if stop[4] ~= "portal" and stop[4] ~= "raid" and stop[4] ~= "alternate" then return end
    local id = self:AtlasFor(stop[3])
    if id then return id, initialWing(id, stop[3]) end
end

function guide:Active() return run ~= nil end
function guide:MatchesInstance(name) return run and instanceID(name) == run.id end
function guide:LockoutDifficulty() return run and run.difficulty end

-- Some backports supply the numeric instance ID. Stock clients use the
-- name. Never infer the visit from the map the player is browsing.
local function liveID(name, mapID)
    return atlas[mapID] and mapID or instanceID(name)
        or instanceID(GetRealZoneText()) or instanceID(GetZoneText())
end

-- ICC and Ruby Sanctum can switch difficulty without changing the save.
-- Loot is also available with indoor guidance disabled, before a run exists.
function guide:LiveDifficulty(name)
    if not GetInstanceInfo then return end
    local current, kind, level, _, size, playerMode, dynamic, mapID = GetInstanceInfo()
    if kind ~= "party" and kind ~= "raid" then return end
    local id = instanceID(name)
    if not id or id ~= liveID(current, mapID) then return end
    local heroic = runs.IsHeroic(kind, level, playerMode, dynamic)
    if kind == "party" then return heroic and 2 or 1 end
    local large = size == 25 or (size ~= 10 and (level == 2 or level == 4))
    return (large and 2 or 1) + (heroic and 2 or 0)
end

function guide:Difficulty()
    return run and (self:LiveDifficulty(self.map.name) or run.difficulty)
end
function guide:Automatic() return run ~= nil and position.Pilot(run.id) end
function guide:Locating() return run ~= nil and position.Locating() end
function guide:Entrance() return self.targetIndex == 0 end

-- The tracker labels its destination even while the player previews
-- another floor. Use the same full name as the map's dropdown.
function guide:FloorLabel(fi)
    local floor = self.map and self.map.floors[fi]
    if not floor then return end
    if #self.map.floors == 1 then return "Main Floor" end
    return floor.name
end

-- The entrance used to start this visit survives checkpoint and kill
-- corrections. A connected interior can also have another usable exit.
function guide:ExitFloor()
    if not run then return end
    return run.manualEntrance or run.entryFloor or (self.map.floors[run.wing].entry and run.wing or 1)
end

function guide:PlayerPosition()
    if not run then return end
    local west, north, fi = position.ForRoute()
    local floor = self.map.floors[fi]
    if not floor then return end
    if not west then return fi end
    return fi, (floor.west - west) / floor.size, (floor.north - north) / floor.size,
           GetPlayerFacing and GetPlayerFacing()
end
-- Keep possible spawns visible until the run's quota is known.
-- Only actual kills get defeat markers, including both Violet Hold prisoners.
function guide:Available(boss)
    if boss.heroic and run.difficulty ~= 2 then return false end
    local group = boss.alternatives
    if group and not run.done[boss[5][1]] then
        local remaining = group.count or 1
        for _, npc in ipairs(group) do
            if run.done[npc] then remaining = remaining - 1 end
        end
        return remaining > 0
    end
    return true
end
function guide:Done(boss) return run.done[boss[5][1]] == true end
function guide:CanReset() return run ~= nil and next(run.done) == nil end

local function setEntry(wing)
    run.wing = wing
    local floor = guide.map.floors[wing].entry and wing or 1
    run.entryFloor = floor
    local point = guide.map.floors[floor].entry
    run.origin = point and {floor = floor, index = 0, x = point[1], y = point[2]}
end

local function nextTarget(defeated)
    local first, selected, final, last, remaining
    for fi, floor in ipairs(guide.map.floors) do
        local wing = wingFor(run.id, fi)
        if wing == run.wing or wing == 0 then
            for _, boss in ipairs(floor.bosses) do
                if guide:Available(boss) then
                    local key = boss[5][1]
                    -- Do not guess which opponent an event will release.
                    local required = not boss.optional and not boss.questOnly and not boss.alternatives
                    if required then last = key end
                    if boss.final then final = key end
                    if not guide:Done(boss) then
                        if not boss.questOnly then remaining = true end
                        if required and not first then first = encounters[key] end
                        if run.selected == key then selected = encounters[key] end
                    end
                end
            end
        end
    end
    -- The last progression encounter normally ends a wing.
    final = final or last
    -- The finishing kill supersedes an earlier selection. A skull chosen
    -- afterwards stays selected until killed, even through a UI reload.
    local finishingKill = defeated and (defeated[final] or not remaining)
    -- Older visits used the same field for an automatic return and a
    -- manual one. Preserve an early return but recalculate a finished run.
    if run.entrance then
        if not run.done[final] then run.manualEntrance = run.entrance end
        run.entrance = nil
    end
    if finishingKill then run.manualEntrance = nil end
    if run.manualEntrance then return run.manualEntrance, 0 end
    if selected and not finishingKill then
        return selected.floor, selected.index, selected.boss
    end
    run.selected = nil
    if not remaining or run.done[final] then
        -- Keep automatic exits separate from an explicit entrance click.
        -- Re-evaluate from confirmed kills on reload or lockout change.
        local fi, exit = AzerothRouteChooseExit(run, final, encounters[final], guide:ExitFloor())
        return fi, 0, nil, exit
    end
    if first then return first.floor, first.index, first.boss end
end

-- Copy only confirmed encounters and the chosen skull. No coordinates,
-- incomplete fights, automatic targets or entrance routes survive an exit.
local function rememberProgress()
    if not lockout then return end
    for key in pairs(run.done) do lockout.done[key] = true end
    lockout.selected = run.selected
end

-- A completed encounter can prove that a required door or event was
-- cleared, even when the realm sent no victory spell for it. Keys are
-- primary encounter IDs, never route positions or individual members.
-- See docs/simulations/encounter-progress.md for the gate evidence.
local prerequisites = {
    [33]  = {[4275]=3927, [3927]=4274}, -- Shadowfang Keep
    [43]  = {[3654]={3671,3669,3670,3673}}, -- Wailing Caverns
    [109] = {[5710]={5713,5714,5715,5717,5716,5712}}, -- Sunken Temple
    [230] = {[9019]=9938}, -- Blackrock Depths
    [289] = {[1853]={10505,11261,10901,10502,10504,10507}}, -- Scholomance
    [329] = {[10440]=10439, [10439]={10436,10437,10438}}, -- Stratholme
    [409] = {[11502]=12018, [12018]={11982,12259,12057,12264,12056,11988,12098}}, -- Molten Core
    [469] = {[11583]=14020, [14020]=12017, [11983]=12017, [12017]=13020, [13020]=12435}, -- BWL
    [531] = {[15727]=15275, [15275]=15509}, -- Temple of Ahn'Qiraj
    [532] = {[15690]=22520, [15691]=18168, [18168]=15687}, -- Karazhan
    [534] = {[17968]=17842, [17842]=17888, [17888]=17808, [17808]=17767}, -- Mount Hyjal
    [542] = {[17377]=17380, [17380]=17381}, -- Blood Furnace
    [545] = {[17798]={17797,17796}}, -- Steamvault
    [552] = {[20912]={20885,20886}}, -- Arcatraz
    [554] = {[19220]={19218,19710}}, -- Mechanar
    [555] = {[18708]=18732, [18732]=18667}, -- Shadow Labyrinth
    [564] = { -- Black Temple
        [22917]=22949, [22949]=22947, [22947]={22948,22871,23420},
        [22841]=22898, [22871]=22898, [22948]=22898, [23420]=22898, [22898]=22887,
    },
    [565] = {[19044]=18831}, -- Gruul's Lair
    [568] = {[23863]=24239, [24239]={23574,23576,23578,23577}}, -- Zul'Aman
    [580] = {[25315]=25840, [25165]=25038, [25038]=24882}, -- Sunwell Plateau
    [585] = {[24664]=24560, [24560]=24744, [24744]=24723}, -- Magisters' Terrace
    [533] = { -- Naxxramas
        [15990]=15989, [15989]={15952,16011,15928,30549}, [15952]=15953, [15953]=15956,
        [16011]=15936, [15936]=15954, [30549]=16060, [15928]=15932, [15931]=16028,
    },
    [575] = {[26861]=26693}, -- Utgarde Pinnacle
    [576] = {[26723]={26731,26763,26794}}, -- Nexus
    [578] = {[27656]=27655, [27655]=27447, [27447]=27654}, -- Oculus
    [595] = {[26533]=26532, [26532]=26530, [26530]=26529}, -- Culling of Stratholme
    [599] = {[27978]=28234}, -- Halls of Stone
    [602] = {[28923]=28546, [28546]=28587}, -- Halls of Lightning
    [603] = {[33288]=33271, [33271]={32845,32865,32906,33350}}, -- Ulduar
    [604] = {[29306]={29304,29307,29305}}, -- Gundrak
    [631] = { -- Icecrown Citadel
        [36597]={36678,37955,36853}, [36678]={36626,36627}, [37955]=37970,
        [36853]=36789, [36789]=37126, [36626]=37813, [36627]=37813,
        [37970]=37813, [37126]=37813, [37813]=37215, [37215]=36855, [36855]=36612,
    },
    [649] = {[34564]=34497, [34497]=34781, [34781]=34780, [34780]=34797}, -- Trial of the Crusader
    [650] = {[35119]=34705, [34928]=34705, [35451]=34705}, -- Trial of the Champion
    [658] = {[36658]={36494,36476}}, -- Pit of Saron
    [668] = {[36954]=38113, [38113]=38112}, -- Halls of Reflection
    [724] = {[39863]=39746, [39746]={39751,39747}}, -- Ruby Sanctum
}

-- Mark each encounter once, before following its prerequisites. The
-- recovered pins have no individual combat kills or player positions.
local function confirm(key)
    if type(key) == "table" then
        for _, required in ipairs(key) do confirm(required) end
    elseif key and encounters[key] and not run.done[key] then
        run.done[key] = true
        local rules = prerequisites[run.id]
        if rules then confirm(rules[key]) end
    end
end

local function refresh(focus, defeated)
    guide.targetFloor, guide.targetIndex, guide.boss, guide.exit = nextTarget(defeated)
    if focus and guide.targetFloor then guide.floor = guide.targetFloor end
    rememberProgress()
    AzerothRoutePointer:Instance(guide, settings.enabled)
    AzerothRouteInstanceMap:Refresh()
end

-- Return orbs and teleporters are only the first step out of some raids.
function guide:ReachedHub()
    if self.exit and self.exit.hub then
        refresh(true)
    end
end

-- The saved-instance list contains a stable identity even on clients
-- that only provide individual names during the initial lock warning.
function guide:BindLockout(key, reset)
    local now = time and time()
    local cache = settings.instanceLockouts
    local changed = false
    local expired = run.lockID and now and run.lockExpires <= now
    if expired or (run.lockID and key and run.lockID ~= key) then
        -- A relog or a reset can replace the save without an outdoor event.
        if expired then cache[run.lockID] = nil end
        run.lockID, run.lockExpires = nil, nil
        run.done, run.kills, run.selected, run.manualEntrance, engaged = {}, {}, nil, nil, {}
        changed = true
    end
    if not key then
        -- An incomplete server response alone cannot erase visit progress.
        lockout = nil
        if changed then refresh(true) end
        return
    end
    local record = cache[key]
    run.lockID, run.lockExpires = key, now + reset
    if not record or record.expires <= now then
        record = {done = {}}
        cache[key] = record
    end
    record.expires = run.lockExpires
    if lockout == record then return end
    lockout = record
    for npc, dead in pairs(record.done) do
        if dead == true and encounters[npc] and not run.done[npc] then
            confirm(npc)
            changed = true
        end
    end
    if not run.selected and not run.manualEntrance and encounters[record.selected] and not run.done[record.selected] then
        run.selected, changed = record.selected, true
    end
    if changed then refresh(true) else rememberProgress() end
end

function guide:Reset()
    if not self:CanReset() then return end
    run.done, run.kills, run.selected, run.manualEntrance, engaged = {}, {}, nil, nil, {}
    setEntry(run.wing)
    self.floor = run.wing
    refresh(true)
end

function guide:Location(saved, kind, stop, reason)
    local id, difficulty, capacity
    if kind and saved.internalMaps and GetInstanceInfo then
        local name, _, level, _, size, _, _, mapID = GetInstanceInfo()
        id = liveID(name, mapID)
        -- Login may report an instance type before its name. A later
        -- area event will resolve it without discarding saved progress.
        if not run and not id and (not name or name == "") then return end
        if name and (name:find(" - ", 1, true) or name == "Upper Blackrock Spire") then stop = name end
        difficulty = level or 1
        capacity = size
    end
    if run and run.id == id and run.difficulty == difficulty then return end
    -- A teleport can move straight between two instances without an
    -- outdoor event. Release the previous visit in either case.
    if run then
        self:StopLockouts()
        position.Stop()
        AzerothRouteInstanceMap:Close()
        AzerothRoutePointer:Instance(nil, false)
        AzerothRouteReleaseEncounters(self.map)
        self.id, self.map, self.boss, self.floor, self.targetFloor, self.targetIndex, self.exit = nil, nil, nil, nil, nil, nil, nil
        run, encounters, engaged, settings, lockout = nil, nil, nil, nil, nil
    end
    if not id then
        if not kind or saved.internalMaps then saved.instanceRun = nil end
        return
    end
    settings, self.id, self.map = saved, id, atlas[id]
    if type(saved.instanceLockouts) ~= "table" then saved.instanceLockouts = {} end
    local now = time and time() or 0
    for key, record in pairs(saved.instanceLockouts) do
        if type(record) ~= "table" or type(record.done) ~= "table"
           or type(record.expires) ~= "number" or record.expires <= now then
            saved.instanceLockouts[key] = nil
        end
    end
    run = saved.instanceRun
    if type(run) ~= "table" or run.id ~= id or run.difficulty ~= difficulty
       or (run.lockID and (type(run.lockExpires) ~= "number" or run.lockExpires <= now))
       or not self.map.floors[run.wing] or type(run.done) ~= "table" or type(run.kills) ~= "table" then
        run = {id = id, difficulty = difficulty, done = {}, kills = {}}
        saved.instanceRun = run
        setEntry(initialWing(id, stop))
    end
    encounters, engaged = {}, {}
    for fi, floor in ipairs(self.map.floors) do
        for bi, boss in ipairs(floor.bosses) do
            -- An incoming save ID can replace this visit's restored
            -- winner. Index every possible spawn for this difficulty.
            if not boss.heroic or run.difficulty == 2 then
                local info = {floor = fi, index = bi, boss = boss}
                for _, npc in ipairs(boss[5]) do encounters[npc] = info end
            end
        end
    end
    -- Repair visits saved by earlier builds before the first route is drawn.
    local rules = prerequisites[id]
    if rules then
        for proof, required in pairs(rules) do
            if run.done[proof] == true and encounters[proof] then confirm(required) end
        end
    end
    self.floor = run.wing
    position.Start(id, run, livePosition, reason or "unknown")
    self:StartLockouts(kind, capacity)
    refresh(true)
    AzerothRouteInstanceMap:Enter()
end

local function selectWing(fi)
    local wing = wingFor(run.id, fi)
    if wing == 0 or wing == run.wing then return false end
    if AzerothRouteIndoorFloors.Connected(run.id, run.wing, wing) then
        run.wing = wing
    else
        -- A different portal is the only supported way into this wing.
        setEntry(wing)
        -- Browsing a possible wing while lost is not a checkpoint.
        if not guide:Locating() then position.Anchor(run.origin) end
    end
    return true
end

function guide:Browse(fi)
    if not run or not self.map.floors[fi] then return end
    AzerothRouteInstanceMap:ManualFloor(fi)
    self.floor = fi
    -- Looking at another floor on the way out must never move the
    -- player to a different portal or restore automatic boss selection.
    if not self:Entrance() and selectWing(fi) then
        run.selected = nil
        refresh(false)
    else
        AzerothRouteInstanceMap:Refresh()
    end
end

function guide:Target(fi, bi)
    local floor = run and self.map.floors[fi]
    local boss = floor and floor.bosses[bi]
    if not boss or not self:Available(boss) or self:Done(boss) then return end
    selectWing(fi)
    run.manualEntrance = nil
    run.selected = boss[5][1]
    refresh(true)
end

function guide:TargetEntrance(fi)
    fi = fi or self:ExitFloor()
    local floor = run and self.map.floors[fi]
    if not floor or not floor.entry or not AzerothRouteIndoorFloors.Connected(run.id, run.wing, fi) then return end
    run.selected, run.manualEntrance = nil, fi
    refresh(true)
end

function guide:CanCheckpoint()
    if not run or not position.CanCorrect(self.floor) then return false end
    return not self:Automatic() or (IsShiftKeyDown and IsShiftKeyDown())
end

function guide:Checkpoint(x, y)
    if not self:CanCheckpoint() or x < 0 or x > 1 or y < 0 or y > 1 then return end
    local f = self.map.floors[self.floor]
    if (self:Automatic() or not position.ForRoute())
       and not AzerothRouteIndoorFloors.Walkable(self.id, self.floor, f.west-x*f.size, f.north-y*f.size) then return end
    run.origin = {floor = self.floor, x = x, y = y}
    position.Anchor(run.origin)
    AzerothRouteIndoorRouting.Clear()
    refresh(false)
end

-- Some encounter names in the lockout differ from the map captions.
-- A single member of a grouped pin is only a partial kill.
local encounterAliases = {
    sneed = 643, lostdwarves = 6906, ghazrilla = 7273, ramnsteinthegorger = 10439,
    silithidroyalty = 15511, maidenofthevirtue = 16457, operaevent = 18168,
    -- A named winning variant completes its shared event marker.
    crone = 18168, bigbadwolf = 18168, romuloandjulianne = 18168, wizardofoz = 18168,
    goroshthedervish = 9027, grizzle = 9027, eviscerator = 9027, okthorthebreaker = 9027,
    anubshiah = 9027, hedrumthecreeper = 9027, theldren = 9027,
    grilek = 15082, hazzarah = 15082, renataki = 15082, wushoolay = 15082,
}
local members = {
    fjolalightbane = 34497, eydisdarkbane = 34496,
    jammalantheprophet = 5710, ogomthewretched = 5711,
    dreamscythe = 5721, weaver = 5720, morphaz = 5719, hazzas = 5722,
    scarletcommandermograine = 3976, highinquisitorwhitemane = 3977,
    nekrumgutchewer = 7796, shadowpriestsezzziz = 7275, chiefukorzsandscalp = 7267, ruuzlu = 7797,
    gyth = 10339, warchiefrendblackhand = 10429, warderstilgiss = 9041, verek = 9042,
    vectus = 10432, mardukblackpool = 10433, vazrudentheherald = 17537, nazan = 17536,
}
local function killedMember(boss, id)
    run.kills[id] = true
    if not boss.any then
        for _, npc in ipairs(boss[5]) do if not run.kills[npc] then return false end end
    end
    return true
end

function guide:ImportDefeats(killed)
    if not run then return end
    local names, changed = {}, {}
    for _, name in ipairs(killed) do
        local label = normalize(name)
        local id = members[label]
        local info = encounters[id]
        if info and not self:Done(info.boss) and killedMember(info.boss, id) then
            names[info.boss[5][1]] = true
        end
        names[encounterAliases[label] or label] = true
    end
    for _, floor in ipairs(self.map.floors) do
        for _, boss in ipairs(floor.bosses) do
            local key = boss[5][1]
            if self:Available(boss) and not self:Done(boss) and (names[key] or names[normalize(boss[1])]) then
                confirm(key)
                changed[key] = true
            end
        end
    end
    if next(changed) then refresh(true, changed) end
end

local function recordDeath(id, info, combat, scripted)
    local boss, fi = info.boss, info.floor
    if not guide:Available(boss) then return end
    if not scripted and not killedMember(boss, id) then return end
    local key = boss[5][1]
    confirm(key)
    if combat and position.Encounter(fi, boss) and not guide:Automatic() then
        run.origin = {floor = fi, index = info.index, x = boss[3], y = boss[4]}
    end
    refresh(true, {[key] = true})
    -- The first kill often creates a save that did not exist on entry.
    if not lockout then guide:RequestLockout() end
end

local function encounterID(guid)
    -- Some Wrath bosses use the vehicle GUID prefix, with the same
    -- creature entry field. Keep this normalization local to visit credit.
    if type(guid) == "string" and guid:match("^0[xX][fF][15]50") then
        guid = "0xF130" .. guid:sub(7)
    end
    local id = runs.CreatureID(guid)
    if not id then return end
    -- Some realms retain Attumen's original entry after mounting.
    -- Midnight alone never completes the encounter.
    if run.id == 532 and id == 15550 then return 16152 end
    return guide.map.variants[id] or id
end

-- These encounters have a fixed pre-pull position. A short, confirmed
-- interaction range can bound the search, never establish exact X/Y.
local landmarks = {
    [11502] = true, -- Ragnaros
    [15727] = true, -- C'Thun
    [23420] = true, -- Reliquary of Souls
    [22917] = true, -- Illidan before the encounter
    [25315] = true, -- Kil'jaeden
}

function guide:CheckCorpse(unit)
    if not run or not UnitIsDead or not UnitGUID then return end
    local dead = UnitIsDead(unit)
    local corpse = dead == true or dead == 1
    if not corpse and not (CheckInteractDistance and UnitAffectingCombat and GetUnitSpeed and self:Locating()) then return end
    local id = encounterID(UnitGUID(unit))
    local info = encounters[id]
    if not info or self:Done(info.boss) then return end
    if corpse then
        recordDeath(id, info, false)
    elseif landmarks[id] and not UnitAffectingCombat(unit) and GetUnitSpeed(unit) == 0 then
        local near = CheckInteractDistance(unit, 3)
        if near == true or near == 1 then
            local f, boss = self.map.floors[info.floor], info.boss
            position.Landmark(info.floor, f.west - boss[3]*f.size, f.north - boss[4]*f.size, 25)
        end
    end
end

function guide:CombatLog(_, event, source, _, flags, dest, _, _, spell)
    if not run then return end
    if AzerothRouteIndoorMotion then AzerothRouteIndoorMotion.CombatLog(event, source, dest, spell) end
    if event == "SPELL_CAST_SUCCESS" and self.map.wrath then
        local id = AzerothRouteWrathEvents.Victory(run.id, spell, source, encounterID, engaged)
        local info = encounters[id]
        if info and not self:Done(info.boss) then recordDeath(id, info, true, true) end
        return
    end
    local damage = runs.DamageEvents[event]
    if not damage and event ~= "PARTY_KILL" and event ~= "UNIT_DIED" then return end
    local id = encounterID(dest)
    local info = encounters[id]
    if not info or self:Done(info.boss) then return end
    local party = flags and flags % 8 ~= 0
    if damage then
        if party then engaged[dest] = true end
        return
    end
    local credit = engaged[dest] or (event == "PARTY_KILL" and party)
    engaged[dest] = nil
    if credit then recordDeath(id, info, true) end
end

-- Use the same level as the stock map tiles. On terrain maps the first
-- dropdown entry is the outdoor map (bounds[0]), ahead of the indoor floors.
function guide.NativeLevel()
    local level = GetCurrentMapDungeonLevel and GetCurrentMapDungeonLevel() or 0
    if type(level) ~= "number" or not (level >= 0 and level % 1 == 0) then return end
    if level > 0 and DungeonUsesTerrainMap and DungeonUsesTerrainMap() then return level - 1 end
    return level
end

local necropolis = {1, 2, 3, 4}
function guide.NativePlans(id, level)
    if id == 533 and level == 5 then return necropolis end
    if id == 595 and level == 0 then return 1 end
    return atlas[id].native[level]
end

-- The world axes in the client data are west and north. Only use live
-- coordinates if the displayed map and floor have a known projection.
livePosition = function()
    local file = GetMapInfo and GetMapInfo()
    if not GetPlayerMapPosition or type(file) ~= "string" or file:lower() ~= guide.map.file:lower() then return end
    local level = guide.NativeLevel()
    local b = guide.map.bounds[level]
    if not b then return end
    local plans = guide.map.native and guide.NativePlans(guide.id, level)
    if guide.map.native and not plans then return end
    local x, y = GetPlayerMapPosition("player")
    if type(x) ~= "number" or type(y) ~= "number" or (x == 0 and y == 0)
       or not (x >= 0 and x <= 1 and y >= 0 and y <= 1) then return end
    return b[1] - x * b[3], b[2] - y * b[4], plans
end

function guide:Origin()
    return run and run.origin
end

-- A nil result means we have no evidence about the selected boss.
-- A live target outside the short range can contradict an apparent arrival.
function guide:TargetInRange(fi, x, y)
    if not x or not y or not run or not self.boss or not self.boss.levels or fi ~= self.targetFloor
       or not UnitGUID or not UnitIsDead or not CheckInteractDistance then return end
    local info = encounters[encounterID(UnitGUID("target"))]
    if not info or info.boss ~= self.boss then return end
    local dead = UnitIsDead("target")
    if dead == true or dead == 1 then return end
    -- Follow range spans both levels of the Great Ossuary. Directly over
    -- a skull use Wrath's shorter duel range, also valid on hostile units.
    local f = self.map.floors[fi]
    local onSkull = ((x-self.boss[3])^2 + (y-self.boss[4])^2) * f.size^2 <= AzerothRouteIndoorRouting.skullRadius^2
    local near = CheckInteractDistance("target", onSkull and 3 or 4)
    return near == true or near == 1
end

-- The tracker and hover tooltips measure from the same player position.
-- Looking up another destination never updates the selected target.
local function measure(targetFloor, index)
    local floor = run and guide.map.floors[targetFloor]
    if not floor then return end
    local x, y, levels
    local exit = index == 0 and guide.exit and guide.exit.floor == targetFloor and guide.exit or nil
    if exit then
        if not exit.anchor then return end
        x, y = exit.x, exit.y
    elseif index == 0 then
        if not floor.entry then return end
        x, y = floor.entry[1], floor.entry[2]
    else
        local boss = floor.bosses[index]
        if not boss or not guide:Available(boss) then return end
        x, y = boss[3], boss[4]
        levels = boss.levels
    end
    local west, north, fi = position.ForRoute()
    -- Re-reading map fractions here can resurrect a stale pre-teleport
    -- fix that the sampler has already rejected.
    if not west or (UnitIsDeadOrGhost and UnitIsDeadOrGhost("player")) then return end
    local east = west - (floor.west - floor.size * x)
    local south = north - (floor.north - floor.size * y)
    local distance = math.sqrt(east * east + south * south)
    local routing = AzerothRouteIndoorRouting
    local stairs = routing.AtGatehouse(run.id, fi, west, north)
    local yards, level = distance
    local crossing = AzerothRouteIndoorTravel.Current(run.id,west,north)
    -- Start matching just before entering the 20-yard overlap, even
    -- with the map closed. Ordinary same-floor bearings stay inexpensive.
    local stacked = levels and distance <= 30
    if exit or fi ~= targetFloor or stairs or crossing or stacked then
        -- Room labels can change halfway up the Gatehouse stairs. Keep
        -- guiding along the stair until we actually reach the landing.
        local here = guide.map.floors[fi]
        local tracking = (exit or stairs or stacked) and targetFloor == guide.targetFloor and index == guide.targetIndex
        local px, py = (here.west - west) / here.size, (here.north - north) / here.size
        local inRange
        if tracking then inRange = guide:TargetInRange(fi, px, py) end
        local remaining, landing, dx, dy, cue = routing.Distance(run.id, fi, px, py,
            targetFloor, index, tracking and position.Trail() or nil, inRange, exit)
        level = cue
        if level == "Check level" and distance <= routing.skullRadius then return nil, nil, nil, nil, level end
        if exit or fi ~= targetFloor or landing or dx then yards = remaining end
        if exit and not remaining then return end
        -- A destination above us can be close in XY while the next
        -- bend is still a long walk away.
        if dx and (dx~=0 or dy~=0) then east,south,distance = dx,dy,remaining end
        if landing then east, south = 0, landing == 2 and -1 or 1 end
    end
    return yards and math.floor(yards + .5), east, south, distance, level
end

function guide:Distance(fi, bi)
    return (measure(fi, bi))
end

function guide:CorrectionHint()
    return "Locating your position..."
end

function guide:Direction()
    if not run or not self.targetFloor then return nil, "Open the map to review this run." end
    if self.exit and not self.exit.anchor then return nil, self.exit.hint end
    local west, _, fi = position.ForRoute()
    if fi and not west then return nil, self:CorrectionHint() end
    local yards, east, south, distance, level = measure(self.targetFloor, self.targetIndex)
    if level == "Check level" then return nil, AzerothRouteIndoorRouting.levelWarning end
    local label = level or self:FloorLabel(self.targetFloor)
    if yards then label = label .. "    " .. yards .. "yd" end
    local facing = GetPlayerFacing and GetPlayerFacing()
    if not facing or not distance or distance < 3 then return nil, label end
    return math.floor((math.atan2(east, -south) + facing) * 8 / math.pi + 0.5) % 16, label
end

function guide:Open()
    if not run then return end
    self.floor = self.targetFloor or self.floor
    AzerothRouteInstanceMap:Open()
end
