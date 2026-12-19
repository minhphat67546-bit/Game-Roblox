-- The HUD calls this once per new server-confirmed discovery, not per render.
local Feedback = {}
local sounds = game:GetService("SoundService")
local tweens = game:GetService("TweenService")
local ping = Instance.new("Sound")
ping.Name = "LastCoreDiscovery"
ping.SoundId = "rbxasset://sounds/electronicpingshort.wav"
local click = Instance.new("Sound")
click.Name = "LastCoreClick"
click.SoundId = "rbxasset://sounds/button.wav"
local stepSound = Instance.new("Sound")
stepSound.Name = "LastCoreStep"
stepSound.SoundId = "rbxasset://sounds/action_footsteps_plastic.mp3"
local whoosh = Instance.new("Sound")
whoosh.Name = "LastCoreWhoosh"
whoosh.SoundId = "rbxasset://sounds/swoosh.wav"
ping.Parent,click.Parent,stepSound.Parent,whoosh.Parent = sounds,sounds,sounds,sounds
task.spawn(function()
    pcall(function() game:GetService("ContentProvider"):PreloadAsync({ping,click,stepSound,whoosh}) end)
end)

-- Pitch in semitones, relative to the engine's local electronic ping.
local motifs = {
    {notes={-8}, step=.08, gain=.18},
    {notes={-5,0}, step=.075, gain=.19},
    {notes={0,7}, step=.105, gain=.21},
    {notes={-2,3,10}, step=.105, gain=.22},
    {notes={0,4,7,12}, step=.11, gain=.245},
    {notes={-7,0,3,7,15}, step=.125, gain=.26},
}
local generation=0

function Feedback.silence()
    generation+=1
end

function Feedback.play(grade)
    local motif=motifs[grade]
    if not motif then return end
    generation+=1
    local serial=generation
    for i,note in ipairs(motif.notes) do
        task.delay((i-1)*motif.step,function()
            if serial~=generation then return end
            local sound=if ping.IsLoaded or not click.IsLoaded then ping else click
            sound.PlaybackSpeed=2^(note/12)
            sound.Volume=motif.gain*(if i==#motif.notes then 1 else .82)
            sounds:PlayLocalSound(sound)
        end)
    end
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
    heal = {notes={0,4,7,12}, step=0.06, gain=0.24},
    stamina = {notes={2,7,14}, step=0.055, gain=0.24},
    shield = {notes={-3,4,9}, step=0.06, gain=0.24},
    drop = {notes={7,12,16}, step=0.08, gain=0.25},
    ping = {notes={10,15}, step=0.055, gain=0.22},
    reward = {notes={0,4,7,12,16}, step=0.065, gain=0.25},
}

function Feedback.sfx(kind, enabled)
    if enabled == false then return end
    local def = sfxDefs[kind]
    if not def then return end
    if def.notes then
        for i, note in ipairs(def.notes) do
            task.delay((i - 1) * def.step, function()
                local s = if ping.IsLoaded or not click.IsLoaded then ping else click
                s.PlaybackSpeed = 2 ^ (note / 12)
                s.Volume = def.gain
                pcall(function() sounds:PlayLocalSound(s) end)
            end)
        end
        return
    end
    local s = if def.sound == "step" then stepSound elseif def.sound == "whoosh" then whoosh else click
    if not s.IsLoaded and click.IsLoaded then s = click end
    s.PlaybackSpeed = def.pitch
    s.Volume = def.vol
    pcall(function() sounds:PlayLocalSound(s) end)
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
