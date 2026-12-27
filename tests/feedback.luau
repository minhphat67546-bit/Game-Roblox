-- Run directly on client sources, or pass --packaged to check a synced place.
local fs=require("@lune/fs")
local r=require("@lune/roblox")
local luau=require("@lune/luau")
local packaged=require("@lune/process").args[1]=="--packaged"
local scripts=packaged and r.deserializePlace(fs.readFile("LastCore.rbxlx")).StarterPlayer.StarterPlayerScripts
local function source(name)
    return if scripts then scripts[name].Source else fs.readFile("src/client/"..name..".luau")
end
local orbit=luau.load(source("Inspection"))().new()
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

local clicks={}
local pending,notes,score={},{},{}
local function flush()
    table.sort(pending,function(a,b) return a.delay<b.delay end)
    for _,callback in pending do callback.fn() end
    table.clear(pending)
end
local env=table.clone(r)
local now=0
local function object(cls,parent)
    local o={ClassName=cls,Parent=parent,Destroy=function(self) self.dead=true end,IsLoaded=true}
    function o:IsA(name) return cls==name end
    function o:GetAttribute(name) return self[name] end
    function o:GetChildren() return self.items or {} end
    if cls=="Sound" then
        o.Ended={Connect=function(self,fn) self.fire=fn end}
        function o:Pause() self.IsPlaying=false self.paused=true end
        function o:Resume() self.IsPlaying=true self.paused=false end
        function o:Play()
            if self.Name:match("^ArkUIClick") then
                if self.fail then error("failed click") end
                assert(self.IsLoaded and self.Volume>=.5 and self.TimePosition==0)
                table.insert(clicks,self)
                return
            end
            if self.Name=="ArkPlaylistVoice" then
                assert(not self.IsPlaying and not self.Looped)
                if self.SoundId=="rbxassetid://905" then error("play failed") end
                self.IsLoaded=self.SoundId~="rbxassetid://904"
                self.IsPlaying=self.IsLoaded
                table.insert(score,self.SoundId)
                return
            end
            assert(self.IsLoaded and self.Volume>0 and self.Volume<=.3 and self.TimePosition==0)
            assert(self.PlaybackSpeed>0 and self.SoundId:match("^rbxasset://sounds/"))
            self.IsPlaying=true
            assert(not self.SoundGroup)
            table.insert(notes,self.PlaybackSpeed)
        end
        function o:Stop() self.IsPlaying=false end
    end
    if parent then table.insert(parent,o) end
    return setmetatable(o,{__newindex=function(self,key,value)
        if key=="Parent" and value then table.insert(value,self) end
        rawset(self,key,value)
    end})
end
local services={
    SoundService={},
    TweenService={Create=function(_,_,_,_) return {Play=function() end} end},
}
local lookups=0
local function library()
    return setmetatable({},{__index={GetAttribute=function(self,key) return self[key] end,GetChildren=function(self)
        lookups+=1
        local children={}
        for k,o in pairs(self) do
            if type(k)=="string" and type(o)=="table" and o.ClassName then
                o.Name=k
                table.insert(children,o)
            end
        end
        return children
    end,FindFirstChild=function(self,name)
        lookups+=1
        return self[name]
    end}})
end
services.SoundService=library()
services.ReplicatedStorage=library()
services.Workspace=library()
env.game={GetService=function(_,name)return services[name] end}
env.Instance={new=object}
env.task={spawn=function()end,delay=function(delay,fn)table.insert(pending,{delay=delay,fn=fn}) end}
env.TweenInfo={new=function()return {}end}
env.os={clock=function()return now end}
local fx=luau.load(source("LootFeedback"),{debugName="LootFeedback",environment=env})()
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

local variants={}
for _,kind in {"scan","pickup","sale","inspect"} do
    table.clear(notes)
    fx.sfx(kind,false) flush()
    assert(#notes==0)
    fx.sfx(kind,true) flush()
    local signature=table.concat(notes,"/")
    assert(#notes>0 and not variants[signature])
    variants[signature]=true
end
table.clear(notes)
local signatures={}
for weapon=0,4 do
    table.clear(notes)
    fx.weapon(weapon,false,false)
    fx.weapon(weapon,true,false)
    assert(#notes==0)
    fx.weapon(weapon,false,true)
    local air=#notes
    assert(air>0)
    fx.weapon(weapon,true,true)
    assert(#notes>air)
    local key=table.concat(notes,"/")
    assert(not signatures[key])
    signatures[key]=true
end
fx.silence()
table.clear(notes)
print("PASS: fist and four weapon SFX, distinct attacks and impacts, mute")
local voices=services.SoundService
local initialSize=#voices
voices.UseDefaultMusic=false
for _,s in ipairs(voices) do if s.ClassName=="Sound" then s.IsLoaded=nil end end
fx.sfx("swing",true)
fx.play(5) flush()
fx.musicStep(.5,true)
assert(#notes==0 and #score==0)
for _,s in ipairs(voices) do if s.ClassName=="Sound" then s.IsLoaded=true end end
fx.musicStep(1/60,true)
assert(#score==0 and #voices==initialSize)
local checks=lookups
for _=1,100 do fx.musicStep(.01,true) end
assert(lookups==checks and #score==0)
local function folder(items)
    local f=object("Folder")
    f.Name="Album" f.items=items
    return f
end
local function track(name,id,order,kind)
    local item=object(kind or "Sound")
    item.Name=name
    item.PlaylistOrder=order
    item.Volume=.47 item.PlaybackSpeed=1.1
    if kind=="AudioPlayer" then item.AssetId=id else item.SoundId=id end
    return item
end
local a=track("Intro","rbxassetid://901",1)
local b=track("02 Evening","rbxassetid://902",nil,"AudioPlayer")
local c=track("03 Credits","rbxassetid://903")
local sfx=folder({track("Metal","rbxassetid://666")})
sfx.Name="SFX"
voices.Music=folder({b,a,track("After Earth","rbxassetid://777",0),sfx,
    track("UIClick","rbxassetid://888",0),track("Footstep","rbxassetid://889",0),
    track("Weapon","rbxassetid://890",0),track("UI","rbxassetid://111174530730534",0),
    track("Broken","",0),track("Duplicate","https://www.roblox.com/asset/?id=901",2)})
local unrelated=track("Ambient","rbxassetid://555")
unrelated.IsPlaying=true
voices.Ambient=unrelated
fx.musicStep(2,true)
local player=voices[#voices]
assert(#voices==initialSize+1 and #score==1 and score[1]==a.SoundId and player.Volume==.18 and a.Volume==.47)
fx.sfx("sale",true)
fx.sfx("step",true)
fx.silence() flush()
assert(#notes==1 and player.IsPlaying)
for _,s in ipairs(voices) do
    if s~=player then assert(not s.IsPlaying and not s.Name:match("Orbit")) end
end
fx.musicStep(12,true)
assert(#score==1)
player.TimePosition=3
fx.musicStep(.05,false)
fx.musicStep(10,false)
fx.sfx("pickup",true) flush()
assert(#score==1 and #notes==3 and player.paused and not player.IsPlaying)
fx.musicStep(1/60,true)
assert(player.IsPlaying and player.TimePosition==3 and #score==1)
local function advance(nextId)
    player.IsPlaying=false
    player.Ended.fire()
    fx.musicStep(.01,true)
    assert(player.SoundId==nextId and score[#score]==nextId,player.SoundId)
end
advance(b.AssetId)
local extra=folder({c})
extra.Name="Playlist"
services.ReplicatedStorage.Audio=folder({extra})
advance(c.SoundId)
advance(a.SoundId)
assert(#score==4)
services.Workspace.BGM=folder({track("04 Denied","rbxassetid://904"),track("05 Error","rbxassetid://905")})
advance(b.AssetId)
advance(c.SoundId)
advance("rbxassetid://904")
fx.musicStep(10.1,true)
assert(player.SoundId==a.SoundId and player.IsPlaying)
advance(b.AssetId)
advance(c.SoundId)
advance(a.SoundId)
assert(#voices==initialSize+1 and #pending==0)
voices.Music=nil services.ReplicatedStorage.Audio=nil services.Workspace.BGM=nil
fx.musicStep(2.1,true)
assert(not player.IsPlaying and unrelated.IsPlaying and not a.IsPlaying and not b.IsPlaying)
assert(a.Volume==.47 and b.AssetId=="rbxassetid://902")
print("PASS: empty playlist idle, ordering, duplicate IDs, dynamic insert/removal, wrap, SFX exclusion, load timeout and Play failure, independent pause/resume")

local oldScore=#score
voices.Music=folder({track("Denied","rbxassetid://905")})
for _=1,240 do fx.musicStep(1/60,true) end
assert(#score==oldScore and not player.IsPlaying)
table.insert(voices.Music.items,a)
fx.musicStep(2.1,true)
assert(player.SoundId==a.SoundId and player.IsPlaying)
a.IsPlaying=true
fx.musicStep(2.1,true)
assert(not player.IsPlaying and a.IsPlaying)
a.IsPlaying=false
fx.musicStep(2.1,true)
assert(player.IsPlaying and #voices==initialSize+1)
fx.musicStep(.1,false)
print("PASS: all tracks unavailable, live insertion, external player does not overlap or get stopped")
voices.Music=nil
voices.UseDefaultMusic=nil
table.clear(score)
fx.musicStep(.01,true)
local ids={"15930255433","5409360995","1846271108","9047876673"}
assert(player.SoundId=="rbxassetid://"..ids[1] and player.Volume==.18,player.SoundId)
for i=2,#ids+1 do
    advance("rbxassetid://"..ids[(i-1)%#ids+1])
    assert(#score==i and player.Volume==.18 and #voices==initialSize+1)
end
print("PASS: four defaults loop at 0.18",table.concat(score," / "))
voices.Music=folder({track("Renamed","rbxassetid://134657194719256",0),
    track("Copy","rbxassetid://"..ids[2],0),a})
services.Workspace.BGM=folder({track("Legacy","https://www.roblox.com/asset/?id=0134657194719256")})
-- Existing track finishes, then the remaining defaults and the Studio list wrap.
for i=3,4 do advance("rbxassetid://"..ids[i]) end
advance("rbxassetid://"..ids[2])
advance(a.SoundId)
advance("rbxassetid://"..ids[1])
assert(#voices==initialSize+1 and #score==10)
fx.musicStep(.01,false)
print("PASS: Studio tracks first, blocked Earth aliases excluded, no duplicates")
-- Only confirmed actions play a click, including replacement buttons after redraw.
do
    local function signal()
        local fn
        return {Connect=function(_,f)
            assert(not fn,"duplicate listener")
            fn=f
            return {Disconnect=function() fn=nil end}
        end,fire=function(...) if fn then fn(...) end end}
    end
    local function node(class,name,parent)
        local o=object(class)
        o.Name=name
        o.Parent=parent
        return o
    end
    services.UserInputService=setmetatable({},{__index=function()
        error("click SFX must not listen to global input")
    end})
    local loaded={}
    services.ContentProvider={PreloadAsync=function(_,list)
        for _,voice in ipairs(list) do loaded[voice.SoundId]=true end
    end}
    local deferred={}
    env.task.spawn=function(fn) fn() end
    env.task.defer=function(fn) table.insert(deferred,fn) end
    local function finish()
        for _,fn in ipairs(deferred) do fn() end
        table.clear(deferred)
    end
    local scripts=library()
    function scripts:IsA(kind) return kind=="PlayerScripts" end
    scripts.ChildAdded=signal()
    local legacy=node("LocalScript","UIClickSFX",scripts)
    legacy.Enabled=true
    scripts.UIClickSFX=legacy
    local pg=node("PlayerGui","PlayerGui")
    local gui=node("ScreenGui","PackHUD",pg)
    gui.Destroying=signal()
    local function action(class,name)
        local o=node(class,name,gui)
        function o:IsA(kind) return kind==class or kind=="GuiButton" end
        o.Activated=signal()
        return o
    end
    local button=action("TextButton","PackButton")
    local enabled=true
    local function on() return enabled end
    local original=track("UIClick","rbxassetid://456123")
    voices.UIClick=original
    local default="rbxassetid://111174530730534"
    local bind=fx.bindButtons(gui,scripts,on)
    assert(bind==fx.bindButtons(gui,scripts,on))
    local function noop() end
    bind(button,noop)
    bind(button,noop)
    assert(not legacy.Enabled and loaded[default] and loaded[original.SoundId])
    local function voice(name)
        for _,s in ipairs(voices) do if s.Name==name and not s.dead then return s end end
    end
    local custom=assert(voice("ArkUIClickCustom"))
    local fallback=assert(voice("ArkUIClick"))
    local tick=assert(voice("ArkUIClickTick"))
    local U=r.Enum.UserInputType
    local function activate() button.Activated.fire({UserInputType=U.MouseButton1}) end
    local function expect(delta,fn)
        local n=#clicks
        fn()
        assert(#clicks==n+delta,"click must belong to the activation, before the next input")
        finish()
        assert(#clicks==n+delta,"expected "..delta.." click(s), got "..(#clicks-n))
    end
    for _,kind in {U.MouseButton1,U.Touch,U.Keyboard,U.Gamepad1} do
        expect(1,function() button.Activated.fire({UserInputType=kind}) end)
        assert(clicks[#clicks]==custom)
    end
    expect(2,function() activate() activate() end)
    for _,key in {"Active","Interactable","Visible"} do
        button[key]=false
        expect(0,activate)
        button[key]=true
    end
    -- A raw modal background can receive Activated, but has no action binding.
    local backdrop=action("TextButton","PackOptions")
    expect(0,function() backdrop.Activated.fire() end)
    for _,class in {"TextButton","ImageButton"} do
        for i=1,3 do
            local dynamic=action(class,"Upgrade1")
            local calls=0
            local function redraw(ev,count)
                assert(ev.UserInputType==U.Touch and count==1)
                calls+=1
                dynamic:Destroy()
            end
            bind(dynamic,redraw)
            bind(dynamic,redraw)
            expect(1,function() dynamic.Activated.fire({UserInputType=U.Touch},1) end)
            assert(calls==1 and dynamic.dead)
        end
    end
    local label=node("TextLabel","Title",gui)
    bind(label,noop)
    assert(not label.Activated)
    local toggle=action("TextButton","DiscoverySound")
    bind(toggle,function() enabled=not enabled end)
    expect(0,function() toggle.Activated.fire() end)
    assert(not enabled)
    expect(0,activate)
    expect(1,function() toggle.Activated.fire() end)
    assert(enabled)
    expect(1,function()
        toggle.Activated.fire()
        activate()
        toggle.Activated.fire()
    end)
    custom.IsLoaded=false
    expect(1,activate)
    assert(clicks[#clicks]==fallback and fallback.SoundId==default)
    fallback.IsLoaded=false
    expect(1,activate)
    assert(clicks[#clicks]==tick)
    fallback.IsLoaded=true
    custom.IsLoaded=true
    custom.fail=true
    expect(1,activate)
    assert(clicks[#clicks]==fallback)
    assert(original.Volume==.47 and not original.IsPlaying and original.SoundId=="rbxassetid://456123")
    original.Volume=.6
    function original:Play() table.insert(clicks,self) end
    expect(1,activate)
    assert(clicks[#clicks]==original and original.Volume==.6 and original.TimePosition==nil)
    voices.UIClick=nil
    expect(1,activate)
    assert(custom.dead and clicks[#clicks]==fallback)
    local late=node("LocalScript","UIClickSFX",scripts)
    late.Enabled=true
    scripts.ChildAdded.fire(late)
    assert(not late.Enabled)
    local off=node("LocalScript","UIClickSFX",scripts)
    off.Enabled=false
    scripts.ChildAdded.fire(off)
    gui.Destroying.fire()
    assert(legacy.Enabled and late.Enabled and not off.Enabled and fallback.dead and tick.dead)
    expect(0,activate)
    print("PASS: button-only mouse, touch, keyboard and gamepad, redraw, preload, mute, Studio handler and fallback")
end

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
after.key="Outer_02"
assert(not fx.pickup(before,after))
after.key=before.key
after.loot=before.loot
assert(not fx.pickup(before,after))
after.loot={}
after.event="notice"
assert(not fx.pickup(before,after))
print("PASS: motion reduction preserves timing, only confirmed transfers from the same chest trigger pickup")
