-- Exercise the packaged UI modules without a sound device or renderer.
local fs=require("@lune/fs")
local r=require("@lune/roblox")
local luau=require("@lune/luau")
local scripts=r.deserializePlace(fs.readFile("LastCore.rbxlx")).StarterPlayer.StarterPlayerScripts
local orbit=luau.load(scripts.Inspection.Source)().new()
local function near(a,b) return math.abs(a-b)<.001 end
for _,width in {166,386,564} do
    orbit:reset()
    local original=orbit.yaw
    orbit:begin("mouse",0,0)
    orbit:move("mouse",width,0,width)
    assert(near(orbit.yaw%(2*math.pi),original%(2*math.pi)))
    orbit:finish("mouse")
    local t=orbit.yaw
    orbit:step(1)
    assert(not orbit.auto and orbit.yaw==t)
    orbit:begin(1,10,0)
    orbit:begin(2,110,0)
    orbit:move(2,210,0,width)
    assert(near(orbit.zoom,2) and orbit.yaw==t)
    orbit:move(2,410,0,width)
    assert(orbit.zoom==2.2)
    orbit:finish(2)
    orbit:move(1,35,0,width)
    assert(orbit.yaw~=t)
    orbit:clear()
    assert(orbit.count==0)
    orbit:magnify(.05)
    assert(orbit.zoom==.65 and near(orbit:step(1),3.68/.65))
    orbit:reset()
    assert(orbit.auto and orbit:step(0)==3.68)
end
print("PASS: 360-degree drag, pinch, lift, reset, zoom limits and smoothing")

local pending,notes={},{}
local function flush()
    table.sort(pending,function(a,b) return a.delay<b.delay end)
    for _,callback in pending do callback.fn() end
    table.clear(pending)
end
local env=table.clone(r)
local now=0
local function object(cls,parent)
    local o={ClassName=cls,Parent=parent,Destroy=function(self) self.dead=true end,IsLoaded=true}
    if parent then table.insert(parent,o) end
    return setmetatable(o,{__newindex=function(self,key,value)
        if key=="Parent" and value then table.insert(value,self) end
        rawset(self,key,value)
    end})
end
local services={
    SoundService={PlayLocalSound=function(_,s)
        assert(s.Volume>0 and s.Volume<=.3 and s.SoundId~="")
        table.insert(notes,s.PlaybackSpeed)
    end},
    TweenService={Create=function(_,_,_,_) return {Play=function() end} end},
}
env.game={GetService=function(_,name)return services[name] end}
env.Instance={new=object}
env.task={spawn=function()end,delay=function(delay,fn)table.insert(pending,{delay=delay,fn=fn}) end}
env.TweenInfo={new=function()return {}end}
env.os={clock=function()return now end}
local fx=luau.load(scripts.LootFeedback.Source,{debugName="LootFeedback",environment=env})()
local motifs={}
for grade=1,6 do
    local it={order=3,grade=grade}
    local state={key="Outer_01",slot=5,found=3,loot={it}}
    local previous={key="Outer_01",slot=5,found=2}
    assert(fx.discovery(previous,state)==it)
    assert(not fx.discovery(state,state))
    state.event="search"
    assert(not fx.discovery(previous,state))
    state.event=nil state.slot=6
    assert(not fx.discovery(previous,state))
    table.clear(notes)
    fx.play(grade)
    flush()
    local motif=table.concat(notes,"/")
    assert(#notes>0 and not motifs[motif])
    motifs[motif]=true
    local plane={}
    fx.glow(plane,1,1,58,58,r.Color3.new(),grade)
    assert(#plane==(grade>=5 and 1 or 0))
    flush()
    if grade>=5 then assert(plane[1].dead) end
end
table.clear(notes)
fx.play(6) fx.silence() flush()
assert(#notes==0)
print("PASS: six distinct note sequences, mute, no repeats, gold/red only and effect cleanup")

for _,duration in {.65,1.15,1.95,3.1,4.6,6.5} do
    local surface={}
    now=0
    local frame=fx.lens(surface,57,116,{duration=duration,remaining=duration},r.Color3.new())
    local last=0
    for i=0,120 do
        now=duration*i/120
        frame()
        local pos=surface[2].Position
        local progress=surface[3][1].Size.X.Scale
        assert(pos.X.Offset>0 and pos.X.Offset<57 and pos.Y.Offset>0 and pos.Y.Offset<116)
        assert(progress>=last and progress<=1)
        last=progress
    end
    assert(last==1)
end
print("PASS: six scan durations with monotonic progress and bounded lens")

local still={}
now=0
local run=fx.lens(still,57,116,{duration=2,remaining=2},r.Color3.new(),true)
run()
local center=still[2].Position
now=1
run()
assert(still[2].Position==center and not still[1].Visible and still[3][1].Size.X.Scale==.5)
local before={key="Outer_01",slot=1,bag={},loot={{order=3,grade=5}}}
local after={key=before.key,slot=1,bag={{}},loot={},event="moved"}
assert(fx.pickup(before,after)==before.loot[1])
before.bag={{}}
before.safe={}
assert(not fx.pickup(before,after))
after.safe={{}}
assert(fx.pickup(before,after)==before.loot[1])
after.key="Outer_02"
assert(not fx.pickup(before,after))
after.key=before.key
after.loot=before.loot
assert(not fx.pickup(before,after))
after.loot={}
after.event="notice"
assert(not fx.pickup(before,after))
print("PASS: motion reduction preserves timing, only confirmed transfers from the same chest trigger pickup")
