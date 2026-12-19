-- One local input can wait at the end of recovery. No victim, damage, origin
-- or cooldown is ever sent by this controller.
local Combat={}
local buffer=.16
local hex=Color3.fromHex
local function now() return workspace:GetServerTimeNow() end

function Combat.timing()
    local t={ready=0,delay=1}
    function t:clear()
        self.queued,self.pending=nil,nil
    end
    function t:confirm(event)
        self:clear()
        if event.ready then
            self.ready=event.ready
            self.delay=event.delay or .45
        end
    end
    function t:step(time,kind,press)
        if not kind then self:clear() return false end
        if self.pending and (self.pending.kind~=kind or time>self.pending.untilTime) then self.pending=nil end
        if self.queued and (self.queued~=kind or time>self.ready+.12) then self.queued=nil end
        if time<self.ready then
            if press and self.ready-time<=buffer then self.queued=kind end
            return false
        end
        if self.pending or not (press or self.queued) then return false end
        self.queued=nil
        self.pending={kind=kind,untilTime=time+.65}
        return true
    end
    return t
end

function Combat.new(hud,el,text,player,field,art,movement,feedback,view,remote)
    local self={time=Combat.timing(),sound=true,reduced=false}
    local yellow,red,mint=hex("FFDC75"),hex("FF8069"),hex("70FFDB")
    local players=game:GetService("Players")
    local result=text(hud,"",0,0,218,26,15,yellow,true)
    result.Name="CombatResult"
    result.Visible=false
    result.AnchorPoint=Vector2.new(.5,0)
    result.Font=Enum.Font.GothamBold
    result.TextStrokeColor3=hex("091429")
    result.TextStrokeTransparency=.2
    local edges={}
    for i=1,4 do
        local edge=el(hud,0,0,9,3,mint)
        edge.Visible=false
        edge.AnchorPoint=Vector2.new(.5,.5)
        edge.Rotation=45+(i-1)*90
        edges[i]=edge
    end
    local hurt=el(hud,0,0,0,0,nil)
    hurt.Name="DamageTaken"
    hurt.Visible=false
    hurt.Size=UDim2.fromScale(1,1)
    local border=Instance.new("UIStroke",hurt)
    border.Color=red
    border.Thickness=6
    border.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
    local cursor,scanAt=nil,0
    hud.Destroying:Connect(function() if cursor then cursor:Destroy() end end)
    local function unmark()
        if cursor then cursor.Adornee=nil cursor.Enabled=false end
    end
    function self:cancel()
        self.time:clear()
        unmark()
    end
    -- A small, occluded sight under a viable target. A hint only, evaluated at 12 Hz.
    function self:sight(root,weapon)
        if not players.GetPlayers or not root or weapon<0 then unmark() return end
        if now()<scanAt then return end
        scanAt=now()+1/12
        local candidates={}
        for _,other in ipairs(players:GetPlayers()) do
            local ch=other.Character
            if other==player or not ch then continue end
            local part=ch:FindFirstChild("HumanoidRootPart")
            local hum=ch:FindFirstChildOfClass("Humanoid")
            if part and hum and hum.Health>0 and not ch:FindFirstChildOfClass("ForceField") then
                table.insert(candidates,{root=part})
            end
        end
        local selected=field.target(root,field.combat[weapon],candidates,function(part)
            local params=RaycastParams.new()
            params.FilterType=Enum.RaycastFilterType.Exclude
            params.FilterDescendantsInstances={root.Parent}
            params.RespectCanCollide=true
            local ray=workspace:Raycast(root.Position,part.Position-root.Position,params)
            return not ray or ray.Instance:IsDescendantOf(part.Parent)
        end)
        if not selected then unmark() return end
        if not cursor then
            cursor=Instance.new("BillboardGui")
            cursor.Size=UDim2.fromOffset(64,24)
            cursor.StudsOffsetWorldSpace=Vector3.new(0,-1.55,0)
            cursor.Name="InReach"
            cursor.AlwaysOnTop=false
            cursor.Parent=player:FindFirstChildOfClass("PlayerGui")
            for _,x in {18,34} do
                local dash=el(cursor,x,9,12,3,yellow)
                dash.Rotation=if x==18 then 32 else -32
            end
        end
        cursor.Adornee=selected.root
        cursor.Enabled=true
    end
    local function pose(char,uid,weapon)
        if not char or self.reduced then return end
        local track=movement.attack(char,weapon,art)
        if not track then art.swing(uid,weapon) end
        return track
    end
    function self:tone(kind,weapon)
        if self.sound then feedback.combat(kind,weapon) end
    end
    function self:input(kind,weapon,press)
        if not self.time:step(now(),kind,press) then return end
        remote:FireServer(if kind=="moon" then "lunarStrike" else "act")
        self.predicted=pose(player.Character,player.UserId,weapon)
        self:tone("swing",weapon)
    end
    local function flash(msg,tint,hit,taken)
        result.Text,result.TextColor3=msg,tint
        self.last=now()
        self.mark=hit
        if taken then self.hurtAt=self.last end
        for _,e in ipairs(edges) do e.BackgroundColor3=tint end
    end
    function self:event(d)
        if d.effect=="impact" then
            local hit=(d.damage or 0)>0
            flash(if hit then "−"..d.damage.." HP" elseif d.shield then "Khiên Lumi" else "Né thành công",
                hit and red or mint,false,hit)
            self:tone(hit and "hurt" or "dodge")
            return
        end
        if d.effect=="miss" then
            if self.predicted then movement.miss(self.predicted,(d.ready or now())-now()) end
            self.predicted=nil
            self.time:confirm(d)
            flash("Hụt",hex("CDD9EC"),false,false)
            return
        end
        if d.effect~="strike" then return end
        local mine=d.actor==player.UserId
        local victim=d.target==player.UserId
        local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
        if not mine and not victim and (not root or (root.Position-d.to).Magnitude>110) then return end
        local who=if mine then player else players:GetPlayerByUserId(d.actor)
        local track=if mine then self.predicted else nil
        if mine then self.predicted=nil end
        if not mine or (d.prompt and not self.time.pending) then
            if who then track=pose(who.Character,d.actor,d.weapon) end
        end
        if track and track.weapon~=d.weapon then track=nil end
        -- The server already resolved this action. Only its visuals wait for contact.
        movement.confirmStrike(track,function()
            local muzzle=track and track.prop and track.prop:origin()
            view.strike(d,muzzle)
            if mine then self:tone(d.down and "down" or "hit",d.weapon) end
        end)
        if mine then
            self.time:confirm(d)
            local msg=if d.weapon<0 then "Va chạm" elseif d.down then (d.lunar and "Hạ Vệ binh" or "Hạ gục")
                elseif d.lunar then "Lõi −1" else "−"..d.damage.." HP"
            flash(msg,if d.down then yellow else mint,true,false)
        elseif victim then
            flash(d.weapon<0 and "Rơi đồ" or "−"..d.damage.." HP",red,false,true)
            self:tone("hurt")
        end
    end
    function self:draw()
        local dt=now()-(self.last or -10)
        result.Visible=dt<.52
        if result.Visible then
            result.Position=UDim2.new(.5,0,.5,if self.reduced then 24 else 28+math.min(dt*22,8))
            result.TextTransparency=math.clamp((dt-.34)/.18,0,1)
            result.TextStrokeTransparency=.2+.8*result.TextTransparency
        end
        hurt.Visible=not self.reduced and self.hurtAt~=nil and now()-self.hurtAt<.26
        if hurt.Visible then border.Transparency=.35+.65*(now()-self.hurtAt)/.26 end
        local mark=self.mark and dt<.19 and not self.reduced
        for i,e in ipairs(edges) do
            e.Visible=mark==true
            if mark then
                local off=9+dt*25
                e.Position=UDim2.new(.5,if i==1 or i==4 then off else -off,.5,if i<=2 then off else -off)
                e.BackgroundTransparency=math.clamp((dt-.08)/.11,0,1)
            end
        end
    end
    return self
end
return Combat
