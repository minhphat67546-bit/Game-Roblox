-- Clients request one action without specifying a victim, weapon, item or damage.
local Field = require(game:GetService("ReplicatedStorage"):WaitForChild("Field"))
local Loot = require(script.Parent:WaitForChild("Loot"))

local function unobstructed(root,target)
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = {root.Parent}
    params.RespectCanCollide = true
    local hit = workspace:Raycast(root.Position,target.Position-root.Position,params)
    return not hit or hit.Instance:IsDescendantOf(target.Parent)
end

return function(profiles,alive,net,send,makeDrop,robbery)
    return function(player)
        local p = profiles[player]
        local now = workspace:GetServerTimeNow()
        if not p or p.dead or p.exiting or p.search or now < (p.nextAction or 0) then return end
        local root = alive(player)
        if not root or root.Parent ~= p.character then return end
        local activeWeapon = Loot.activeWeapon(p)
        local action = Field.action(root.Position,activeWeapon)
        local candidates = {}
        for other,profile in pairs(profiles) do
            if other~=player and not profile.dead and not profile.exiting then
                local target = alive(other)
                if target and target.Parent==profile.character and not target.Parent:FindFirstChildOfClass("ForceField") then
                    table.insert(candidates,{root=target,player=other,profile=profile})
                end
            end
        end
        local selected = Field.target(root,action,candidates,function(target)
            return unobstructed(root,target)
        end)
        -- The accepted action is also the single visual cue on every client.
        -- Character identity lets clients drop a late cue after a respawn.
        -- Reserve the action before any outward effects (including inventory
        -- updates or damage callbacks). A reentrant request cannot hit twice.
        p.nextAction = now + (selected and action.cooldown or 0.45)
        if p.held and activeWeapon>0 then
            p.held=nil
            send(player)
        end
        local function miss(msg)
            p.nextAction = now + 0.45
            net:FireClient(player,{effect="miss",actor=player.UserId,character=p.character,
                swingWeapon=activeWeapon,ready=p.nextAction,msg=msg})
            for observer in pairs(profiles) do
                if observer~=player then
                    net:FireClient(observer,{effect="whiff",actor=player.UserId,character=p.character,
                        swingWeapon=activeWeapon,ready=p.nextAction})
                end
            end
        end
        if not selected then
            miss("Hướng về đối thủ cùng vùng, trong "..action.range.." stud.")
            return
        end

        local target = selected.player
        local position = selected.root.Position
        local feedback
        if action == Field.outside then
            local drop,err = Loot.jostle(selected.profile,now)
            if not drop then miss(err) return end
            makeDrop(drop,position,selected.profile)
            if robbery then robbery("jostle",player,position,drop.items,target.UserId) end
            local name = drop.items[1].name
            send(target,"Bạn làm rơi "..name.." • Bảo vệ "..Field.protection.." giây.","jostle")
            feedback = target.DisplayName.." làm rơi "..name
        else
            -- Reveal the equipped weapon when attacking with a relic on display.
            if p.held then
                p.held = nil
                send(player)
            end
            local hum = selected.root.Parent:FindFirstChildOfClass("Humanoid")
            local dmg = action.damage
            local absorbed = 0
            local tp = selected.profile
            if tp.shield and tp.shield > 0 and (tp.shieldUntil or 0) > now then
                absorbed = math.min(tp.shield, dmg)
                tp.shield -= absorbed
                dmg -= absorbed
                if tp.shield <= 0 then tp.shield, tp.shieldUntil = 0, 0 end
                send(target)
            end
            local before = hum.Health
            if dmg > 0 then hum:TakeDamage(dmg) end
            local lostHp = math.ceil(before - hum.Health)
            if absorbed > 0 and lostHp > 0 then
                feedback = target.DisplayName.."  −"..absorbed.." Giáp  −"..lostHp.." HP"
            elseif absorbed > 0 then
                feedback = target.DisplayName.."  −"..absorbed.." Giáp"
            else
                feedback = target.DisplayName.."  −"..lostHp.." HP"
            end
            if activeWeapon > 0 then
                local cur,_,broke = Loot.wearWeapon(p)
                if broke then
                    feedback = feedback.." • "..action.label.." đã hỏng!"
                elseif cur <= 4 then
                    feedback = feedback.." • Độ bền "..cur
                end
                send(player)
            end
        end
        net:FireAllClients({effect="strike",from=root.Position,to=position,actor=player.UserId,
            target=target.UserId,ready=p.nextAction,character=p.character,swingWeapon=activeWeapon,weapon=action==Field.outside and -1 or activeWeapon,msg=feedback})
    end
end
