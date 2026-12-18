-- Packaged server, Studio clock, simulated UpdateAsync and fake characters.
local server=require("./server")
local function act(s,p,op,cmd,seq)
    s:step(s.time+.1)
    return s:request(p,op,cmd,seq)
end
local function bot(s,p,action,value)
    return act(s,p,"robot",{action=action,value=value})
end
local function home(s,p)
    local store=s.stores[p.state.unit]
    p.root.Position=store.Position
    store.Locker.Triggered.dispatch(p)
end
local function use(s,p,recipe,src,i,seq)
    return act(s,p,"robot",{action="use",recipe=recipe,src=src,i=i},seq)
end
local function rescue(s,p,seq)
    return act(s,p,"robot",{action="rescue",key=p.state.key,slot=p.state.slot},seq)
end
local function ingredient(row,x,y)
    return {name=row[1],value=row[2],w=row[3],h=row[4],icon=row[5],x=x,y=y,grade=2}
end
local function profile(lv)
    return {rescues=lv>0 and 1 or 0,readyAt=0,level=lv,name=1,paint=1,mode="follow",power=lv>=3}
end

do
    local studio=server(true)
    local p=studio:join(1)
    studio:leave(p)
    assert(not studio.storeName and not next(studio.data))
    local test=server(false)
    local player=test:join(1)
    test:leave(player)
    assert(test.storeName=="LastCore_Playtest_P3_01" and test.data["p.1"].version==1)
    print("PASS: separate P3 playtest slot, Studio never calls DataStore")
end

-- A late arrival can rescue without taking an item or entering the core.
-- Include empty and full bags, just before a new slot, and an active red chest.
do
    local attempts,done,paid=0,0,0
    for _,entry in {31,296,299,1044,1820,2098,2789,3599} do
        local s=server(false)
        s:step(entry)
        local players={}
        for uid=1,8 do
            if uid%2==0 then s.data["p."..uid]={version=1,bag={{x=1,y=1,w=6,h=5}}} end
            local p=s:join(uid)
            local best,d=nil,math.huge
            for key,lid in s.lids do
                local distance=(p.root.Position-lid.Position).Magnitude
                if key:match("^Outer") and distance<d then best,d=key,distance end
            end
            assert(not s.field.inCore(s.lids[best].Position) and d<125)
            table.insert(players,{p=p,first=best,load=#p.state.bag,d=d})
        end
        s:step(entry+12) -- allow a short approach on the existing spawn route
        for _,u in players do
            local key=u.first
            if not s:open(u.p,key).bot.personal then key="Outer_03" s:open(u.p,key) end
            u.key=key
        end
        s:step(entry+20)
        for _,u in players do
            if not u.p.state.key then s:open(u.p,u.key) end
        end
        s:step(entry+30)
        for _,u in players do
            local p=u.p
            attempts+=1
            local r=rescue(s,p)
            if r.bot.rescues==1 and s.time-entry<=300 then done+=1 end
            paid+=r.cash
            assert(r.event=="robot" and #r.bag==u.load and r.cells==0 and r.found>0)
        end
    end
    assert(done==attempts and paid==0)
    print("PASS: scripted late joins at 8 server times",done,attempts,"coins",paid)
end

do
    local s=server(false)
    local p=s:join(88)
    assert(p.state.bot.level==0 and s.gallery.Gallery_A==0)
    assert(bot(s,p,"name",2).event=="notice")
    s:open(p,"Outer_03")
    assert(rescue(s,p).event=="notice")
    s:step(12)
    local rev=p.state.seq
    assert(rescue(s,p).bot.rescues==1)
    assert(rescue(s,p,rev).event=="notice")
    assert(rescue(s,p).event=="notice")
    s:request(p,"close")
    assert(bot(s,p,"name","Lumi").event=="notice")
    assert(bot(s,p,"name",4).bot.name==4)
    assert(bot(s,p,"paint",4).event=="notice")
    assert(bot(s,p,"paint",6).event=="notice")
    assert(bot(s,p,"paint",2).bot.paint==2)
    assert(bot(s,p,"mode","home").bot.mode=="home")
    p.Character.Humanoid.Health=0
    p.Character.Humanoid.Died.dispatch()
    s:spawn(p)
    assert(p.state.bot.mode=="home")
    assert(bot(s,p,"mode","hide").bot.mode=="hide")
    s:leave(p)
    local q=s:join(8)
    p=s:join(88)
    assert(p.state.unit=="E" and p.state.bot.name==4 and p.state.bot.paint==2 and p.state.bot.mode=="hide")
    assert(not p.state.bot.ready and p.state.bot.rescues==1)
    bot(s,p,"mode","follow")
    s:step(300)
    s:open(p,"Outer_03")
    s:step(311)
    assert(rescue(s,p).event=="notice")
    s:step(312)
    assert(rescue(s,p).bot.rescues==2)
    for n=3,8 do
        s:step((n-1)*300+2)
        s:open(p,"Outer_05")
        s:step((n-1)*300+12)
        assert(rescue(s,p).bot.rescues==n)
        s:request(p,"close")
        if n==3 then assert(bot(s,p,"paint",4).bot.paint==4) end
    end
    assert(bot(s,p,"paint",5).bot.paint==5)
    assert(q.state.bot.level==0 and p.state.cash==0)
    print("PASS: rescue scan, cooldown across rejoin, personal preferences, respawn, 3/8 color gates")
end

do
    local s=server(false)
    local gear=s.gear
    local plasma=ingredient(gear.items[3][1],1,1)
    local sensor=ingredient(gear.items[2][2],2,1)
    local fuse=ingredient(gear.byIcon[68].row,3,1)
    plasma.locked=true
    s.data["p.7"]={version=1,bot=profile(1),vault={plasma,sensor,fuse},baseLv=3}
    local p=s:join(7)
    assert(use(s,p,"radar","vault",1).event=="notice")
    home(s,p)
    assert(use(s,p,"radar","vault",1).event=="notice")
    act(s,p,"lock",{src="vault",i=1})
    assert(use(s,p,"arm","vault",2).event=="notice")
    assert(use(s,p,"radar","vault",2).event=="notice")
    local seq=p.state.seq
    local out=use(s,p,"radar","vault",1)
    assert(out.bot.level==2 and #out.vault==2 and s.data["p.7"].bot.level==2)
    assert(use(s,p,"radar","vault",1,seq).event=="notice")
    assert(use(s,p,"arm","vault",1).event=="notice")
    assert(use(s,p,"power","vault",2).bot.power)
    assert(use(s,p,"arm","vault",1).bot.level==3)
    assert(#p.state.vault==0 and p.state.cash==0)
    s:leave(p)
    p=s:join(7)
    assert(p.state.baseLv==3 and p.state.bot.power and p.state.bot.level==3)
    local hint=act(s,p,"radar").radar
    assert(hint and hint.position==s.lids[hint.chest].Position and hint.radar)
    s:open(p,hint.chest)
    s:step(12)
    local cmd={key=p.state.key,slot=p.state.slot,found=1}
    assert(act(s,p,"assist",cmd).event=="moved")
    s:request(p,"close")
    assert(act(s,p,"radar").radar.chest~=hint.chest)
    assert(bot(s,p,"mode","hide").bot.mode=="hide" and act(s,p,"radar").event=="notice")
    print("PASS: locked/wrong item, source, own counter, two persisted upgrades, radar skips visited chests")
end

do
    local s=server(false)
    s.data["p.1"]={version=1,bot=profile(3)}
    local p=s:join(1)
    local function help(found,seq)
        return act(s,p,"assist",{key=p.state.key,slot=p.state.slot,found=found},seq)
    end
    s:open(p,"Outer_03")
    assert(help(1).event=="notice" and #p.state.bag==0)
    s:step(12)
    local seq=p.state.seq
    assert(help(99).event=="notice")
    assert(help(1).cells==1 and #p.state.bag==1)
    assert(help(1,seq).event=="notice" and help(1).event=="notice")
    s:open(p,"Outer_05")
    s:step(22)
    assert(help(3).cells==2)
    s:open(p,"Inner_01")
    s:step(60)
    assert(help(1).event=="notice")
    s:step(1800)
    s:open(p,"Outer_01")
    s:step(1810)
    assert(help(1).event=="notice" and rescue(s,p).event=="notice")
    s:open(p,"Core_01")
    s:step(1840)
    assert(help(1).event=="notice" and not p.state.core)
    s:open(p,"Outer_11")
    s:step(1860)
    p.root.Position=s.stores.A.Position
    assert(s:request(p,"assist",{key="Outer_11",slot=6,found=3}).event=="end" and #p.state.bag==2)
    s.data["p.9"]={version=1,bot=profile(3),bag={{x=1,y=1,w=6,h=5}}}
    p=s:join(9)
    s:open(p,"Outer_07")
    s:step(1880)
    assert(help(3).event=="notice" and p.state.bagBlocked and #p.state.bag==1 and #p.state.loot==3)
    s:step(2100)
    assert(help(1).event=="notice")
    print("PASS: assisted pickup respects visibility, revision, distance, private outer only, capacity and expiry")
end

do
    local s=server(false)
    local p=s:join(2)
    home(s,p)
    act(s,p,"acceptJob",{day=0,id=1})
    s.roll=451
    s:open(p,"Outer_01")
    s:step(9)
    s:take(p)
    s:request(p,"close")
    assert(p.state.jobs.source=="bag" and p.state.bag[1].icon==49)
    local seq=p.state.seq
    assert(use(s,p,"bandage","bag",1).event=="notice" and #p.state.bag==1)
    p.Character.Humanoid.Health=90
    assert(use(s,p,"bandage","bag",1).event=="robot" and p.Character.Humanoid.Health==100)
    assert(#p.state.bag==0 and not p.state.jobs.source)
    home(s,p)
    assert(act(s,p,"finishJob",{day=0,id=1}).event=="notice")
    assert(act(s,p,"sell",{src="bag",i=1},seq).cash==0)
    assert(use(s,p,"bandage","bag",1,seq).event=="notice")
    s:leave(p)
    assert(#s:join(2).state.bag==0)
    print("PASS: bandage caps at max HP, no use at full HP, no hand-in, sale or reuse afterwards")
end

do
    local s=server(false)
    local known={fake=true}
    for id=48,55 do known["LC"..id]=true end
    s.data["p.5"]={version=1,bot=profile(1),discovered=known,cash=5000}
    local p=s:join(5)
    assert(s.gallery.Gallery_A==2 and bot(s,p,"paint",6).bot.paint==6)
    local q=s:join(6)
    assert(s.gallery.Gallery_E==0 and not q.state.discovered.LC49)
    q.root.Position=s.stores.A.Position
    assert(act(s,q,"base").event=="notice" and act(s,q,"all").event=="notice")
    home(s,p)
    assert(act(s,p,"base").baseLv==2)
    s:leave(p)
    assert(not s.gallery.Gallery_A)
    local other=s:join(7)
    assert(s.gallery.Gallery_A==0 and other.state.baseLv==1)
    p=s:join(5)
    assert(p.state.unit=="C" and s.gallery.Gallery_C==2 and p.state.bot.paint==6 and p.state.baseLv==2)
    print("PASS: gallery tiers, collector paint, private inventory, reset and correct owner on another dock")
end

do
    local s=server(false)
    local plasma=ingredient(s.gear.items[3][1],1,1)
    s.data["p.12"]={version=1,bot=profile(1),bag={plasma}}
    local p=s:join(12)
    home(s,p)
    local cmd={action="use",recipe="radar",src="bag",i=1}
    s.onWarn=function()end
    s.beforeUpdate=function()error("connection unavailable")end
    s.spawnTask(function() s:request(p,"robot",cmd) end)
    s:step(.1)
    s:request(p,"sell",{src="bag",i=1})
    s:step(2)
    s:step(4)
    assert(p.state.event=="notice" and #p.state.bag==1 and p.state.cash==0 and p.state.bot.level==1)
    s.beforeUpdate=nil
    local attempts=0
    s.afterWrite=function()
        attempts+=1
        if attempts==1 then error("lost acknowledgement") end
    end
    s.spawnTask(function() s:request(p,"robot",cmd) end)
    s:step(4.1)
    s:leave(p)
    s:step(6) s:step(7)
    assert(not s.data["p.12"].lock)
    p=s:join(12)
    assert(p.state.bot.level==2 and #p.state.bag==0 and p.state.cash==0)
    print("PASS: concurrent sale, unavailable save, retry, lost upgrade reply, exit and restored robot")
end

do
    local s=server(false)
    local p=s:join(1)
    s:request(p,"sync","Touch")
    s:open(p,"Outer_03")
    s:step(10)
    rescue(s,p)
    s:step(11)
    s:take(p)
    s:request(p,"close")
    home(s,p)
    act(s,p,"all")
    act(s,p,"all")
    s:open(p,"Outer_05")
    s:open(p,"Outer_05")
    local n={}
    for _,e in s.events do
        assert(e.fields.CustomField02=="P3")
        n[e.name]=(n[e.name] or 0)+1
    end
    for _,key in {"LC_RescueOffer","LC_Rescue","LC_FirstDeposit","LC_SecondTrip"} do assert(n[key]==1,key) end
    print("PASS: one rescue offer, one rescue, one first deposit and first subsequent outer opening")
end
