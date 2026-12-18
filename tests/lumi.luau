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
local function ingredient(row,x,y)
    return {name=row[1],value=row[2],w=row[3],h=row[4],icon=row[5],x=x,y=y,grade=2}
end
local function profile(lv)
    return {level=lv,name=1,paint=1,mode="follow",power=lv>=3}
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
    assert(s:take(p).event=="moved")
    s:request(p,"close")
    assert(act(s,p,"radar").radar.chest~=hint.chest)
    assert(bot(s,p,"mode","hide").bot.mode=="hide" and act(s,p,"radar").event=="notice")
    print("PASS: locked/wrong item, source, own counter, two persisted upgrades, radar skips visited chests")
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
    assert(use(s,p,"bandage","bag",1).event=="notice" and p.Character.Humanoid.Health==90)
    home(s,p)
    assert(act(s,p,"acceptJob",{day=0,id=2}).jobs.id==2)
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

    s:leave(p)
    assert(not s.gallery.Gallery_A)
    local other=s:join(7)
    assert(s.gallery.Gallery_A==0 and other.state.baseLv==1)
    p=s:join(5)
    assert(p.state.unit=="C" and s.gallery.Gallery_C==2 and p.state.bot.paint==6 and p.state.baseLv==1)
    print("PASS: gallery tiers, collector paint, private inventory, reset and correct owner on another dock")
end

