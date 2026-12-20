import ctypes as c
lib=c.CDLL("liblua5.4.so.0")
lib.luaL_newstate.restype=c.c_void_p
L=c.c_void_p(lib.luaL_newstate())
lib.luaL_openlibs(L)
s=open('src/client/ODM/SkyRun.client.lua',encoding='utf-8').read()
assert lib.luaL_loadstring(L,s.encode())==0
test=s[s.index('local function crossed'):s.index('listen(Run.PreSimulation',s.index('local function reelLength'))]+s[s.index('local function smooth'):s.index('local joints, originals')]+s[s.index('local function canSpend'):s.index('local wall,wallTime')]+'''
''' + s[s.index('local function hudLayout'):s.index('local scales =')] + '''
for _,size in ipairs({{280,260},{320,320},{390,800},{519,360},{520,320},{800,600},{1920,1080}}) do
 local width,height=size[1],size[2]
 local scale,offset=hudLayout(width,height)
 assert(272*scale<=width and 238*scale+12<=width)
 assert(8+64*scale<height+(offset-176)*scale)
 assert(width-24>=(236+238)*scale or -offset*scale>=12+89*scale)
end
local K={X="X",C="C",Q="Q",E="E",T="T"}
local started,gas,hooks,held=true,100,{},{}
local Enum={Material={Air="Air"}}
local human={FloorMaterial="Air",MoveDirection={X=1,Y=0,Z=0,Magnitude=1}}
local lastImpulse
local root={AssemblyMass=2,AssemblyLinearVelocity={Dot=function() return 0 end},
 ApplyImpulse=function(_,x) lastImpulse=x end}
local course={}
local workspace={Raycast=function() return {Instance={Parent=course,Name="Tower"},Normal={Y=0}} end}
local Vector3={yAxis=1,new=function() return {Magnitude=30,Unit=setmetatable({Cross=function() return 1 end},{__mul=function(_,x) return x end}),Dot=function() return 0 end} end}
'''+s[s.index('local wall,wallTime'):s.index('local function clear()')]+'''
trick(K.X)
assert(gas==82 and lastImpulse==110)
trick(K.X)
assert(gas==82)
updateWall(0.7,{},true,nil)
trick(K.C)
assert(gas==70 and lastImpulse==58 and flipTime==0)
trick(K.X)
assert(gas==70)
updateWall(0.1,{},true,{})
assert(flipTime==nil)
trick(K.C)
assert(gas==70)
hooks.Q={}
trick(K.X)
assert(gas==70)
hooks.Q=nil
human.FloorMaterial="Concrete"
trick(K.X)
assert(gas==70)
held.T=true
updateWall(0.5,{},true,nil)
assert(wall and gas==63)
updateWall(0.1,{},true,{})
assert(not wall and wallLock>0 and gas==63)
updateWall(0.1,{},true,nil)
assert(not wall)
stopTricks()
assert(wall==nil and flipTime==nil)

do
local mt={}
local function v(x,y,z) return setmetatable({X=x,Y=y,Z=z,Magnitude=math.sqrt(x*x+y*y+z*z)},mt) end
mt.__index={Dot=function(a,b) return a.X*b.X+a.Y*b.Y+a.Z*b.Z end}
mt.__add=function(a,b) return v(a.X+b.X,a.Y+b.Y,a.Z+b.Z) end
mt.__sub=function(a,b) return v(a.X-b.X,a.Y-b.Y,a.Z-b.Z) end
mt.__mul=function(a,k) return v(a.X*k,a.Y*k,a.Z*k) end
math.clamp=function(x,l,h) return math.min(h,math.max(l,x)) end
local Vector3={new=v}
local root={Position=v(0,0,4)}
local nape,center={},v(0,0,0)
local dummy,blades={[nape]=center},{{},{}}
local human={FloorMaterial="Air"}
local gas=100
''' +s[s.index('local function cutResult'):s.index('local blades =')]+s[s.index('local attack,uses'):s.index('local function register(j)')]+ '''
assert(cutResult(v(-20,0,2),v(20,0,2),0,1,7)=="NAPE HIT")
assert(cutResult(v(-20,0,2),v(20,0,2),0,0.1,7)=="OUT OF REACH")
assert(cutResult(v(0,0,-2),v(0,0,-2),0,1,7)=="WRONG SIDE")
assert(cutResult(v(8,0,0),v(8,0,0),0,1,7)=="OUT OF REACH")
assert(cutResult(v(8,0,0),v(8,0,0),0,1,9)=="NAPE HIT")
for _,fps in ipairs({15,30,60,144}) do
 resetFight()
 fightInput(false)
 for i=1,fps do updateFight(1/fps,v(13*math.sin(i/fps*1.2),0,4)) end
 assert(hits==1 and uses==5 and attack==nil)
end
fightInput(true)
assert(gas==90 and uses==4)
updateFight(1,root.Position)
uses=0
fightInput(false)
assert(attack==nil)
reload=0.85
updateFight(1,root.Position)
assert(uses==6 and blades[1].Transparency==0)
end
assert(not canSpend(false,nil,0,100,18))
assert(not canSpend(true,{},0,100,18))
assert(not canSpend(true,nil,0.2,100,18))
assert(not canSpend(true,nil,0,17,18))
assert(canSpend(true,nil,0,18,18))
assert(wallEligible(22,0,0) and not wallEligible(21,0,0))
assert(not wallEligible(45,30,0) and not wallEligible(45,0,1))
assert(dashAmount(45)==55 and dashAmount(140)==25 and dashAmount(180)==0)
local rot,curl=flipPose(0.28)
assert(math.abs(rot+180)<1e-7 and curl==1)
assert(flipPose(0)==0 and flipPose(0.6)==-360)
assert(bankTarget(0,-50,10,-49,0.05)==1)
assert(bankTarget(0,-50,-10,-49,0.05)==-1)
assert(bankTarget(0,-50,0,-100,0.05)==0)
assert(bankTarget(0,0,0,30,0.05)==0)
assert(bankTarget(0,-20,20,0,0)==0)
assert(lensTarget(250,true,true)==8 and lensTarget(250,false,true)==5)
assert(lensTarget(250,true,false)==0 and lensTarget(0,false,true)==0)
for _,fps in ipairs({30,60,144}) do
 local w=0
 for i=1,fps/2 do w=smooth(w,1,8,1/fps) end
 assert(math.abs(w-(1-math.exp(-4)))<1e-6)
end
local function pt(x,y,z)
 return {X=x,Y=y,Z=z,Lerp=function(a,b,t)
 return setmetatable({X=a.X+(b.X-a.X)*t,Y=a.Y+(b.Y-a.Y)*t},{__sub=function(p,c) return {X=p.X-c.X,Y=p.Y-c.Y} end}) end}
end
local g=pt(10,20,-100)
assert(crossed(pt(-20,20,-60),pt(40,20,-140),g))
assert(not crossed(pt(10,20,-140),pt(10,20,-60),g))
assert(not crossed(pt(28,20,-60),pt(28,20,-140),g))
assert(not crossed(pt(10,36,-60),pt(10,36,-140),g))
assert(crossed(pt(10,20,-60),g,g))
assert(not crossed(g,pt(10,20,-160),g))
assert(reelLength(20,0,0,18)==7)
math.randomseed(12)
for i=1,10000 do
 local a,b=math.random(5,225),math.random(5,225)
 local span=math.random(math.abs(a-b),a+b)
 local x=reelLength(a,b,span,4.25)
 local y=reelLength(b,x,span,4.25)
 assert(x+y>=span and x<=a and y<=b)
end
'''
assert lib.luaL_loadstring(L,test.encode())==0
if lib.lua_pcallk(L,0,0,0,0,None):
    lib.lua_tolstring.restype=c.c_char_p
    raise AssertionError(lib.lua_tolstring(L,-1,None))
print("Lua 5.4 syntax, HUD bounds, combat, trick math and mocked transitions, banking, FOV, smoothing, 6 crossing cases, single reel and 10000 paired reel cases passed")
