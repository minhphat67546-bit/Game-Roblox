--!strict
-- Camera distance changes only inside the ViewportFrame. Touch coordinates
-- are copied, since Roblox updates the same InputObject as a finger moves.
local Inspection = {}
Inspection.__index = Inspection

type Point = {x:number, y:number}
type Data = {
    yaw:number, pitch:number, zoom:number, shownZoom:number, auto:boolean,
    pointers:{[any]: Point}, count:number,
}
export type State = typeof(setmetatable({} :: Data,Inspection))

function Inspection.reset(self:State)
    self.yaw=-.3
    self.pitch=.18
    self.zoom=1
    self.shownZoom=1
    self.auto=true
    self.pointers={}
    self.count=0
end

function Inspection.new():State
    local self=setmetatable({} :: Data,Inspection)
    Inspection.reset(self)
    return self
end

function Inspection.magnify(self:State,ratio:number)
    self.zoom=math.clamp(self.zoom*ratio,.65,2.2)
end

function Inspection.begin(self:State,key:any,x:number,y:number)
    if self.count>=2 or self.pointers[key] then return end
    self.pointers[key]={x=x,y=y}
    self.count+=1
end

function Inspection.move(self:State,key:any,x:number,y:number,width:number)
    local old=self.pointers[key]
    if not old or width<=0 then return end
    self.auto=false
    if self.count==2 then
        for other,p in self.pointers do
            if key==other then continue end
            local before=math.sqrt((old.x-p.x)^2+(old.y-p.y)^2)
            local after=math.sqrt((x-p.x)^2+(y-p.y)^2)
            if before>=8 and after>=8 then self:magnify(after/before) end
            break
        end
    else
        self.yaw=(self.yaw+(x-old.x)*math.pi*2/width)%(2*math.pi)
        self.pitch=(self.pitch+(y-old.y)*math.pi*2/width)%(2*math.pi)
    end
    old.x,old.y=x,y
end

function Inspection.finish(self:State,key:any)
    if self.pointers[key] then
        self.pointers[key]=nil
        self.count-=1
    end
end

function Inspection.clear(self:State)
    table.clear(self.pointers)
    self.count=0
end

function Inspection.step(self:State,dt:number):number
    if self.count==0 and self.auto then self.yaw=(self.yaw+dt*.38)%(2*math.pi) end
    self.shownZoom+=(self.zoom-self.shownZoom)*(1-math.exp(-dt*18))
    return 3.68/self.shownZoom
end
return Inspection
