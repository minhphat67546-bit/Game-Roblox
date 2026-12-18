-- Playable route through the actual place prompts and server, with simulated players.
local server=require("./server")
local function use(p,part)
    p.root.Position=part.Position
    part.prompt.Triggered.dispatch(p)
end
local function depart(s,p)
    local gate=s.ports["Launch_"..p.state.unit].Lift
    use(p,gate)
    assert(not p.state.expedition.unlocked and not p.state.expedition.id)
    local store=s.stores[p.state.unit]
    p.root.Position=store.Position
    local job={id=2,day=0}
    assert(s:request(p,"acceptJob",job).jobs.id==2)
    s:open(p,"Outer_03")
    s:step(s.time+20)
    assert(s:take(p).jobs.source=="bag")
    s:request(p,"close")
    p.root.Position=store.Position
    s:step(s.time+.1)
    assert(s:request(p,"finishJob",job).expedition.unlocked)
    use(p,gate)
    assert(p.state.expedition.id==1)
end
for _,n in {1,2,4,8} do
    local studio=n~=1
    local s=server(studio)
    local team={}
    local moon=s.ports.Planet_1
    for i=1,n do
        local p=s:join(i)
        depart(s,p)
        table.insert(team,p)
    end
    local a=team[1]
    if studio then
        use(a,moon.Forward)
        assert(a.state.expedition.id==1)
    end
    for i=1,3 do use(a,moon["Node"..i]) end
    local health=3+2*(n-1)
    assert(a.state.expedition.hp==health and a.state.expedition.phase=="warn")
    while health>0 do
        if n>1 then use(team[2],moon.Support) end
        for i=1,3 do
            local spot=moon["Node"..i].Position
            local safe=true
            for _,p in team do
                if (p.state.expedition.danger-spot).Magnitude<20 then safe=false end
            end
            if safe then
                for _,p in team do p.root.Position=spot end
                break
            end
        end
        s:step(s.time+3.6)
        assert(a.state.expedition.phase=="open")
        for i=1,math.max(1,n-1) do
            if health==0 then break end
            use(team[i],moon.Weak)
            use(team[i],moon.Weak)
            health-=1
            assert(a.state.expedition.hp==health)
        end
        if health>0 then s:step(s.time+8.1) end
    end
    for _,p in team do
        assert(p.state.expedition.awards["1"] and p.state.bot.crystal)
        assert(p.state.circuit.xp==30)
        assert(p.Character.Humanoid.Health==100)
    end
    if studio then
        use(a,moon.Forward)
        local mars=s.ports.Planet_2
        assert(a.state.expedition.id==2)
        s:step(s.time+18.1)
        assert(a.Character.Humanoid.Health==80)
        for i=1,3 do use(a,mars["Node"..i]) end
        use(a,mars.Forward)
        local ice=s.ports.Planet_3
        assert(a.state.expedition.id==3)
        use(a,ice.Node1)
        assert(a.state.expedition.count==0)
        use(a,ice.Node2)
        s:step(s.time+45.1)
        assert(a.state.expedition.count==0)
        for _,i in {2,1,3} do use(a,ice["Node"..i]) end
        assert(a.state.expedition.awards["3"] and a.state.circuit.xp==90)
        use(a,ice.Home)
    else
        assert(a.state.expedition.position==moon.Home.Position)
        use(a,moon.Home)
        s:leave(a)
        a=s:join(1)
        assert(a.state.bot.crystal and a.state.circuit.xp==30)
    end
    assert(not a.state.expedition.id and a.state.cash==s.gear.jobs[2].reward)
    print("PASS: expedition, party",n)
end
