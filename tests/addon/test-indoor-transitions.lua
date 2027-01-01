-- Offline replay against either source or extracted ZIP. The test runner
-- passes the full script path even when the working directory is temporary.
local dir = arg[0]:match("^(.*[/\\])") or ""
local root = "AzerothRoutes/"
for _,name in ipairs({"InteriorData","IndoorPaths","IndoorTerrain","IndoorFloors",
                      "TransitionData","IndoorTravel","IndoorRouting"}) do
    dofile(root..name..".lua")
end
local read, generate = dofile(dir.."support/calibrate.lua")
local traces = read(dir)
local output, maps, links, lanes = generate(traces)
local file = assert(io.open(root.."TransitionData.lua","r"))
assert(file:read("*a")==output, "Rebuild with lua5.1 tests/addon/support/calibrate.lua --write")
file:close()
assert(maps==50 and links==124 and lanes==4)
local floors, travel, routing = AzerothRouteIndoorFloors, AzerothRouteIndoorTravel, AzerothRouteIndoorRouting
local report = arg[1]=="--report"
local ids = {}
for id in pairs(traces) do ids[#ids+1]=id end
table.sort(ids)

local function add(tape,w,n)
    tape[#tape+1]=w
    tape[#tape+1]=n
end

local function append(tape,t,reverse)
    if reverse then
        for j=#t-2,4,-3 do add(tape,t[j],t[j+1]) end
    else
        for j=4,#t-2,3 do add(tape,t[j],t[j+1]) end
    end
end

-- Only XY samples reach the live selector. No labels or target hints.
local function walk(id,fi,tape,step,dw,dn,calibrated)
    travel.Reset()
    local match = calibrated and travel or nil
    local x,y = tape[1]+dw,tape[2]+dn
    local switches = 0
    fi = floors.Resolve(id,x,y,fi,"","",match)
    for k=3,#tape,2 do
        local u,v = tape[k]+dw-x,tape[k+1]+dn-y
        local count = math.ceil(math.sqrt(u*u+v*v)/step)
        for j=1,count do
            local w,n = x+u*j/count,y+v*j/count
            local nextFloor = floors.Resolve(id,w,n,fi,"","",match)
            if fi~=nextFloor then switches=switches+1 end
            fi = nextFloor
        end
        x,y = tape[k]+dw,tape[k+1]+dn
    end
    return fi,switches
end

local function node(f,x,y)
    return f.west-f.size*x, f.north-f.size*y
end

-- Plan a route once with the shipped solver, then replace floor breaks
-- with independent full-resolution walks before sampling player motion.
local function route(id,map,lookup,from,fi,bi)
    travel.Reset()
    routing.Clear()
    local path = routing.Path(id,from[1],from[2],from[3],fi,bi)
    assert(path,map.name.." lost route")
    if path.transfer or path.gap or path.nearby then return end
    local tape, last, crossed = {},nil,false
    for _,leg in ipairs(path) do
        local f = map.floors[leg.floor]
        for j=1,#leg,2 do
            local x,y = leg[j],leg[j+1]
            local w,n = node(f,x,y)
            local key = ("%d:%.5f,%.5f"):format(leg.floor,x,y)
            if j==1 and last then
                local edge = assert(lookup[last.."/"..key], map.name.." missing crossing")
                if edge.trace then append(tape,edge.trace,edge.reverse) end
                crossed = true
            end
            add(tape,w,n)
            last = key
        end
    end
    if crossed then return tape end
end

local function index(id,g)
    local lookup = {}
    local function key(k)
        return ("%d:%.5f,%.5f"):format(unpack(g.nodes,k*3-2,k*3))
    end
    for j=1,#g.links,2 do
        local a,b = g.links[j],g.links[j+1]
        if g.nodes[3*a-2]~=g.nodes[3*b-2] then
            local trace = traces[id][a..":"..b]
            lookup[key(a).."/"..key(b)] = {trace=trace}
            lookup[key(b).."/"..key(a)] = {trace=trace,reverse=true}
        end
    end
    return lookup
end

local separate = {
    [429]={1,1,3,3,5}, [229]={1,1,3}, [349]={1,2,0,0}, [329]={1,2}
}
local function wing(id,fi)
    return separate[id] and separate[id][fi] or 1
end
local offsets={{0,0},{0,1},{0,-1},{1,0},{-1,0}}
local crossings,missed,wrong,tests,baseline,flips = 0,0,0,0,0,0
local legs = 0
if report then print("Instance","Start","End","Misses without motion","Misses with motion","Trials") end
for _,id in ipairs(ids) do
    travel.Start(id)
    local map = AzerothRouteInteriors[id]
    local g = AzerothRouteLoadIndoorPaths(id)
    local lookup = index(id,g)
    for _,trace in pairs(traces[id]) do
        for _,reverse in ipairs({false,true}) do
            local a,b = trace[2],trace[3]
            if reverse then a,b=b,a end
            local fi,to = g.nodes[3*a-2],g.nodes[3*b-2]
            local tape = {}
            append(tape,trace,reverse)
            local actual,n = walk(id,fi,tape,1,0,0,true)
            crossings = crossings+1
            if actual~=to then
                missed = missed+1
                print("crossing",map.name,a,b,fi,to,actual,n)
            elseif n>1 then flips=flips+1 end
        end
    end
    for si,sf in ipairs(map.floors) do
        if sf.entry then
            local entry = {si,sf.entry[1],sf.entry[2],"entrance"}
            local function test(from,fi,bi,title,full)
                local tape = route(id,map,lookup,from,fi,bi)
                if not tape then return end
                if full then legs=legs+1 end
                local failed,prior,trials = 0,0,0
                for _,step in ipairs(full and {.5,1,2} or {1}) do
                    for i=1,(full and 5 or 1) do
                        local dw,dn = unpack(offsets[i])
                        local before = report and walk(id,from[1],tape,step,dw,dn,false)
                        local after = walk(id,from[1],tape,step,dw,dn,true)
                        if before and before~=fi then prior=prior+1 end
                        if after~=fi then
                            if failed==0 then
                                print(("%s, %s to %s, step %g yd, offset (%g,%g), expected floor %d, got %s")
                                    :format(map.name,from[4],title,step,dw,dn,fi,tostring(after)))
                            end
                            failed=failed+1
                        end
                        trials=trials+1
                    end
                end
                tests,wrong,baseline=tests+trials,wrong+failed,baseline+prior
                if failed>0 or (report and prior>0) then
                    print(map.name,from[4],title,prior,failed,trials)
                end
            end
            local prev = entry
            for fi,f in ipairs(map.floors) do
                if wing(id,fi)==0 or wing(id,si)==wing(id,fi) then
                    for bi,boss in ipairs(f.bosses) do
                        local here = {fi,boss[3],boss[4],boss[1]}
                        test(entry,fi,bi,boss[1])
                        test(here,si,0,"exit")
                        if not boss.optional and not boss.questOnly and not boss.heroic then
                            test(prev,fi,bi,boss[1],true)
                            prev=here
                        end
                    end
                end
            end
            test(prev,si,0,"exit",true)
        end
    end
end
travel.Start(nil)
assert(crossings==links*2 and #ids==24, "Incomplete transition set")
assert(missed==0 and flips==0, ("Missed %d landings, %d unexpected floor changes"):format(missed,flips))
assert(tests==1205 and legs==65, "Check changed route coverage before updating the replay totals")
if report then print("Wrong arrival floor without motion matching",baseline,"with matching",wrong) end
assert(wrong==0,"A route arrived on the wrong plan")
print(("Checked %d directional crossings, %d route replays including %d progression legs."):format(crossings,tests,legs))
