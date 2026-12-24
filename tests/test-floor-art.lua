-- Check all markers in the same coordinate system as their rendered tiles.
local root = arg[1] or "AzerothRoutes/"
dofile(root .. "InteriorData.lua")
dofile(root .. "IndoorPaths.lua")
dofile(root .. "FloorArt.lua")

local function inspect(path, width, height, depth)
    local file = assert(io.open(root..path..".tga", "rb"))
    local hdr = file:read(18)
    assert(hdr:byte(3)==2 and hdr:byte(17)==depth)
    assert(hdr:byte(13)+hdr:byte(14)*256==width)
    assert(hdr:byte(15)+hdr:byte(16)*256==height)
    assert(hdr:byte(18)==(depth==32 and 8 or 0))
    local body = file:read("*a")
    file:close()
    assert(#body==width*height*(depth/8), path)
    return body
end

inspect("Compass",128,128,32)
inspect("Trail",16,16,32)
inspect("Entrance",64,64,32)
inspect("Jergosh",128,128,32)
local scenes={}
for _, name in ipairs({"Ember","Keep","Grove","Arcane"}) do
    inspect("Scene"..name,1024,512,24)
    scenes[name]=0
end
local floors, points, portals, dials, bars=0,0,0,0,0
for id, map in pairs(AzerothRouteInteriors) do
    local layouts=assert(AzerothRouteFloorArt[id])
    assert(#layouts==#map.floors)
    local nodes=AzerothRouteIndoorPaths[id].nodes
    for fi, floor in ipairs(map.floors) do
        local a=layouts[fi]
        assert(a[3]>0 and scenes[a[4]],floor.name)
        scenes[a[4]]=scenes[a[4]]+1
        local data = inspect("Interiors/"..id.."-"..fi,1024,512,32)
        -- TGA origin is the bottom left. The drawing origin is the top left.
        local function alpha(px,py)
            return data:byte(((511-py)*1024+px)*4+4)
        end
        assert(alpha(0,0)==0 and alpha(1023,511)==0,"transparent margins")
        for x=0,1023 do
            assert(alpha(x,0)==0 and alpha(x,511)==0)
        end
        local function check(x,y,route)
            local u,v=a[1]+x*a[3],a[2]+y*a[3]
            assert(u>=20 and v>=20 and u<=970 and v<=560,floor.name)
            if route then
                local px,py=math.floor(u*1024/990),math.floor(v*512/580)
                local peak=0
                for i=px-2,px+2 do for j=py-2,py+2 do
                    peak=math.max(peak,alpha(i,j))
                end end
                assert(peak>150, "route off terrain in "..map.name.." / "..floor.name)
            end
            points=points+1
        end
        for i=1,#nodes,3 do if nodes[i]==fi then check(nodes[i+1],nodes[i+2],true) end end
        for _,boss in ipairs(floor.bosses) do check(boss[3],boss[4]) end
        if floor.entry then
            check(unpack(floor.entry))
            assert(not a[7])
            portals=portals+1
        end
        if a[5] then dials=dials+1 end
        if a[6] then bars=bars+1 end
        if id==389 then
            -- Snapshot 4 clipped the top 10% of the northern room.
            assert(a[4]=="Ember" and a[1]+a[3]*.159>=20 and a[2]+a[3]*.0428>=20)
            assert(a[2]+a[3]*.9547<=560 and a[5] and a[6])
        end
        floors=floors+1
    end
end
for _,n in pairs(scenes) do assert(n>0) end
assert(floors==113 and points==13786 and portals==59)
print(("Checked %d floor projections, %d points, %d entrance portals, %d compasses and %d scale bars."):format(floors,points,portals,dials,bars))
