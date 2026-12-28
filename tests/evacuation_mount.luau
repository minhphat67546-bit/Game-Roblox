-- Run from repo root. Real Luau renderer and V4 styles, mock geometry and signals.
local fs=require("@lune/fs")
local luau=require("@lune/luau")
local r=require("@lune/roblox")
local fixture=require("./evacuation_fixture")
local V=r.Vector2
local function signal()
    local s={}
    function s:Connect(fn)
        self.fn=fn
        return {Disconnect=function() self.fn=nil end}
    end
    function s:fire(...) if self.fn then self.fn(...) end end
    return s
end
local function node(class,parent)
    local n={ClassName=class,children={},InputBegan=signal(),InputEnded=signal(),MouseLeave=signal(),
        Activated=signal(),change=signal(),CanvasPosition=V.zero}
    function n:GetPropertyChangedSignal() return self.change end
    function n:ClearAllChildren() self.children={} end
    setmetatable(n,{
        __newindex=function(t,k,v)
            if k=="Parent" then table.insert(v.children,t) end
            rawset(t,k,v)
        end,
        __index=function(t,k)
            if k=="AbsolutePosition" then
                return t.Parent.AbsolutePosition+V.new(t.Position.X.Offset,t.Position.Y.Offset)
            elseif k=="AbsoluteSize" then
                return V.new(t.Size.X.Offset,t.Size.Y.Offset)
            end
        end,
    })
    if parent then n.Parent=parent end
    return n
end
local env={Instance={new=node}}
for _,key in {"Color3","ColorSequence","ColorSequenceKeypoint","UDim","UDim2","Enum","Vector2"} do env[key]=r[key] end
local function load(name)
    return luau.load(fs.readFile((if name=="EvacuationUI" then "evacuation/src/client/" else "src/client/")..name..".luau"),{environment=env,debugName=name})()
end
local UI=load("EvacuationUI")
local root=node("Frame")
local function find(n,id)
    if n.Name==id then return n end
    for _,v in n.children do
        local got=find(v,id)
        if got then return got end
    end
end
local function get(id) return assert(find(root,id),id) end
local function el(p,x,y,w,h)
    local f=node("Frame",p)
    f.Position=r.UDim2.fromOffset(x,y)
    f.Size=r.UDim2.fromOffset(w,h)
    return f
end
local function label(p,s,x,y,w,h)
    local f=el(p,x,y,w,h)
    f.ClassName="TextLabel"
    f.Text=s
    return f
end
local function btn(p,s,x,y,w,h,_,_,fn)
    local f=label(p,s,x,y,w,h)
    f.ClassName="TextButton"
    f.press=fn
    return f
end
local now,blocked,captured,sent=1000,false,false,{}
local theme={}
for k,v in require("@lune/serde").decode("json",fs.readFile("docs/ui/tokens.json")).palette do theme[k]=r.Color3.fromHex(v) end
local host={root=root,el=el,text=label,btn=btn,theme=theme,style=load("PackStyle"),
    layout=require("../src/client/PackLayout"),grid=require("../src/shared/SlotGrid"),
    colors={"D2DFE6","63E6A5","58B5FF","CE91FF","FFD064","FF515C"},
    clock=function() return now end,blocked=function() return blocked end,
    capture=function(on) captured=on end,intent=function(req) table.insert(sent,req) end,
    step=signal(),input={InputChanged=signal(),InputEnded=signal()}}
local function slot(name,parent)
    local v=node("Frame",parent)
    v.Name=name
    v.Text="V4"
    v.Visible=true
    function v:FindFirstChild(id) return find(self,id) end
    return v
end
local hud=slot("FlightHUD")
local goal=slot("CellGoal",hud)
local timer=slot("GoalTitle",goal)
local hint=slot("GoalHint",goal)
slot("Cells",goal)
local wallet=slot("Wallet",hud)
for _,id in {"Home","Coins","Capacity"} do slot(id,wallet) end
for _,id in {"HomeBlip","Risk","Minimap","IndexButton","PackButton","Vitals"} do slot(id,hud) end
local right=slot("V4Bag")
local bag=slot("Grid_bag",right)
host.flight={root=hud}
host.bagGrid=function() return bag end
local function geometry(n)
    if n.ClassName=="TextButton" then
        local pos=n.AbsolutePosition-root.AbsolutePosition
        local size=n.AbsoluteSize
        assert(size.X>=44 and size.Y>=44,n.Name)
        assert(pos.X>=0 and pos.Y>=0 and pos.X+size.X<=root.AbsoluteSize.X and pos.Y+size.Y<=root.AbsoluteSize.Y,n.Name)
    end
    for _,child in n.children do geometry(child) end
end
local function start(tile)
    local event={UserInputType=r.Enum.UserInputType.Touch,Position=tile.AbsolutePosition+V.new(10,10)}
    tile.InputBegan:fire(event)
    return event
end
for _,d in {{705,338,44,12,46},{705,338,62,34,68},{874,402,62,12,58},{1366,768,24,24,54}} do
    for _,left in {d[3],d[4]} do
        now=1000
        sent={}
        root.AbsoluteSize=V.new(d[1]-d[3]-d[4],d[2]-d[5]-12)
        root.AbsolutePosition=V.new(left,d[5])
        local view=UI.mount(host)
        local lobby=fixture(1,"lobby")
        for _,id in {"shop","upgrade","trade","persistentStorage"} do lobby.allowed[id]=true end
        view:update(lobby)
        local staleShop=get("shop").press
        geometry(root)
        local old=get("deploy").press
        local s=fixture(2)
        s.chest.items[6].revealed=false
        s.chest.items[6].progress=.65
        view:update(s)
        assert(timer.Text=="06:00" and hint.Text==s.objective)
        for _,id in {"shop","upgrade","trade","persistentStorage"} do assert(not find(root,id)) end
        for _,id in {"IndexButton","PackButton","Vitals"} do assert(find(hud,id).Text=="V4") end
        staleShop()
        old()
        assert(#sent==0)
        geometry(root)
        get("Inspect").press()
        assert(captured and bag.Parent==get("bag"))
        geometry(root)
        assert(get("Covered").Text=="65%")
        host.input.InputEnded:fire(start(get("RaidTile")))
        assert(get("ItemDetail").Text:find("Dây đồng"))
        start(get("Covered").Parent)
        assert(not get("ItemDetail").Text:find("Dây đồng") and not get("take").Active)
        local input=start(get("RaidTile"))
        input.Position=get("bag").AbsolutePosition+V.new(10,10)
        host.input.InputChanged:fire(input)
        assert(get("DragPreview"))
        root.change:fire()
        host.input.InputEnded:fire(input)
        assert(#sent==0)
        input=start(get("RaidTile"))
        input.Position=get("bag").AbsolutePosition+V.new(10,10)
        host.input.InputEnded:fire(input)
        assert(#sent==1 and sent[1].op=="move" and sent[1].x==1 and sent[1].y==1)
        get("Close").press()
        assert(not captured and bag.Parent==right)
        blocked=true
        get("Inspect").press()
        host.step:fire()
        assert(not captured and not root.Visible)
        blocked=false
        host.step:fire()
        get("Inspect").press()
        now=1360
        host.step:fire()
        assert(not captured and timer.Text=="00:00" and not find(root,"Inspect"))
        view:destroy()
        assert(timer.Text=="V4" and bag.Parent==right)
        assert(not host.step.fn and #sent==1)
        print("PASS mount, tap, redraw, rotate, drop, close, Index gate, expiry",d[1],left)
    end
end
