-- One pad per server. Use real server time, independent of the chest clock.
local function now() return workspace:GetServerTimeNow() end
local pad=Vector3.new(0,1.1,-202)
local function craft()
    local model=Instance.new("Model")
    model.Name="LastCoreShuttle"
    local function part(name,x,y,z,w,h,d,color,glow)
        local p=Instance.new("Part")
        p.Name=name
        p.Size=Vector3.new(w,h,d)
        p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery=true,false,false,false
        p.Position=pad+Vector3.new(x,y,z)
        p.Color=Color3.fromHex(color)
        p.Material=if glow then Enum.Material.Neon else Enum.Material.Metal
        p.Parent=model
        return p
    end
    model.PrimaryPart=part("Deck",0,0,0,14,.8,16,"223455")
    part("Hull",0,1,-7,10,2,4,"D6EBEC")
    part("Cockpit",0,2.4,-7,8,1.2,3,"30809F")
    part("Hatch",0,.44,7,6,.1,2,"FFBA52",true)
    for _,side in {-1,1} do
        part("Rail",side*6.8,.9,0,.4,1,14,"D6EBEC")
        part("Engine",side*8,.6,1,2.2,2,9,"415887")
        part("Thruster",side*8,.6,5.6,1.8,1.6,.35,"42ECE2",true)
        part("Beacon",side*8,1.7,0,.5,.2,6,"42ECE2",true)
        for i=1,4 do part("Stand",side*3,.45,3*i-7.5,4,.1,2.6,"457388") end
    end
    return model
end

return function(profiles,homes,alive,near,all,mark)
    local self={phase="idle",energy=0,count=0,retry=0}
    local gate=Instance.new("Part")
    gate.Name="EvacGate"
    gate.Anchored,gate.CanCollide,gate.CanTouch,gate.CanQuery=true,false,false,false
    gate.Transparency=1
    gate.Position=pad+Vector3.new(0,2,9)
    local prompt=Instance.new("ProximityPrompt")
    prompt.ObjectText="Tàu sơ tán"
    prompt.ActionText="Lên tàu về nhà"
    prompt.RequiresLineOfSight=false
    prompt.HoldDuration=.45
    prompt.MaxActivationDistance=10
    prompt.Enabled=false
    prompt.Parent=gate
    gate.Parent=workspace
    local ship=craft()
    local seats={}
    local function start()
        self.start=now()
        self.phase,self.retry="alert",0
    end
    function self:view(p)
        return {energy=self.energy,phase=self.phase,count=self.count,retry=self.retry,
            closes=self.start and self.start+120,position=gate.Position,aboard=p.aboard~=nil}
    end
    function self:charge()
        self.energy+=1
        if self.phase=="idle" and now()>=self.retry then start() end
    end
    function self:recall()
        if self.phase~="idle" or self.energy<1 or now()<self.retry or not gate.Parent or not prompt.Parent then return false end
        start()
        all(nil,"Đã gọi lại tàu sơ tán.")
        return true
    end
    function self:leave(p)
        if not p.aboard then return end
        local seat=seats[p.aboard]
        seats[p.aboard],p.aboard=nil,nil
        self.count-=1
        if seat.root.Parent then seat.root.Anchored=false end
        self.changed=true
    end
    local function ride(p,cf)
        local n=p.aboard-1
        p.character:PivotTo(cf*CFrame.new(n%2==0 and -3 or 3,3.6,math.floor(n/2)*3-4.5))
    end
    function self:step()
        if not self.start then return end
        local t=now()-self.start
        local before=self.phase
        local msg
        -- An interrupted boarding must not strand an anchored character.
        if before~="flight" and (not gate:IsDescendantOf(workspace) or not prompt.Parent
            or ((before=="gather" or before=="charge" or before=="board") and not ship.Parent)) then
            for _,seat in pairs(seats) do self:leave(seat.p) end
            prompt.Enabled=false
            ship.Parent=nil
            self.start,self.phase,self.retry=nil,"idle",now()+60
            all(nil,"Bãi đáp gián đoạn. Đã giữ lại pin.")
            return
        end
        for _,seat in pairs(seats) do
            if alive(seat.user)~=seat.root or profiles[seat.user]~=seat.p or seat.p.exiting then self:leave(seat.p) end
        end
        if t>=120 and before~="flight" then
            prompt.Enabled=false
            if self.count==0 then
                self.start,self.phase,self.retry=nil,"idle",now()+60
                ship.Parent=nil
                msg="Tàu vắng khách. Giữ pin • Gọi lại ở quầy sau 60 giây."
            else
                self.energy-=1
                self.phase="flight"
                msg="Tàu đã cất cánh!"
            end
        elseif t<120 then
            self.phase=if t<15 then "alert" elseif t<75 then "gather" elseif t<90 then "charge" else "board"
            if t>=15 and not ship.Parent then
                ship:PivotTo(CFrame.new(pad))
                ship.Parent=workspace
            end
            prompt.Enabled=self.phase=="board" and self.count<8
        end
        if self.phase=="flight" then
            if t<126 then
                local cf=CFrame.new(pad+Vector3.new(0,2*(t-120)^2,0))
                ship:PivotTo(cf)
                for _,seat in pairs(seats) do ride(seat.p,cf) end
            else
                for _,seat in pairs(seats) do
                    local p=seat.p
                    p.character:PivotTo(homes[p.unit].spawn.CFrame+Vector3.new(0,4,0))
                    self:leave(p)
                    p.flights+=1
                    p.seq+=1
                    mark(seat.user,p,"Evacuate")
                end
                ship.Parent=nil
                self.start,self.phase=nil,"idle"
                if self.energy>0 then start() end
                msg="Tàu đã đưa hành khách về căn cứ an toàn."
            end
        end
        if before~=self.phase or self.changed then
            self.changed=false
            all(nil,msg)
        end
    end
    prompt.Triggered:Connect(function(plr)
        self:step()
        local p=profiles[plr]
        if self.phase~="board" or self.count>=8 or not p or p.aboard or p.dead or p.search
            or p.world or p.training or p.stall or p.exiting or p.redeeming or not near(plr,gate,10) then return end
        local root=alive(plr)
        if root.Anchored or root.Parent~=p.character then return end
        for i=1,8 do
            if not seats[i] then
                seats[i]={p=p,user=plr,root=root}
                p.aboard=i
                self.count+=1
                root.Anchored=true
                ride(p,CFrame.new(pad))
                prompt.Enabled=self.count<8
                all(nil)
                return
            end
        end
    end)
    return self
end
