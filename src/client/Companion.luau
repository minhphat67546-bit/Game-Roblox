-- Anchored local model only. Never collides, triggers prompts or controls loot.
local Bot={}
local CF,V,rot=CFrame.new,Vector3.new,CFrame.Angles
function Bot.build(level,tint,name)
    local model=Instance.new("Model")
    model.Name="RescueBot"
    local function piece(name,x,y,z,w,h,d,color,lit,angle)
        local part=Instance.new("Part")
        part.Name=name
        part.Size=V(w,h,d)
        part.Anchored=true
        part.CanCollide,part.CanQuery,part.CanTouch,part.CastShadow=false,false,false,false
        part.CFrame=CF(x,y,z)*(angle or CFrame.identity)
        part.Color=Color3.fromHex(color)
        part.Material=if lit then Enum.Material.Neon else Enum.Material.SmoothPlastic
        part.Parent=model
        return part
    end
    local dark,white="182641","EBF8FF"
    model.PrimaryPart=piece("Shell",0,0,0,1.35,.94,.93,white)
    piece("Visor",0,.04,-.47,1.18,.68,.21,dark)
    piece("Thruster",0,-.52,0,.84,.21,.63,dark)
    piece("Glow",0,-.65,0,.55,.08,.39,tint,true)
    piece("Stripe",0,.03,.48,1.19,.26,.08,tint,true)
    for _,side in {-1,1} do
        piece("Eye",.25*side,.06,-.6,.16,.31,.09,tint,true)
        piece("Fin",.76*side,.03,0,.22,.65,.57,tint,false,rot(0,0,-.27*side))
        if level>=3 then
            piece("Arm",.81*side,-.42,-.22,.16,.59,.21,dark,false,rot(0,0,-.3*side))
            piece("Claw",.75*side,-.69,-.32,.24,.14,.39,white)
        end
    end
    piece("Antenna",0,.61,0,.08,.33,.08,dark)
    local tip=piece("Signal",0,.83,0,.2,.2,.2,tint,true)
    tip.Shape=Enum.PartType.Ball
    if level>=2 then
        local dish=piece("Radar",0,.62,0,.09,.83,.83,tint,false,rot(0,0,math.pi/2))
        dish.Shape=Enum.PartType.Cylinder
    end
    local sign=Instance.new("BillboardGui")
    sign.Name="CompanionTag"
    sign.MaxDistance=35
    sign.Size=UDim2.fromOffset(80,19)
    sign.StudsOffsetWorldSpace=V(0,1.47,0)
    sign.LightInfluence=0
    sign.Parent=model.PrimaryPart
    local label=Instance.new("TextLabel")
    label.Text=name
    label.TextColor3=Color3.fromHex(tint)
    label.TextStrokeColor3=Color3.fromHex(dark)
    label.TextStrokeTransparency=.1
    label.BackgroundTransparency=1
    label.TextSize=13
    label.Font=Enum.Font.GothamBold
    label.Size=UDim2.fromScale(1,1)
    label.Parent=sign
    return model
end
function Bot.new(player)
    local self={}
    local model,position,last,elapsed=nil,nil,nil,0
    local params=RaycastParams.new()
    params.FilterType=Enum.RaycastFilterType.Exclude
    params.RespectCanCollide=true
    local function hide()
        if model and model.Parent then model.Parent=nil end
        position=nil
    end
    function self:step(s,cfg,dt,reduced,menu)
        local b=s and s.bot
        if not b or b.level<1 or b.mode=="hide" or s.evac.aboard or menu then return hide() end
        local camera=workspace.CurrentCamera
        local ch=player.Character
        local root=ch and ch:FindFirstChild("HumanoidRootPart")
        local hum=ch and ch:FindFirstChildOfClass("Humanoid")
        if not camera or not root or not hum or hum.Health<=0 then
            hide()
            return
        end
        elapsed+=dt
        if elapsed<1/30 then return end
        dt,elapsed=elapsed,0
        local head=root.Position+V(0,1.65,0)
        local cam=camera.CFrame.Position
        if (head-cam).Magnitude<3 then return hide() end
        local dock=b.mode=="home"
        local goal
        if dock then
            local dockFrame=rot(0,-(string.byte(s.unit)-65)*math.pi/4,0)*CF(0,0,-308)
            goal=dockFrame*(if b.power or s.baseLv>=3 then V(15,3.7,-18) else V(5.1,7,-17.7))
            if (goal-cam).Magnitude>110 then return hide() end
        else
            goal=head+root.CFrame.RightVector*2.45-root.CFrame.LookVector*1.75+V(0,.4,0)
            params.FilterDescendantsInstances={ch}
            if workspace:Raycast(head,goal-head,params) then return hide() end
        end
        local bob=if reduced then 0 else .16*math.sin(workspace:GetServerTimeNow()*3)
        goal+=V(0,bob,0)
        if not position or (position-goal).Magnitude>9 then position=goal
        else position=position:Lerp(goal,1-math.exp(-dt*10)) end
        local ray=position-cam
        local facing=head-cam
        if ray.Magnitude<3 or (ray.Magnitude<facing.Magnitude and ray.Unit:Dot(facing.Unit)>.972) then
            hide()
            return
        end
        local id=b.level*10000+b.paint*100+b.name
        if id~=last then
            if model then model:Destroy() end
            model=Bot.build(b.level,cfg.paint[b.paint][2],cfg.botNames[b.name])
            last=id
        end
        local look=if dock then V(cam.X,position.Y,cam.Z)-position else -root.CFrame.LookVector
        if look.Magnitude<.01 then look=V(0,0,1) end
        model:PivotTo(CFrame.lookAt(position,position+look))
        if not model.Parent then model.Parent=workspace end
    end
    function self:destroy()
        if model then model:Destroy() end
        model,last,position=nil,nil,nil
    end
    return self
end
return Bot
