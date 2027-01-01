-- Check the shipped exit anchors against the generated graph. Regenerating
-- paths can change node indices without changing boss or floor identities.
local root = arg[1] or 'AzerothRoutes/'
for _, file in ipairs({'InteriorData','IndoorTerrain','IndoorFloors','TransitionData',
                       'IndoorTravel','IndoorPosition','IndoorPaths','IndoorRouting','FloorArt',
                       'WrathData','IndoorExits'}) do
    dofile(root..file..'.lua')
end
local routing = AzerothRouteIndoorRouting
local faction, location = 'Alliance'
function UnitFactionGroup() return faction end
function AzerothRouteIndoorPosition.Get() if location then return unpack(location) end end

local function choose(id, npc, entry, done)
    local run = {id=id, done=done or {[npc]=true}}
    for fi, floor in ipairs(AzerothRouteInteriors[id].floors) do
        for _, boss in ipairs(floor.bosses) do
            if boss[5][1] == npc then
                local to, exit = AzerothRouteChooseExit(run, npc, {floor=fi, boss=boss}, entry or 1)
                return to, exit, fi, boss[3], boss[4]
            end
        end
    end
    error('missing boss '..npc)
end

-- Expected walking yards from the encounter marker. Leave unmeasured
-- transfers, gaps and instructions for transports without a yard count.
local checks = {
    {36,639,2,497}, {48,4829,2,29}, {70,2748,1}, {429,11492,2,516},
    {532,15690,3}, {533,15990,5,488}, {553,17977,1,126}, {554,19220,2,82},
    {578,27656,1}, {585,24664,2,16}, {595,26533,1,85}, {601,29120,3,313},
    {603,33288,5,135}, {604,29306,1,154}, {616,28859,1,59}, {619,29311,1,144},
    {631,36597,8}, {632,36502,1,98}, {649,34564,2,120}, {658,36658,1,355}, {668,36954,1},
}
for _, row in ipairs(checks) do
    local id, npc, fi, yards = unpack(row)
    local name = AzerothRouteInteriors[id].name
    local to, exit = choose(id, npc, 1, {})
    assert(to == 1 and not exit, name..' offered an exit before the kill')
    local to, exit, from, x, y = choose(id, npc, 1, {[npc]=true, [18168]=true})
    assert(to == fi and exit and exit.hint, name)
    if id == 631 or id == 668 then
        assert(not exit.anchor and not exit.x, name)
    else
        local path = assert(routing.Path(id, from, x, y, to, 0, nil, nil, exit), name)
        local last = path[#path]
        assert(last.floor == fi and last[#last-1] == exit.x and last[#last] == exit.y, name)
        local dist = routing.Distance(id, from, x, y, to, 0, nil, nil, exit)
        if yards then assert(dist and math.abs(dist-yards) < 2 and not path.gap and not path.transfer, name)
        else assert(not dist and (path.gap or path.transfer), name) end
    end
    routing.Clear()
end

faction = 'Horde'
assert(choose(48,4829) == 1, 'Morridune only ports Alliance players')
assert(choose(532,15690) == 1, 'Opera must unlock the service door')
assert(choose(429,11486,3) == 3, 'never send Dire Maul West to East')
assert(choose(329,10440) == 2, 'service gate is closer to Rivendare')
assert(choose(349,12201,2) == 1, 'shorter return from the shared falls')
local function atEntry(id, fi, reliable)
    local f = AzerothRouteInteriors[id].floors[fi]
    location = {f.west-f.entry[1]*f.size, f.north-f.entry[2]*f.size, fi, reliable}
end
atEntry(349, 2, true)
assert(choose(349,12201) == 2, 'use the actual player position for the nearest gate')
atEntry(649, 1, false)
assert(choose(649,34564) == 2, 'a cold entrance estimate cannot replace the final room')
atEntry(649, 1, true)
assert(choose(649,34564) == 1, 'already at the exit on re-entry')
for _, gate in ipairs({{644.73,1913.79,37}, {841.82,1981.12,41}}) do
    location = {gate[1],gate[2],1,true}
    local _, exit = choose(604,29306)
    assert(exit.anchor == gate[3], 'both lower gates should be usable in Gundrak')
end
print('Checked post-clear exits, transfers, faction and encounter gates, and nearest-door choices.')
