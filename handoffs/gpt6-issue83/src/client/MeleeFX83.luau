-- Flat ModuleScripts for scripts/build.py (siblings MeleeFX83*).
-- Explicit opt-in by a reviewed client adapter; does not connect remotes.
local Core=require(script.Parent.MeleeFX83CueCore)
local Pool=require(script.Parent.MeleeFX83Pool)
local DefaultManifest=require(script.Parent.MeleeFX83CueManifest)
local DefaultSounds=require(script.Parent.MeleeFX83SoundManifest)
local Players=game:GetService("Players")
local RunService=game:GetService("RunService")
local UIS=game:GetService("UserInputService")
local ContentProvider=game:GetService("ContentProvider")
local Workspace=game:GetService("Workspace")
local Client={}
local V=Vector3.new
local colors={
    sword=Color3.fromRGB(255,216,116), fist=Color3.fromRGB(220,232,245),
    block=Color3.fromRGB(94,184,255), parry=Color3.fromRGB(117,255,218),
    overlap=Color3.fromRGB(185,180,204), miss=Color3.fromRGB(166,192,207),
    equip=Color3.fromRGB(170,223,255), white=Color3.fromRGB(255,248,221),
}
local soundKeys={"sword_swing","fist_swing","sword_hit","fist_hit","heavy_hit",
    "miss","block","parry","overlap","equip"}
local function validPosition(p)
    return typeof(p)=="Vector3" and p.X==p.X and p.Y==p.Y and p.Z==p.Z and p.Magnitude<1e6
end
local function basepart(parent,name)
    local p=Instance.new("Part")
    p.Name=name
    p.Anchored=true
    p.CanCollide=false
    p.CanTouch=false
    p.CanQuery=false
    p.CastShadow=false
    p.Transparency=1
    p.Size=V(.05,.05,.05)
    p.Material=Enum.Material.Neon
    p.Parent=parent
    return p
end
local function alive(char)
    if typeof(char)~="Instance" or not char:IsA("Model") or not char:IsDescendantOf(Workspace) then return false end
    local hum=char:FindFirstChildOfClass("Humanoid")
    return hum~=nil and hum.Health>0
end
local function actorHand(char)
    local p=char:FindFirstChild("RightHand") or char:FindFirstChild("Right Arm")
    return p and p:IsA("BasePart") and p or nil
end
local function soundKey(e)
    if e.phase=="swing" then return e.weapon.."_swing" end
    if e.phase=="equip" then return "equip" end
    if e.phase=="outcome" then
        if e.outcome=="hit" then return e.heavy and "heavy_hit" or e.weapon.."_hit" end
        return e.outcome
    end
end
local volumes={sword_swing=.17,fist_swing=.15,sword_hit=.20,fist_hit=.20,heavy_hit=.24,
    miss=.12,block=.20,parry=.19,overlap=.13,equip=.13}
function Client.new(cfg)
    assert(RunService:IsClient(),"#83 client only")
    assert(type(cfg)=="table" and cfg.epoch~=nil,"explicit scope")
    assert(typeof(cfg.mapRoot)=="Instance" and cfg.mapRoot:IsDescendantOf(Workspace),"live map root required")
    local localPlayer=Players.LocalPlayer
    assert(localPlayer,"LocalPlayer required")
    local mobile=cfg.mobile==true or UIS.TouchEnabled
    local maxBurst=mobile and 4 or 8
    local maxTrail=mobile and 2 or 4
    local folder=Instance.new("Folder")
    folder.Name="LastCoreMeleeFX83"
    folder.Parent=Workspace
    local burst=Pool.new(maxBurst,function(i)
        local parts={}
        for k=1,6 do parts[k]=basepart(folder,"Burst"..i.."_"..k) end
        return {parts=parts}
    end,function(o)
        for _,p in ipairs(o.parts) do p.Transparency=1 end
        o.pos=nil
    end)
    local trails=Pool.new(maxTrail,function(i)
        local anchor=basepart(folder,"TrailAnchor"..i)
        local a,b=Instance.new("Attachment"),Instance.new("Attachment")
        a.Parent,b.Parent=anchor,anchor
        local t=Instance.new("Trail")
        t.Attachment0,t.Attachment1=a,b
        t.Enabled=false
        t.Lifetime=.13 -- visual decay, NOT animation timing
        t.MinLength=.08
        t.FaceCamera=true
        t.LightEmission=.6
        t.Transparency=NumberSequence.new(.22,1)
        t.Parent=anchor
        return {anchor=anchor,a=a,b=b,trail=t}
    end,function(o)
        o.trail.Enabled=false
        o.trail:Clear()
        o.source0,o.source1,o.character=nil,nil,nil
    end)
    local voices={}
    local bank=cfg.sounds or DefaultSounds
    local preload={}
    for _,key in ipairs(soundKeys) do
        local rec=bank[key]
        if type(rec)=="table" and rec.approved==true and type(rec.uri)=="string"
            and rec.uri:match("^rbxassetid://[1-9]%d*$") and type(rec.provenance)=="string" and #rec.provenance>0 then
            local p=basepart(folder,"SFX_"..key)
            local s=Instance.new("Sound")
            s.Name="Melee83_"..key
            s.SoundId=rec.uri
            s.Volume=volumes[key]
            s.Looped=false
            s.RollOffMinDistance=7
            s.RollOffMaxDistance=55
            s.RollOffMode=Enum.RollOffMode.InverseTapered
            s:SetAttribute("SFX",true)
            s.Parent=p
            voices[key]={sound=s,part=p}
            table.insert(preload,s)
        end
    end
    -- Never defer playback; if not loaded when cue arrives, skip.
    if #preload>0 then task.spawn(function() pcall(function() ContentProvider:PreloadAsync(preload) end) end) end
    local options={enabled=cfg.enabled~=false, sound=cfg.sound~=false,
        reduced=cfg.reduced==true,shake=cfg.shake==true, gain=1}
    -- Legacy sword trail already exists: OFF unless reviewed integration
    -- explicitly assigns exclusive trail ownership to this module.
    local ownTrail=cfg.ownTrail==true
    local mapRoot=cfg.mapRoot
    local localChar=localPlayer.Character
    local needsReset=not alive(localChar)
    local dead=false
    local counters={burstDropped=0,trailDropped=0,audioDropped=0,audioPlayed=0,audioPeak=0,invalidGeometry=0}
    local shakeUntil,shakeStart,shakeStrength=0,0,0
    local function stopVoice(v)
        if v.owner then v.sound:Stop() end
        v.owner,v.seq,v.untilTime=nil,nil,nil
    end
    local function cancel(actor,_,seq)
        trails:cancel(actor,seq)
        burst:cancel(actor,seq)
        for _,voice in pairs(voices) do
            if voice.owner==actor and (seq==nil or voice.seq==seq) then stopVoice(voice) end
        end
        if actor==localPlayer.UserId then shakeUntil,shakeStrength=0,0 end
    end
    local function clear()
        burst:clear()
        trails:clear()
        for _,voice in pairs(voices) do stopVoice(voice) end
        shakeUntil,shakeStrength=0,0
    end
    local function isCurrent(actor,char)
        local p=actor==localPlayer.UserId and localPlayer or Players:GetPlayerByUserId(actor)
        return not needsReset and mapRoot:IsDescendantOf(Workspace) and p~=nil and p.Character==char and alive(char)
    end
    local function near(pos,range)
        local cam=Workspace.CurrentCamera
        return cam and (cam.CFrame.Position-pos).Magnitude<=range
    end
    local function playAudio(e,pos,now)
        if not options.sound then return end
        local key=soundKey(e)
        if not key then return end
        local voice=voices[key]
        if not voice or not voice.sound.IsLoaded or voice.owner or not near(pos,60) then
            counters.audioDropped=counters.audioDropped+1
            return
        end
        local active=0
        for _,v in pairs(voices) do if v.owner then active=active+1 end end
        local cap=(mobile or options.reduced) and 2 or 4
        if active>=cap then counters.audioDropped=counters.audioDropped+1 return end
        voice.part.Position=pos
        voice.sound.Volume=volumes[key]*options.gain
        voice.sound.TimePosition=0
        voice.owner,voice.seq,voice.untilTime=e.actor,e.seq,now+1
        counters.audioPeak=math.max(counters.audioPeak,active+1)
        local ok=pcall(function() voice.sound:Play() end)
        if ok then counters.audioPlayed=counters.audioPlayed+1 else stopVoice(voice) end
    end
    local function attachment(a,char)
        return typeof(a)=="Instance" and a:IsA("Attachment") and a:IsDescendantOf(char)
    end
    local function updateTrail(o)
        if not alive(o.character) or not attachment(o.source0,o.character) or not attachment(o.source1,o.character) then return false end
        local a,b=o.source0.WorldPosition,o.source1.WorldPosition
        if not validPosition(a) or not validPosition(b) or (a-b).Magnitude<.02 or (a-b).Magnitude>8 then return false end
        o.anchor.CFrame=CFrame.new(a)
        o.a.Position=Vector3.zero
        o.b.Position=b-a
        return true
    end
    local function play(e)
        local now=os.clock()
        if e.phase=="trail_off" then trails:cancel(e.actor,e.seq) return end
        if not options.enabled then return end
        local context=type(e.context)=="table" and e.context or {}
        local hand=actorHand(e.character)
        local pos
        if e.phase=="outcome" and e.outcome~="miss" then
            -- No fallback for impact position: never invent a victim.
            pos=context.position
        else
            pos=hand and hand.Position -- all air/equip effects originate at actor, not target
        end
        if e.phase=="trail_on" then
            if not ownTrail or options.reduced then return end
            if not hand or not near(hand.Position,90) then return end
            if not attachment(context.attachment0,e.character) or not attachment(context.attachment1,e.character) then
                counters.invalidGeometry=counters.invalidGeometry+1 return
            end
            local slot=trails:take(e.actor,e.seq,now+2) -- failsafe only, explicit off ends it
            if not slot then counters.trailDropped=counters.trailDropped+1 return end
            local o=slot.object
            o.source0,o.source1,o.character=context.attachment0,context.attachment1,e.character
            o.trail.Color=ColorSequence.new(colors[e.weapon],colors.white)
            if updateTrail(o) then o.trail.Enabled=true else trails:release(slot) end
            return
        end
        if not validPosition(pos) then counters.invalidGeometry=counters.invalidGeometry+1 return end
        if not near(pos,90) then return end
        playAudio(e,pos,now)
        -- Swing itself is audio + explicit trail, no contact visual.
        if e.phase=="swing" then return end
        local style=e.phase=="equip" and "equip" or e.outcome
        if not style then return end
        local cap=options.reduced and math.min(4,maxBurst) or maxBurst
        if burst:stats().active>=cap then counters.burstDropped=counters.burstDropped+1 return end
        local duration=(style=="parry" and .23 or style=="miss" and .14 or .20)
        local slot=burst:take(e.actor,e.seq,now+duration)
        if not slot then counters.burstDropped=counters.burstDropped+1 return end
        local o=slot.object
        o.pos,o.start,o.duration,o.style=pos,now,duration,style
        o.color=colors[style] or colors[e.weapon]
        o.scale=e.heavy and style=="hit" and 1.35 or 1
        if options.reduced then o.scale=o.scale*.62 end
        local n=(style=="hit" and 6 or style=="parry" and 4 or style=="block" and 3 or 2)
        o.n=options.reduced and math.min(2,n) or n
        -- Shake strength only for the actor's explicit hit/parry; the camera
        -- owner may consume sampleShake() in its own composition step.
        if options.shake and not options.reduced and e.actor==localPlayer.UserId
            and (style=="hit" or style=="parry") then
            shakeStart,shakeUntil=now,now+.13
            shakeStrength=(e.heavy and .48 or .25)*(mobile and .35 or 1) -- degrees, max
        end
    end
    local core=Core.new({clock=os.clock,isCurrent=isCurrent,epoch=cfg.epoch,mode=cfg.mode,
        manifest=cfg.manifest or DefaultManifest,sink={play=play,cancel=cancel}})
    local function updateBurst(slot,now)
        local o=slot.object
        local t=math.clamp((now-o.start)/o.duration,0,1)
        local cam=Workspace.CurrentCamera
        if not cam then return false end
        local right,up=cam.CFrame.RightVector,cam.CFrame.UpVector
        for i,p in ipairs(o.parts) do
            if i>o.n then p.Transparency=1 else
                local angle=(i-1)*2*math.pi/o.n
                local radial=right*math.cos(angle)+up*math.sin(angle)
                local radius=(.18+t*.85)*o.scale
                local length=(.52-.26*t)*o.scale
                if o.style=="block" then radius=(.35+t*.15)*o.scale; length=.75*o.scale end
                if o.style=="parry" then length=.85*o.scale end
                if o.style=="overlap" or o.style=="miss" then length=.32*o.scale end
                local pos=o.pos+radial*radius
                local direction=radial
                if o.style=="miss" then
                    pos=o.pos+right*(t*.65)+up*((i-1.5)*.22)
                    direction=right
                elseif o.style=="overlap" then
                    pos=o.pos+right*((i-1.5)*.36)*o.scale
                    direction=up
                elseif o.style=="equip" then
                    pos=o.pos+up*((i-1.5)*.32+t*.4)
                    direction=right
                end
                p.CFrame=CFrame.lookAt(pos,pos+direction,cam.CFrame.LookVector)
                p.Size=V(.07*o.scale,.07*o.scale,length)
                p.Color=o.color
                p.Transparency=.16+.84*t
            end
        end
        return true
    end
    local heartbeat=RunService.Heartbeat:Connect(function()
        if dead then return end
        if not mapRoot:IsDescendantOf(Workspace) or localPlayer.Character~=localChar or not alive(localChar) then
            if not needsReset then needsReset=true; clear() end
        end
        core:step()
        local now=os.clock()
        burst:step(now,function(slot) return updateBurst(slot,now) end)
        trails:step(now,function(slot) return updateTrail(slot.object) end)
        for _,voice in pairs(voices) do
            if voice.owner and (now>=voice.untilTime or not voice.sound.IsPlaying) then stopVoice(voice) end
        end
    end)
    local self={}
    function self:accept(e) if dead or needsReset then return false,"scope_inactive" end return core:accept(e) end
    function self:resolve(e) if dead or needsReset then return false,"scope_inactive" end return core:resolve(e) end
    function self:cue(e) if dead or needsReset then return false,"scope_inactive" end return core:cue(e) end
    function self:cancelActor(actor,char) core:cancelActor(actor,char) end
    function self:reset(epoch,newMap)
        assert(not dead and typeof(newMap)=="Instance" and newMap:IsDescendantOf(Workspace))
        core:reset(epoch)
        clear()
        mapRoot,localChar=newMap,localPlayer.Character
        needsReset=not alive(localChar)
    end
    function self:setOptions(o)
        if dead then return end
        if o.enabled~=nil and type(o.enabled)=="boolean" then options.enabled=o.enabled end
        if o.sound~=nil and type(o.sound)=="boolean" then options.sound=o.sound end
        if o.reduced~=nil and type(o.reduced)=="boolean" and o.reduced~=options.reduced then options.reduced=o.reduced; clear() end
        if o.shake~=nil and type(o.shake)=="boolean" then options.shake=o.shake end
        if type(o.gain)=="number" and o.gain==o.gain then options.gain=math.clamp(o.gain,0,1) end
        if not options.enabled then clear() end
        if not options.sound then for _,voice in pairs(voices) do stopVoice(voice) end end
        if not options.shake then shakeUntil,shakeStrength=0,0 end
    end
    -- Pure additive rotation; NEVER mutates CurrentCamera or Humanoid.
    -- Call from the existing camera owner after normal pose calculation:
    -- camera.CFrame = baseCFrame * fx:sampleShake(); no accumulation.
    function self:sampleShake()
        local now=os.clock()
        if dead or needsReset or not options.enabled or not options.shake or now>=shakeUntil then return CFrame.identity end
        local t=(now-shakeStart)/(shakeUntil-shakeStart)
        local a=math.rad(shakeStrength)*(1-t)
        return CFrame.Angles(a*math.sin(t*math.pi*4),a*.45*math.cos(t*math.pi*4),0)
    end
    function self:stats()
        local result={core=core:stats(),burst=burst:stats(),trail=trails:stats(),needsReset=needsReset}
        for k,v in pairs(counters) do result[k]=v end
        return result
    end
    function self:destroy()
        if dead then return end
        dead=true
        heartbeat:Disconnect()
        core:destroy()
        clear()
        folder:Destroy()
    end
    return self
end
return Client
