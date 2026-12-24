-- Validate compact terrain against the coordinates in the shipped atlas.
local root = arg[1] or 'AzerothRoutes/'
dofile(root..'InteriorData.lua')
dofile(root..'IndoorTerrain.lua')
dofile(root..'IndoorPaths.lua')
dofile(root..'IndoorFloors.lua')
local atlas, terrain = AzerothRouteInteriors, AzerothRouteIndoorTerrain
local pilots = {[389]=true, [532]=true, [543]=true}
local maps, floors, bosses, entries, points = 0, 0, 0, 0, 0

local function spans(rows)
    local occupied = 0
    for _, row in ipairs(rows) do
        assert(#row % 4 == 0 and row:match('^%x*$'), 'malformed terrain row')
        local previous = -1
        for i = 1, #row, 4 do
            local left = tonumber(row:sub(i,i+1), 16)
            local right = tonumber(row:sub(i+2,i+3), 16)
            assert(previous < left and left < right and right <= #rows, 'unordered terrain span')
            occupied = occupied + right - left
            previous = right
        end
    end
    assert(occupied > 0 and occupied < #rows * #rows, 'missing floor silhouette')
end

local function contains(rows, x, y)
    local col = math.floor(x * #rows)
    local row = rows[math.floor(y * #rows) + 1]
    for i = 1, #row, 4 do
        if col >= tonumber(row:sub(i,i+1), 16) and col < tonumber(row:sub(i+2,i+3), 16) then return true end
    end
    return false
end

for id, map in pairs(atlas) do
    if not pilots[id] then
        local grids = assert(terrain[id], map.name)
        assert(#grids == #map.floors, map.name)
        maps = maps + 1
        local nodes = AzerothRouteIndoorPaths[id].nodes
        for i = 1, #nodes, 3 do
            local fi = nodes[i]
            local floor = map.floors[fi]
            local w = floor.west - floor.size*nodes[i+1]
            local n = floor.north - floor.size*nodes[i+2]
            assert(AzerothRouteIndoorFloors.Walkable(id, fi, w, n), floor.name)
            points = points + 1
        end
        for fi, floor in ipairs(map.floors) do
            local rows = grids[fi]
            assert(#rows >= 24 and #rows <= 220, floor.name)
            spans(rows)
            if floor.entry then
                assert(contains(rows, unpack(floor.entry)), floor.name)
                entries = entries + 1
            end
            for _, boss in ipairs(floor.bosses) do
                assert(contains(rows, boss[3], boss[4]), boss[1])
                bosses = bosses + 1
            end
            floors = floors + 1
        end
    end
end
assert(maps == 47 and floors == 100)
-- Consecutive Scarlet Monastery wings have separate portals.
local armory = atlas[189].floors[3]
local w = armory.west - armory.size*armory.entry[1]
local n = armory.north - armory.size*armory.entry[2]
assert(AzerothRouteIndoorFloors.Resolve(189, w, n, 2) == 2)
print(('Terrain covers %d maps, %d floors, %d bosses, %d entrances and %d route points.')
    :format(maps, floors, bosses, entries, points))
