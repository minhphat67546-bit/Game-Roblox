-- Use one movement model for all snapshots, including P1 which predates sprint.
local rb = require("@lune/roblox")
local luau = require("@lune/luau")
local fs = require("@lune/fs")
local env = table.clone(rb)
local signal = {Connect=function() end}
local services = {
    Players={}, RunService={},
    ReplicatedStorage={WaitForChild=function() return "Gear" end},
    UserInputService={InputBegan=signal,InputEnded=signal,InputChanged=signal,WindowFocusReleased=signal},
}
env.game={GetService=function(_,key) return assert(services[key]) end}
local field=require("../src/shared/Field")
env.require=function(key) assert(key=="Gear") return {field=field} end
local motion=luau.load(fs.readFile("src/client/Movement.luau"),{environment=env})()
local step=1/30
local function runner()
    local s=motion.createState()
    local _,speed,maximum=field.fitness(0)
    s.sprintSpeed,s.maxStamina,s.stamina=speed,maximum,maximum
    s.sprintHeld=true
    return s
end
local function travel(s,dist,idle)
    if not s then return dist/field.walkSpeed end
    while idle>0 do
        local dt=math.min(step,idle)
        motion.stepState(s,dt,false)
        idle-=dt
    end
    local elapsed=0
    while dist>0 do
        local dt=math.min(step,dist/s.sprintSpeed)
        local speed=motion.stepState(s,dt,true)
        assert(speed>0)
        elapsed+=dt
        dist-=speed*dt
        if dist<0.00001 then break end
    end
    return elapsed
end
local s=runner()
assert(travel(s,50,0)<travel(nil,50,0) and s.stamina<s.maxStamina)
travel(s,0,10)
assert(s.stamina==s.maxStamina)
assert(travel(s,400,0)>400/s.sprintSpeed)
return {runner=runner,travel=travel}
