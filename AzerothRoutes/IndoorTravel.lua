-- Only the current visit owns decoded paths. A motion match is independent
-- of the selected boss, the displayed map and any hover distance lookups.
local travel = {}
AzerothRouteIndoorTravel = travel
local lanes, data, mapID, west, north, active
local sqrt, abs, min, max = math.sqrt, math.abs, math.min, math.max

function travel.Reset()
    west, north, active = nil, nil, nil
    if lanes then
        for _,lane in ipairs(lanes) do lane.at,lane.match,lane.points = nil,nil,nil end
    end
end

-- Index the lengths and landings once per visit. Only retain an array of
-- west, north, distance triples for passages the player is approaching.
local function decode(lane, points)
    local x,y,length = lane.w,lane.n,0
    for i=lane.first,lane.last,4 do
        local p,q,r,s = data:byte(i,i+3)
        local dx,dy = (p-35)*80+q-35-3200, (r-35)*80+s-35-3200
        x,y = x+dx,y+dy
        length = length + sqrt(dx*dx + dy*dy)/10
        if points then
            local k = #points
            points[k+1],points[k+2],points[k+3] = x/10,y/10,length
        end
    end
    return x/10,y/10,length
end

function travel.Start(id)
    lanes, mapID, data = nil, id, AzerothRouteTransitionData[id]
    travel.Reset()
    if not data then return end
    lanes = {}
    for a,b,fa,fb,w,n,first,last in data:gmatch("(%d+) (%d+) (%d+) (%d+) (-?%d+) (-?%d+) ()[^\n]+()") do
        local lane = {a=tonumber(a), b=tonumber(b), fa=tonumber(fa), fb=tonumber(fb),
                      w=tonumber(w), n=tonumber(n), first=first, last=last-1}
        lane.endW,lane.endN,lane.length = decode(lane)
        lanes[#lanes+1] = lane
    end
end

-- Use the same walking length before and during a crossing. The straight
-- line between two cropped plans can be much shorter than the passage.
function travel.Length(id,a,b)
    if lanes and id==mapID then
        for _,lane in ipairs(lanes) do
            if lane.a==a and lane.b==b then return lane.length end
        end
    end
end

-- Project near the previous distance along a trace. Searching only a
-- reachable interval prevents jumping to a later turn of a spiral.
local function project(lane, w, n, at, budget)
    local points = lane.points
    local score, progress, segment = 36
    for i=1,#points-3,3 do
        local lo,hi = points[i+2],points[i+5]
        -- On a hairpin, an offset of one yard can briefly project to
        -- the incoming side. Allow recovery across that single corner.
        local adjacent = lane.at and abs(i-lane.segment)==3
        if lo>at+budget and not adjacent then break end
        if (adjacent or hi>=at-budget) and hi>lo then
            local u,v = w-points[i],n-points[i+1]
            local dx,dy = points[i+3]-points[i],points[i+4]-points[i+1]
            local fraction = min(1,max(0,(dx*u+dy*v)/(hi-lo)^2))
            local s = lo + fraction*(hi-lo)
            local d = (u-fraction*dx)^2+(v-fraction*dy)^2
            if d < score and (abs(s-at)<=budget or (adjacent and abs(s-at)<=budget+16)) then
                progress,segment,score = s,i,d
            end
        end
    end
    return progress,segment,score
end

-- Track all approaches sharing the same landing until their paths diverge.
-- An isolated position on an overlapping corridor cannot change floors.
function travel.Step(fi, w, n)
    if not lanes then return end
    local x,y = west,north
    west,north = w,n
    if not x then return end
    local movement = sqrt((w-x)^2+(n-y)^2)
    if movement>15 then
        travel.Reset()
        west,north = w,n
        return
    end
    if movement<.001 then return active and fi end
    local best, arrived
    active = nil
    for _,lane in ipairs(lanes) do
        lane.match = nil
        local forward = (lane.at and lane.from or fi)==lane.fa
        if fi==lane.fa or fi==lane.fb then
            local length = lane.length
            local start = forward and 0 or length
            local prior = lane.at
            local u,v = forward and lane.w/10 or lane.endW, forward and lane.n/10 or lane.endN
            local d = (x-u)^2 + (y-v)^2
            if not prior and d <= min(4, length*.45+1)^2 then
                if not lane.points then
                    lane.points = {lane.w/10,lane.n/10,0}
                    decode(lane,lane.points)
                end
                prior = project(lane,x,y,start,5)
                if prior and abs(prior-start)<=min(4,length*.55) then
                    lane.origin,lane.from = prior,fi
                else prior=nil end
            end
            if prior then
                local at,i,error = project(lane,w,n,prior,movement*2+8)
                lane.at,lane.segment = at,i
                if at then
                    local advance = forward and (at-lane.origin) or (lane.origin-at)
                    local left = forward and (length-at) or at
                    if advance>=min(2,length*.35) then
                        if left<=min(1.25,length*.35) and error<=9 then
                            arrived = forward and lane.fb or lane.fa
                        else
                            lane.match = error
                            if not best or error < best then active,best = lane,error end
                        end
                    elseif advance < -.25 or abs(at-start)<.05 then
                        lane.at = nil
                    end
                end
            elseif d>8^2 then lane.points=nil end
        else lane.at,lane.points = nil,nil end
    end
    if arrived then
        -- A long route can pass another exit to the same plan. Preserve
        -- the continuing path until it turns away from that exit.
        for _,lane in ipairs(lanes) do
            if lane.at and (lane.from==arrived or (lane.fa~=arrived and lane.fb~=arrived)
               or min(lane.at,lane.length-lane.at)<2) then lane.at=nil end
        end
        active=nil
        return arrived
    end
    return active and fi
end

function travel.Current(id,w,n,room)
    if not active or id~=mapID or abs(w-west)>=.05 or abs(n-north)>=.05 then return end
    if not room then return active end
    -- Several passages can still match the same approach before a fork.
    for _,lane in ipairs(lanes) do
        if lane.match and (lane.fa==room or lane.fb==room) then return lane end
    end
end

-- Several traces can share their first bend. Choose the continuation
-- for this destination without changing the motion match (e.g. on hover).
function travel.Toward(id,w,n,nodes,targetFloor)
    if not travel.Current(id,w,n) then return end
    local best, path, dest, remaining
    for _,lane in ipairs(lanes) do
        if lane.match and lane.match <= active.match+4 then
            local a,b = nodes[lane.a],nodes[lane.b]
            local da,db = lane.at,lane.length-lane.at
            local forward = b.cost+db < a.cost+da
            -- Once on one of two parallel flights, finish it instead
            -- of sending the player back to the cheaper flight. Exclude
            -- a dead end whose only continuation is this same crossing.
            if targetFloor==b.fi and b.next~=a then forward=true
            elseif targetFloor==a.fi and a.next~=b then forward=false end
            local node = forward and b or a
            local distance = forward and db or da
            local cost = distance+node.cost
            if cost<math.huge and (not best or cost<best) then
                best,path,dest,remaining = cost,lane,node,distance
            end
        end
    end
    return path,dest,remaining
end
