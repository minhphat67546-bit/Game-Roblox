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

return function(profiles,alive,net,send,makeDrop)
    return function(player)
        local p = profiles[player]
        local now = workspace:GetServerTimeNow()
        if not p or p.dead or p.exiting or p.search or p.stall or p.world or p.aboard or p.training or p.redeeming or now < (p.nextAction or 0) then return end
        local root = alive(player)
        if not root or root.Parent ~= p.character then return end
        local activeWeapon = Loot.activeWeapon(p)
        local action = Field.action(root.Position,activeWeapon)
        if Field.safeMargin(root.Position)>=0 then return end
        local candidates = {}
        for other,profile in pairs(profiles) do
            if other~=player and not profile.aboard and not profile.world and not profile.redeeming and not profile.training and not profile.dead and not profile.exiting then
                local target = alive(other)
                if target and target.Parent==profile.character and not target.Parent:FindFirstChildOfClass("ForceField") then
                    table.insert(candidates,{root=target,player=other,profile=profile})
                end
            end
        end
        local selected = Field.target(root,action,candidates,function(target)
            return unobstructed(root,target)
        end)
        local function miss(msg)
            p.nextAction = now + 0.45
            net:FireClient(player,{effect="miss",actor=player.UserId,ready=p.nextAction,delay=.45,msg=msg})
        end
        if not selected then
            miss("Hụt • Hướng về đối thủ trong "..action.range.." stud")
            return
        end

        local target = selected.player
        local position = selected.root.Position
        local feedback,damage,down
        p.nextAction = now + action.cooldown
        if action == Field.outside then
            local drop,err = Loot.jostle(selected.profile,now)
            if not drop then miss(err) return end
            makeDrop(drop,position,selected.profile)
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
            local before = hum.Health
            hum:TakeDamage(action.damage)
            damage=math.max(0,math.ceil(before-hum.Health))
            down=before>0 and hum.Health<=0
            feedback = target.DisplayName.."  −"..damage.." HP"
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
            target=target.UserId,damage=damage,down=down,delay=action.cooldown,ready=p.nextAction,weapon=action==Field.outside and -1 or activeWeapon,msg=feedback})
    end
end
