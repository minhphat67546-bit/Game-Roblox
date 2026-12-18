-- Local model geometry, obstruction, camera clearance and cleanup.
local rb=require("@lune/roblox")
local place=rb.deserializePlace(require("@lune/fs").readFile("LastCore.rbxlx"))
local env=table.clone(rb)
local V,CF=rb.Vector3.new,rb.CFrame.new
local made={}
env.Instance={new=function(class)
    local p={class=class}
    table.insert(made,p)
    function p:Destroy() self.dead=true self.Parent=nil end
    function p:PivotTo(cf) self.cf=cf end
    return p
end}
env.RaycastParams={new=function() return {} end}
local blocked=false
local world={CurrentCamera={CFrame=CF(0,5,9)},GetServerTimeNow=function()return 2 end,
    Raycast=function()return blocked end}
env.workspace=world
local Companion=require("@lune/luau").load(place.StarterPlayer.StarterPlayerScripts.Companion.Source,
    {environment=env,debugName="Companion"})()
local root={Position=V(0,2,0),CFrame=CF(0,2,0)}
local hum={Health=100}
local player={Character={FindFirstChild=function()return root end,FindFirstChildOfClass=function()return hum end}}
local bot=Companion.new(player)
local state={unit="A",baseLv=3,bot={level=1,mode="follow",paint=1,name=1},evac={aboard=false}}
local function frame(menu)
    bot:step(state,{paint={{"X","4CE6DE"}},botNames={"Lumi"}},.05,true,menu)
end
frame(false)
local first=made[1]
assert(first.Parent==world and first.cf.Position.X>2)
assert(made[#made].Text=="Lumi")
local n=#made
frame(true)
assert(not first.Parent)
frame(false)
assert(first.Parent==world and #made==n)
blocked=true
frame(false)
assert(not first.Parent)
blocked=false
world.CurrentCamera.CFrame=CF(0,4,0)
frame(false)
assert(not first.Parent)
world.CurrentCamera.CFrame=CF(0,5,9)
state.bot.level=3
frame(false)
local nextBot=made[n+1]
assert(first.dead and nextBot.Parent==world)
local claws,dish=0,0
for _,p in made do
    if p.class=="Part" then
        assert(p.Anchored and not p.CanCollide and not p.CanQuery and not p.CanTouch)
        if p.Name=="Claw" then claws+=1 elseif p.Name=="Radar" then dish+=1 end
    end
end
assert(claws==2 and dish==1)
state.bot.mode="home"
world.CurrentCamera.CFrame=CF(0,8,-305)
frame(false)
assert((nextBot.cf.Position-V(15,3.7,-326)).Magnitude<.01)
state.evac.aboard=true
frame(false)
assert(not nextBot.Parent)
bot:destroy()
assert(nextBot.dead)
print("PASS: companion model, tools, dock, first person/obstacle/menu/aboard suppression and cleanup")
