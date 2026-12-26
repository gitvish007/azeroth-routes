-- Only a completed route can offer these exits. Each spur starts at an
-- existing graph node and ends at a door or interactive object. Pairs are
-- north, west in world yards. See docs/simulations/exits.md for sources.
local function point(floor, anchor, name, hint, ...)
    return {floor=floor, anchor=anchor, name=name, hint=hint, ...}
end
local tirion = point(2, 3, "Portal to Dalaran", "Wait for Tirion's portal, then use it to leave.", 668.15,134.57)
tirion.through = 17 -- web door along the corridor from node 3 to 17
local exits = {
    [36] = { -- Deadmines
        point(2, 23, "Back exit", "Follow the tunnel behind the ship to Westfall.",
            -83.3,-938.5, -82.8,-978, -105.4,-993.8, -106.2,-1003.7, -110.3,-1003.7),
    },
    [48] = {alliance=true, -- Blackfathom Deeps
        point(2, 220, "Altar of the Deeps", "Use the altar. Ask Morridune for a port to Darnassus.",
            -839.62,-477.90),
    },
    [70] = {point(1, 175, "Back exit", "Take the back passage to the Badlands.", -213.72,370.61)},
    [329] = {entries=true}, -- Stratholme
    [349] = {entries=true}, -- Maraudon
    [429] = { -- Dire Maul. Never select a gate in another wing.
        [11492] = {point(2, 508, "East exit", "Leave through the broken wall behind Alzzin.", 194.35,-240.82)},
        [11486] = {point(3, 240, "North door", "Use the north door of Dire Maul West.", 24.56,159.45)},
    },
    [532] = {requires=18168, -- Karazhan service door opens after Opera
        point(3, 324, "Service entrance", "Take the side door at the Broken Stair.", -11036.5,-2001.65),
    },
    [533] = {hub=true,
        point(5, 53, "Orb of Naxxramas", "Use the orb to return to the entrance hall.", 3495.97,-5357.84),
    },
    [553] = {point(1, 63, "Exit portal", "Use the portal by Warp Splinter.", 158.95,391.65)},
    [554] = {point(2, 38, "Exit portal", "Use the portal behind Pathaleon.", 71.20,149.66)},
    [578] = {only=true, point(1, 21, "Orb of the Nexus", "Fly down to the first ring and use the orb.", 1048.27,991.31)},
    [585] = {point(2, 106, "Orb of Translocation", "Use the orb behind Kael'thas to leave.", 148.40,203.44)},
    [595] = {
        point(1, 4, "Exit gate", "Wait for Arthas to open the gate.",
            2274.8,1495.5, 2270.8,1498.6, 2260.6,1502, 2250.2,1493.6, 2243.3,1472.7, 2235.44,1472.05),
    },
    [601] = {only=true,
        point(3, 80, "Back exit", "Follow the tunnel out of the Brood Pit.",
            548.8,101.9, 535.5,83.9, 444.4,79.4, 410.7,57.1, 404.5,55.5),
    },
    [603] = {hub=true,
        point(5, 216, "Ulduar Teleporter", "Teleport to Expedition Base Camp.", 1854.82,-11.56),
    },
    [604] = {only=true, -- Lower exits beyond Gal'darah, below the entrance platforms
        point(1, 37, "Exit portal", "Use the lower exit through the open gate.", 1913.79,644.73),
        point(1, 41, "Exit portal", "Use the lower exit through the open gate.", 1981.12,841.82),
    },
    [616] = {only=true, point(1, 2, "Exit portal", "Use the exit portal after Malygos falls.", 724.68,1332.92)},
    [619] = {point(1, 16, "Back exit", "Use the portal beyond Herald Volazj.", 523.23,-300.27)},
    [631] = {hub=true, point(8, nil, "Leave the Frozen Throne", "Use a Hearthstone or mage portal.")},
    [632] = {point(1, 67, "Exit portal", "Use the portal beyond the Devourer of Souls.", 5684.48,2537.01)},
    [649] = {only=true, tirion},
    [658] = {point(1, 23, "Exit portal", "Follow the passage beyond Tyrannus.", 1149.2,330.6, 1189.73,347.86)},
    -- The ship is a separate transport map. Its coordinates cannot be
    -- projected onto the dungeon floor.
    [668] = {point(1, nil, "Portal to Dalaran", "Use the portal aboard the rescue ship.")},
}
local hubs = {
    [533] = { -- Three more exits around the central hall, in addition to the entry.
        point(1, 634, "Exit portal", "Use the north portal in the central hall.", 3016.94,-3434.39),
        point(1, 91, "Exit portal", "Use the west portal in the central hall.", 3005.67,-3423.28),
        point(1, 627, "Exit portal", "Use the south portal in the central hall.", 2994.63,-3434.37),
    },
    [603] = {point(1, 431, "Portal to Dalaran", "Use the portal at Expedition Base Camp.", -815.07,-201.37)},
    [631] = {point(1, 310, "Portal to Dalaran", "Use the portal at Light's Hammer.", -72.70,2282.45)},
}

-- Compare walking routes only on completion or restoration, never on a
-- movement tick. A cold estimate at the entrance cannot locate a kill.
-- Use the last encounter as the origin until we have a reliable position.
function AzerothRouteChooseExit(run, final, info, entry)
    local id = run.id
    local choices = exits[id]
    if not choices or not info or not run.done[final] then return entry end
    if id == 429 then choices = choices[final] end
    if not choices or (choices.requires and not run.done[choices.requires])
       or (choices.alliance and (not UnitFactionGroup or UnitFactionGroup("player") ~= "Alliance")) then
        return entry
    end
    local floors = AzerothRouteInteriors[id].floors
    local fi, x, y = info.floor, info.boss[3], info.boss[4]
    local pos = AzerothRouteIndoorPosition
    if pos.Get then
        local w, n, level, reliable = pos.Get()
        if reliable and floors[level] then
            local f = floors[level]
            fi, x, y = level, (f.west-w)/f.size, (f.north-n)/f.size
            if level == 1 and choices.hub then
                choices = hubs[id]
            elseif level == entry and level ~= info.floor and f.entry then
                -- A player re-entering a cleared instance need not descend
                -- through a one-way drop to get out again.
                local dx, dy = x-f.entry[1], y-f.entry[2]
                if (dx*dx + dy*dy)*f.size^2 < 25^2 then return entry end
            end
        end
    end
    local routing = AzerothRouteIndoorRouting
    local best, distance, selected = entry
    local function consider(dest, exit)
        local cost = routing.Distance(id, fi, x, y, dest, 0, nil, nil, exit)
        if cost and (not distance or cost < distance) then
            best, distance, selected = dest, cost, exit
        end
    end
    if choices.entries then
        for i, f in ipairs(floors) do if f.entry then consider(i) end end
    else
        -- 'only' excludes a one-way drop or an entrance that is not an
        -- exit. A hub needs a transfer before we can compare walks.
        local compareEntry = not choices.only and not choices.hub
        for _, exit in ipairs(choices) do
            exit.hub = choices.hub
            if not exit.anchor then return exit.floor, exit end
            local f = floors[exit.floor]
            exit.x, exit.y = (f.west-exit[#exit])/f.size, (f.north-exit[#exit-1])/f.size
            if not selected then best, selected = exit.floor, exit end
            if #choices > 1 or compareEntry then consider(exit.floor, exit) end
        end
        if compareEntry and distance then consider(entry) end
    end
    return best, selected
end
