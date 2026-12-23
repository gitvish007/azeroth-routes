-- Floor resolution uses map artwork coordinates and stays independent of
-- the player's chosen boss or a manually inspected floor.
local root = arg[1] or 'AzerothRoutes/'
dofile(root .. 'InteriorData.lua')
dofile(root .. 'IndoorFloors.lua')
local floors = AzerothRouteIndoorFloors
local atlas = AzerothRouteInteriors

local function point(f, x, y)
    return f.west - x * f.size, f.north - y * f.size
end

for _, id in ipairs({389, 543, 532}) do
    for fi, f in ipairs(atlas[id].floors) do
        if f.entry then
            local west, north = point(f, unpack(f.entry))
            assert(floors.Walkable(id, fi, west, north))
            assert(floors.Resolve(id, west, north) == fi)
        end
        for _, b in ipairs(f.bosses) do
            local west, north = point(f, b[3], b[4])
            assert(floors.Walkable(id, fi, west, north), b[1])
            assert(floors.Resolve(id, west, north) == fi, b[1])
            if b.path then
                for i = 1, #b.path, 2 do
                    assert(floors.Walkable(id, fi, point(f, b.path[i], b.path[i+1])), b[1])
                end
            end
        end
        assert(not floors.Walkable(id, fi, f.west, f.north))
        assert(not floors.Walkable(id, fi, f.west + 10, f.north + 10))
    end
end

-- The two ramps share X/Y near the bridge. Keep the direction of arrival
-- until the next distinct landing, including after turning around.
assert(floors.Resolve(543, 1597, -1274, 1) == 1)
assert(floors.Resolve(543, 1625, -1273, 1) == 2)
assert(floors.Resolve(543, 1642, -1266, 2) == 2)
assert(floors.Resolve(543, 1597, -1274, 2) == 2)
assert(floors.Resolve(543, 1525, -1184, 2) == 1)

-- Karazhan has vertically separated floors at the same coordinates.
local west, north = -1911, -11168
for _, fi in ipairs({1, 5, 7}) do
    assert(floors.Resolve(532, west, north, fi, '', 'Karazhan') == fi)
end
assert(floors.Resolve(532, west, north, 1, '', 'The Menagerie') == 5)
assert(floors.Resolve(532, west, north, 5, "Guardian's Library", '') == 7)
assert(floors.Resolve(532, west, north, 7, 'Livery Stables ') == 1)
assert(floors.Resolve(532, west, north, 5, 'Netherspace') == 5, 'ignore stale room')
assert(floors.Resolve(532, -1996.85, -11040.1, 1, 'The Broken Stair') == 1)
assert(floors.Walkable(532, 1, -1996.85, -11040.1), 'service entrance')
assert(floors.Resolve(532, 0, 0, 9) == 9, 'keep the last floor in an unmapped gap')
assert(not floors.Resolve(189, west, north, 1))
assert(not floors.Walkable(189, 1, west, north))
print('Passed pilot terrain, bridge transitions and overlapping Karazhan floors.')
