-- The HUD calls this once per new server-confirmed discovery, not per render.
local Feedback = {}
local sounds = game:GetService("SoundService")
local tweens = game:GetService("TweenService")
-- The sound bank is client-only. Reuse voices so a noisy room or rapid
-- pickups cannot create an unbounded queue of overlapping local clones.
local bank = {}
local function voice(name, file)
    local s = Instance.new("Sound")
    s.Name = "LastCore"..name
    s.SoundId = "rbxasset://sounds/"..file
    s.Parent = sounds
    table.insert(bank, s)
    return s
end
local function play(s, pitch, volume)
    if not s.IsLoaded then return end
    s.PlaybackSpeed = pitch
    s.Volume = volume
    s.TimePosition = 0
    s:Play()
end

local bell = "volume_slider.ogg" -- bundled chime, fundamental G4
local pings = {}
for i=1,6 do pings[i] = voice("Discovery"..i, bell) end
local pingIndex = 0
local movement = {
    -- Use a short single contact. The footsteps loop would play a whole
    -- walking cycle for each individual step emitted by Movement.
    step = voice("Step", "action_jump_land.mp3"),
    click = voice("Click", "action_jump_land.mp3"),
    whoosh = voice("Whoosh", "action_jump.mp3"),
    attack = voice("Attack", "action_jump.mp3"),
    impact = voice("Impact", "action_jump_land.mp3"),
}

task.spawn(function()
    pcall(function() game:GetService("ContentProvider"):PreloadAsync(bank) end)
end)

-- One owner for the lifetime of PackHUD. The separate Studio handler may
-- play an unobservable PlayLocalSound, even on drags and while SFX is off.
-- Only suspend its live PlayerScripts copy. Never edit the Studio template.
local function takeClicks(scripts,connect)
    local suspended={}
    local function claim(child)
        if child.Name=="UIClickSFX" and child:IsA("LocalScript") and child.Enabled
            and child.Parent==scripts and scripts:IsA("PlayerScripts") then
            child.Enabled=false
            suspended[child]=true
        end
    end
    if scripts.ChildAdded then connect(scripts.ChildAdded,claim) end
    local current=scripts:FindFirstChild("UIClickSFX")
    if current then claim(current) end
    return function()
        for child in pairs(suspended) do
            if child.Parent==scripts then child.Enabled=true end
        end
    end
end

local clickId="rbxassetid://111174530730534"
local function clickVoice(name,id,speed)
    local sound=Instance.new("Sound")
    sound.Name=name
    sound.SoundId=id
    sound.Volume=.65
    sound.PlaybackSpeed=speed
    sound.Parent=sounds
    task.spawn(function()
        pcall(function() game:GetService("ContentProvider"):PreloadAsync({sound}) end)
    end)
    return sound
end

local function clickPlayer()
    -- Use the owner's normal click directly when ready. Private voices
    -- cover quiet, looping or unavailable sources without editing the original.
    local fallback=clickVoice("ArkUIClick",clickId,1)
    local tick=clickVoice("ArkUIClickTick","rbxasset://sounds/volume_slider.ogg",1.8)
    local custom
    local function sync()
        local source=sounds:FindFirstChild("UIClick")
        local id=if source and source:IsA("Sound") then source.SoundId else ""
        if custom and custom.SoundId~=id then custom:Destroy() custom=nil end
        if id~="" and source.IsLoaded and not source.Looped and source.Volume>=.5
            and source.PlaybackSpeed>0 and not source.SoundGroup then
            return source
        end
        if not custom and id~="" and id~=clickId then
            custom=clickVoice("ArkUIClickCustom",id,if source.PlaybackSpeed>0 then source.PlaybackSpeed else 1)
        end
    end
    sync()
    local function trigger(sound)
        sound.TimePosition=0
        sound:Play()
    end
    local function click()
        local original=sync()
        if original and pcall(function() original:Play() end) then return end
        if custom and custom.IsLoaded and pcall(trigger,custom) then return end
        if fallback.IsLoaded and pcall(trigger,fallback) then return end
        pcall(trigger,tick)
    end
    local function destroy()
        if custom then custom:Destroy() end
        fallback:Destroy()
        tick:Destroy()
    end
    return click,destroy
end

-- Register action buttons at creation, before a callback can rebuild its page.
-- Backdrops, the modal cursor and inventory tiles never use this registration.
local owners=setmetatable({},{__mode="k"})
function Feedback.bindButtons(gui,scripts,enabled)
    if owners[gui] then return owners[gui] end
    local click,destroy=clickPlayer()
    local connections={}
    local restore=takeClicks(scripts,function(signal,fn)
        table.insert(connections,signal:Connect(fn))
    end)
    local bound=setmetatable({},{__mode="k"})
    local function bind(button,action)
        if bound[button] or not button:IsA("GuiButton") then return end
        bound[button]=true
        button.Activated:Connect(function(...)
            local audible=button.Active~=false and button.Interactable~=false and button.Visible~=false
            -- Redraw can destroy the button. Keep both steps in this listener,
            -- sampling mute after this action and before the next activation.
            action(...)
            if audible and owners[gui]==bind and enabled() then click() end
        end)
    end
    owners[gui]=bind
    gui.Destroying:Connect(function()
        owners[gui]=nil
        for _,connection in ipairs(connections) do connection:Disconnect() end
        destroy()
        restore()
    end)
    return bind
end

-- Studio entries are templates. Only our private, non-looping voice is ever
-- stopped, paused or reconfigured. Never scan arbitrary sounds for music.
local blocked={"afterearth","lastcoreorbit","uiclick","sfx","soundeffect","footstep","weapon","sword",
    "gunshot","swing","buocchan","vukhi","bướcchân","vũkhí","tiếngbước","kiếm","daogăm"}
local function excluded(obj)
    local name=obj.Name:lower():gsub("[%s_%-%.]","")
    if obj:GetAttribute("SFX")==true or obj:GetAttribute("IsSFX")==true
        or name:match("^steps?%d*$") or name:match("^click%d*$") then return true end
    for _,token in ipairs(blocked) do
        if name:find(token,1,true) then return true end
    end
    return false
end

local function audioId(item)
    -- Some Studio versions expose Asset instead of the legacy AssetId.
    local ok,value=pcall(function() return item.AssetId end)
    if ok and type(value)=="string" and value~="" then return value end
    ok,value=pcall(function() return item.Asset end)
    return if ok and type(value)=="string" then value else ""
end

-- Owner-supplied order. Keep IDs as strings, including on mobile.
local defaults={
    "15930255433",     -- Roblox_RetroFluteMusic_01
    "5409360995",      -- Dion Timmer - Shiawase
    "1846271108",      -- Waltzing Flutes
    "9047876673",      -- Happy Adventure
}
local musicVolume=.18
local function collect()
    local list={}
    local external=false
    local function visit(folder,inside)
        for _,item in ipairs(folder:GetChildren()) do
            if item:IsA("Folder") then
                if not excluded(item) then
                    local name=item.Name:lower()
                    visit(item,inside or name=="music" or name=="playlist" or name=="bgm")
                end
                continue
            end
            if not inside then continue end
            local classic=item:IsA("Sound")
            if not classic and not item:IsA("AudioPlayer") then continue end
            if excluded(item) or (classic and item.SoundGroup and excluded(item.SoundGroup)) then continue end
            local uri=if classic then item.SoundId else audioId(item)
            local id=uri:match("^rbxassetid://(%d+)$") or uri:match("[?&]id=(%d+)") or uri:match("^(%d+)$")
            if not id then continue end
            id=id:gsub("^0+","")
            if id=="" or id=="111174530730534" or id=="134657194719256" then continue end
            external=external or item.IsPlaying
            local order=tonumber(item:GetAttribute("PlaylistOrder")) or tonumber(item:GetAttribute("Order"))
                or tonumber(item:GetAttribute("TrackNumber")) or tonumber(item:GetAttribute("LayoutOrder"))
                or tonumber(item.Name:match("^%s*(%d+)"))
            table.insert(list,{id=id,order=order or math.huge,index=#list+1,
                volume=math.min(item.Volume,musicVolume),speed=item.PlaybackSpeed})
        end
    end
    for _,service in ipairs({sounds,game:GetService("ReplicatedStorage"),game:GetService("Workspace")}) do
        visit(service,false)
    end
    table.sort(list,function(a,b)
        if a.order==b.order then return a.index<b.index end
        return a.order<b.order
    end)
    local tracks,byId={},{}
    for _,track in ipairs(list) do
        if not byId[track.id] then
            table.insert(tracks,track)
            byId[track.id]=#tracks
        end
    end
    -- Studio order and playback settings win when a default is also in a folder.
    if sounds:GetAttribute("UseDefaultMusic")~=false then
        for _,id in ipairs(defaults) do
            if not byId[id] then
                table.insert(tracks,{id=id,volume=musicVolume,speed=1})
                byId[id]=#tracks
            end
        end
    end
    return tracks,byId,external
end

local music,active,paused,finished
local tracks,byId,external={},{},false
local refresh,waiting,clock=0,0,0
local retry={}
local function stopTrack()
    if music then music:Stop() end
    active,paused,finished=nil,false,false
end
function Feedback.musicStep(dt,enabled)
    if not enabled then
        if active and not paused and not finished then music:Pause() paused=true end
        refresh=0
        return
    end
    clock+=dt
    refresh-=dt
    local rescan=refresh<=0 or finished
    if rescan then
        tracks,byId,external=collect()
        refresh=2
        if active and (not byId[active] or external) then stopTrack() end
    end
    if external or #tracks==0 then return end
    if paused then music:Resume() paused=false end
    local start=1
    if active then
        if not finished then
            if music.IsLoaded and music.IsPlaying then waiting=0 return end
            waiting+=dt
            if waiting<10 then return end
            -- No Ended event for denied, deleted or stalled assets.
            retry[active]=clock+60
        end
        start=byId[active]%#tracks+1
        stopTrack()
    elseif not rescan then
        -- All tracks failed. Only retry on a library refresh.
        return
    end
    if not music then
        music=Instance.new("Sound")
        music.Name="ArkPlaylistVoice"
        music.Looped=false
        music.Ended:Connect(function() finished=true end)
        music.Parent=sounds
    end
    for offset=0,#tracks-1 do
        local track=tracks[(start+offset-1)%#tracks+1]
        if (retry[track.id] or 0)>clock then continue end
        local ok=pcall(function()
            music.SoundId="rbxassetid://"..track.id
            music.Volume=track.volume
            music.PlaybackSpeed=track.speed
            music.TimePosition=0
            music:Play()
        end)
        if ok then
            active,waiting=track.id,0
            retry[active]=nil
            return
        end
        stopTrack()
        retry[track.id]=clock+60
    end
end

local motifs = {
    {notes={-8}, step=.08, gain=.18},
    {notes={-5,0}, step=.075, gain=.19},
    {notes={0,7}, step=.105, gain=.21},
    {notes={-2,3,10}, step=.105, gain=.22},
    {notes={0,4,7,12}, step=.11, gain=.245},
    {notes={-7,0,3,7,15}, step=.125, gain=.26},
}
local generation, discovery = 0, 0

function Feedback.silence()
    generation+=1
    for _,s in ipairs(pings) do if s.IsPlaying then s:Stop() end end
    for _,s in pairs(movement) do if s.IsPlaying then s:Stop() end end
end

local function phrase(motif, reveal)
    local serial=generation
    for i,note in ipairs(motif.notes) do
        task.delay((i-1)*motif.step,function()
            if serial~=generation or (reveal and reveal~=discovery) then return end
            pingIndex=pingIndex%#pings+1
            play(pings[pingIndex], 2^(note/12), motif.gain*(if i==#motif.notes then 1 else .82))
        end)
    end
end

function Feedback.play(grade)
    local motif=motifs[grade]
    if not motif then return end
    discovery+=1
    phrase(motif,discovery)
end

-- Family-friendly sci-fi / arcade sound effects built from local Roblox assets.
local sfxDefs = {
    step = {sound="step", pitch=1.08, vol=0.12},
    sprintStep = {sound="step", pitch=1.28, vol=0.18},
    slide = {sound="whoosh", pitch=0.82, vol=0.26},
    swing = {sound="whoosh", pitch=1.22, vol=0.24},
    hit = {notes={12,16}, step=0.045, gain=0.26},
    jostle = {notes={7,11}, step=0.05, gain=0.22},
    chestOpen = {notes={-2,5,10}, step=0.055, gain=0.20},
    chestClose = {sound="click", pitch=0.85, vol=0.16},
    scan = {notes={-5,2}, step=.12, gain=.09},
    pickup = {notes={7,12}, step=.065, gain=.15},
    sale = {notes={0,7,11,16}, step=.075, gain=.19},
    inspect = {notes={-12,-5,0,4,11}, step=.15, gain=.14},
    heal = {notes={0,4,7,12}, step=0.06, gain=0.24},
    stamina = {notes={2,7,14}, step=0.055, gain=0.24},
    shield = {notes={-3,4,9}, step=0.06, gain=0.24},
    drop = {notes={7,12,16}, step=0.08, gain=0.25},
    ping = {notes={10,15}, step=0.055, gain=0.22},
    reward = {notes={0,4,7,12,16}, step=0.065, gain=0.25},
}

-- Separate launch and contact timbres using the preloaded, bounded SFX bank.
local arsenal={
    [0]={.87,.20,.78,.28},
    {1.19,.25,1.08,.24,1.65},
    {.72,.25,.68,.26,2.25},
    {1.61,.21,1.42,.19,1.22},
    {1.93,.19,1.68,.22},
}
function Feedback.weapon(id,contact,enabled)
    if not enabled then return end
    local tone=arsenal[id] or arsenal[0]
    if not contact then
        play(movement.attack,tone[1],tone[2])
        if id==3 then play(movement.impact,1.94,.16) end
        return
    end
    play(movement.impact,tone[3],tone[4])
    if tone[5] then
        pingIndex=pingIndex%#pings+1
        play(pings[pingIndex],tone[5],id==2 and .18 or .12)
    end
end

function Feedback.sfx(kind, enabled)
    if enabled == false then return end
    local def = sfxDefs[kind]
    if not def then return end
    if def.notes then phrase(def) else play(movement[def.sound],def.pitch,def.vol) end
end

function Feedback.discovery(previous,current)
    if not previous or not current.key or current.key~=previous.key or current.slot~=previous.slot
        or current.event=="search" or (current.found or 0)<=(previous.found or 0) then return nil end
    for _,it in ipairs(current.loot) do
        if it.order==current.found then return it end
    end
    return nil
end

-- Match the order removed by a successful transfer. New grid coordinates
-- alone can also mean sorting or rotating, which are not pickups.
function Feedback.pickup(previous,current)
    if not previous or current.event~="moved" or not current.key
        or previous.key~=current.key or previous.slot~=current.slot
        or #current.bag~=#previous.bag+1 then return end
    local remaining={}
    for _,it in ipairs(current.loot) do
        if it.order then remaining[it.order]=true end
    end
    for _,it in ipairs(previous.loot) do
        if it.order and not remaining[it.order] then return it end
    end
end

local function block(parent,color,x,y,width,height)
    local f=Instance.new("Frame")
    f.BackgroundColor3=color
    f.BorderSizePixel=0
    f.Position=UDim2.fromOffset(x,y)
    f.Size=UDim2.fromOffset(width,height)
    f.Parent=parent
    return f
end

function Feedback.lens(tile,w,h,timing,accent,reduced)
    local white=Color3.fromHex("F0FFFC")
    local wash=block(tile,accent,0,0,w,1)
    wash.BackgroundTransparency=.35
    local lens=block(tile,Color3.fromHex("092A31"),0,0,19,19)
    lens.Name="Lens"
    lens.BackgroundTransparency=.33
    lens.AnchorPoint=Vector2.new(.5,.5)
    local round=Instance.new("UICorner",lens)
    round.CornerRadius=UDim.new(1,0)
    local edge=Instance.new("UIStroke",lens)
    edge.Color=white
    edge.Thickness=2
    block(lens,white,5,5,4,2).Rotation=-35
    block(lens,white,13,18,12,3).Rotation=45
    local track=block(tile,Color3.fromHex("13252B"),0,h-4,w,4)
    local fill=block(track,accent,0,0,0,4)
    local start=os.clock()-(timing.duration-timing.remaining)
    -- Trace horizontal passes, then settle near the center for the reveal.
    return function()
        local t=math.clamp((os.clock()-start)/timing.duration,0,1)
        fill.Size=UDim2.fromScale(t,1)
        if reduced then
            wash.Visible=false
            lens.Position=UDim2.fromOffset(w/2,h/2)
            return
        end
        local settle=math.clamp((1-t)*9,0,1)
        local passes=math.clamp(math.ceil(timing.duration*1.6),2,9)
        local x=.5-.31*math.cos(t*math.pi*passes)*settle
        local y=.5+(t-.5)*.62*settle
        lens.Position=UDim2.fromOffset(11+(w-28)*x,11+(h-31)*y)
        wash.Position=UDim2.fromScale(0,t*.9+.035)
    end
end

local function animate(element,duration,goal)
    tweens:Create(element,TweenInfo.new(duration,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),goal):Play()
end

-- Local glint confined to the discovered slot. No screen-wide flashes.
function Feedback.glow(layer,x,y,w,h,color,grade)
    if grade~=5 and grade~=6 then return end
    local duration=if grade==6 then 1.35 else .95
    local panel=block(layer,color,x,y,w,h)
    panel.Name="Discovery"
    panel.ClipsDescendants=true
    panel.BackgroundTransparency=.62
    panel.ZIndex=8
    local edge=Instance.new("UIStroke",panel)
    edge.Thickness=3
    edge.Color=color
    animate(panel,duration,{BackgroundTransparency=1})
    animate(edge,duration,{Transparency=1,Thickness=1})
    local stripe=block(panel,Color3.new(1,1,1),-h,0,math.max(8,w*.25),2*h)
    stripe.AnchorPoint=Vector2.new(0,.25)
    stripe.Rotation=24
    stripe.BackgroundTransparency=.62
    animate(stripe,duration*.82,{Position=UDim2.fromOffset(w+h,0),BackgroundTransparency=1})
    task.delay(duration,function() panel:Destroy() end)
end
return Feedback
