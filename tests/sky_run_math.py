import ctypes as c
lib=c.CDLL("liblua5.4.so.0")
lib.luaL_newstate.restype=c.c_void_p
L=c.c_void_p(lib.luaL_newstate())
lib.luaL_openlibs(L)
s=open('src/client/ODM/SkyRun.client.lua',encoding='utf-8').read()
assert lib.luaL_loadstring(L,s.encode())==0
test=s[s.index('local function crossed'):s.index('listen(Run.PreSimulation',s.index('local function reelLength'))]+s[s.index('local function smooth'):s.index('local joints, originals')]+"""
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
"""
assert lib.luaL_loadstring(L,test.encode())==0
assert lib.lua_pcallk(L,0,0,0,0,None)==0
print("Lua 5.4 syntax, banking, FOV, smoothing, 6 crossing cases, single reel and 10000 paired reel cases passed")
