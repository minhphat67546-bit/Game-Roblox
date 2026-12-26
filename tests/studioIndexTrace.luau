-- Paste once in the Studio CLIENT command bar after PackHUD mounts.
-- Run again to stop. No game source edits, input injection or remotes.
-- Pair with a Studio logpoint on net:FireServer("act") in LootHUD.
-- Log "INDEX act" there. A world hit alone does not prove an attack.
local run=game:GetService("RunService")
assert(run:IsStudio() and run:IsClient(),"Studio client only")
local input=game:GetService("UserInputService")
local gui=game:GetService("Players").LocalPlayer.PlayerGui
local hud=assert(gui:FindFirstChild("PackHUD"),"Wait for PackHUD")
local key="LastCoreIndexTraceStop"
local previous=hud:FindFirstChild(key)
if previous then previous:Destroy() return end
local marker=Instance.new("Folder")
marker.Name=key
marker.Parent=hud
local connections={}
local watched={}
local sequence=0
local function log(...)
    print("INDEX",sequence,math.floor(os.clock()*1000),...)
end
local function monitor(signal,fn)
    table.insert(connections,signal:Connect(fn))
end
marker.Destroying:Connect(function()
    for _,connection in connections do connection:Disconnect() end
    for _,links in watched do
        for _,link in links do link:Disconnect() end
    end
    table.clear(watched)
    table.clear(connections)
    log("stop")
end)
local function watch(obj)
    if not marker.Parent or not obj.Parent or watched[obj] or not obj:IsA("GuiButton") then return end
    local name=obj.Name
    if name~="IndexButton" and name~="CloseIndex" and name~="Card_LC48" then return end
    -- Destroying a button automatically disconnects its own listeners.
    local links={}
    watched[obj]=links
    links[1]=obj.Activated:Connect(function()
        if marker.Parent then log("Activated",name) end
    end)
    links[2]=obj.Destroying:Connect(function()
        watched[obj]=nil
        if marker.Parent then log("Destroying",name) end
    end)
end
for _,obj in hud:GetDescendants() do watch(obj) end
monitor(hud.DescendantAdded,function(obj)
    if obj:IsA("GuiButton") then task.defer(watch,obj) end
end)
local function pointer(event,processed,phase)
    if event.UserInputType~=Enum.UserInputType.MouseButton1 then return end
    if phase=="down" then sequence+=1 end
    local pos=event.Position
    local hits=gui:GetGuiObjectsAtPosition(pos.X,pos.Y)
    local index=hud:FindFirstChild("IndexButton",true)
    local hit=false
    for _,item in hits do
        if index and (item==index or item:IsDescendantOf(index)) then hit=true break end
    end
    log(phase,"event",pos,"mouse",input:GetMouseLocation(),"processed",processed,
        "behavior",input.MouseBehavior.Name,"GUI count",#hits,"Index hit",hit,
        "Index rect",index and index.AbsolutePosition,index and index.AbsoluteSize)
end
monitor(input.InputBegan,function(event,used)
    if event.KeyCode==Enum.KeyCode.V then log("V",used,input.MouseBehavior.Name) end
    pointer(event,used,"down")
end)
monitor(input.InputEnded,function(event,used) pointer(event,used,"up") end)
monitor(input.WindowFocused,function() log("focused") end)
monitor(input.WindowFocusReleased,function() log("unfocused") end)
log("ready")
