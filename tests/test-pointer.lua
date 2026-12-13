local noop=function()end
local objects={}
local function object(kind)
 local o={kind=kind,scripts={}}
 local methods={}
 function methods:SetScript(key,cb)self.scripts[key]=cb end
 function methods:SetTexture(path) self.texturePath=path end
 function methods:SetText(v)self.text=v end
 function methods:SetTexCoord(a,b,c,d)self.index=math.floor(a*8+0.5)+math.floor(c*2+0.5)*8 end
 function methods:CreateTexture()return object('texture') end
 function methods:CreateFontString()return object('text') end
 function methods:Show()self.visible=true end
 function methods:Hide()self.visible=false end
 function methods:IsShown()return self.visible~=false end
 setmetatable(o,{__index=function(_,k)return methods[k] or (k:sub(1,1):upper()==k:sub(1,1) and noop or nil) end});objects[#objects+1]=o;return o
end
UIParent=object('ui');GameTooltip=object('tip')
local panel
function CreateFrame()panel=object('button');return panel end
local mapFile, px, py, facing, inside='Durotar',0,0,0,false
function GetMapInfo()return mapFile end
function GetPlayerMapPosition()return px,py end
function IsInInstance()return inside end
function GetPlayerFacing()return facing end
local root='AzerothRoutes/'
dofile(root..'Data.lua');dofile(root..'PointerData.lua');dofile(root..'Pointer.lua')
local pointer=AzerothRoutePointer;local clicked=0;pointer:Initialize({},function()clicked=clicked+1 end)
local arrow=objects[5];local title=objects[6];local detail=objects[7];assert(arrow.kind=='texture' and title.kind=='text');local area=AzerothRoutePointerMaps.Kalimdor.zones.Durotar;local p=AzerothRouteData.Kalimdor.stops[3];assert(p[2]=='Durotar')
assert(arrow.texturePath == [[Interface\AddOns\AzerothRoutes\Pointer]], 'renamed pointer texture')
-- Position 100 yards south of the target in the selected local zone.
px=(p[7]-area[1])/area[3];py=(p[8]-area[2]+10000/AzerothRoutePointerMaps.Kalimdor.height)/area[4]
pointer:Update('Kalimdor',3,'open',true);assert(arrow.visible and arrow.index==0 and detail.text:match('100 yd') and title.text:match('Next #3'))
facing=math.pi/2;panel.scripts.OnUpdate(panel,0.25);assert(arrow.index==4,'target north is right when facing west');facing=math.pi;panel.scripts.OnUpdate(panel,0.25);assert(arrow.index==8)
facing=0;py=(p[8]-area[2])/area[4];px=(p[7]-area[1]-10000/AzerothRoutePointerMaps.Kalimdor.width)/area[3];panel.scripts.OnUpdate(panel,0.25);assert(arrow.index==4,'east is right when facing north')
mapFile='Kalimdor';px=(p[7]-10000/AzerothRoutePointerMaps.Kalimdor.width)/100;py=p[8]/100;panel.scripts.OnUpdate(panel,0.25);assert(arrow.visible and arrow.index==4 and detail.text:match('100 yd'))
pointer:Update('Kalimdor',114,'open',true);assert(not arrow.visible,'island transfer should suppress bearing');mapFile='Durotar';pointer:Update('Kalimdor',114,'unknown',true);assert(not arrow.visible and title.text:match('Verify #114'))
pointer:Update('Kalimdor',3,'open',true);inside=true;panel.scripts.OnUpdate(panel,0.25);assert(not arrow.visible);inside=false;px,py=0,0;panel.scripts.OnUpdate(panel,.25);assert(not arrow.visible)
panel.scripts.OnClick(panel);assert(clicked==1);pointer:Update('Azeroth',nil,'complete',true);assert(panel.visible and title.text=='Eastern Kingdoms route complete');pointer:Update(nil,nil,nil,true);assert(not panel.visible);pointer:Update('Kalimdor',3,'open',false);assert(not panel.visible)
print('Pointer tests passed: north/east/west and facing-relative bearings, 100-yard distance, continent and zone map transforms, cross-water travel, missing positions, dungeon interiors, unknown/complete/hidden states, click target.')
