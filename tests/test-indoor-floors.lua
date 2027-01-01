-- Floor resolution uses map artwork coordinates and stays independent of
-- the player's chosen boss or a manually inspected floor.
local root = arg[1] or 'AzerothRoutes/'
dofile(root .. 'InteriorData.lua')
dofile(root .. 'IndoorTerrain.lua')
dofile(root .. 'IndoorFloors.lua')
dofile(root .. 'IndoorPaths.lua')
local floors = AzerothRouteIndoorFloors
local atlas = AzerothRouteInteriors

-- Recognize exact local room names only. Browsing a floor, a generic
-- instance label or a similarly named room elsewhere cannot locate us.
assert(floors.Room(564, "Karabor Sewers", "The Halls of Anguish") == 5)
assert(floors.Room(564, " Temple Summit ", "Black Temple") == 8)
assert(floors.Room(230, "", "The Grim Guzzler") == 4)
assert(not floors.Room(564, "Temple", "The Grim Guzzler"))
assert(not floors.Room(43, "Wailing Caverns", ""))
assert(not floors.Room(532, "The Broken Stair", ""))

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
-- Karazhan has a direct connection from floor 3 to the Menagerie.
assert(floors.Resolve(532, -1908.56, -11169.09, 3) == 5)

-- The east side of the Grand Ballroom sits at the edge of the floor 2
-- crop. A small position error put the marker on the lower plan instead.
local landing, hall = -1980.56, -10981.68
assert(floors.Resolve(532, landing, hall, 1, 'The Gatehouse', 'The Grand Ballroom') == 2)
assert(floors.Resolve(532, landing, hall, 1, 'The Grand Ballroom', 'Karazhan') == 2)
assert(floors.Resolve(532, landing, hall, 2, '', '') == 2, 'keep the upper landing between room labels')
assert(floors.Resolve(532, landing, hall, 1, '', '') == 1, 'overlap alone is not a room change')
assert(floors.Resolve(532, -1983, hall, 1, '', 'The Grand Ballroom') == 1, 'outside the one-cell margin')
assert(floors.Resolve(532, -1977.01, -11081.17, 1, 'The Gatehouse', 'The Grand Ballroom') == 1)
assert(floors.Resolve(532, landing, hall, 1, 'The Grand Ballroom', 'The Menagerie') == 2)
assert(not floors.Resolve(9999, west, north, 1))
assert(not floors.Walkable(9999, 1, west, north))
print('Passed pilot terrain, bridge transitions and overlapping Karazhan floors.')
