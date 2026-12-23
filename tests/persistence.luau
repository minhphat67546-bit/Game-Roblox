-- P0 04/05. Reproduce a saved item changing hands while UpdateAsync is down.
local server=require("./server")
local function setup()
    local sim=server(false)
    sim.data["p.1"]={version=1,delivered=4,cash=3100,
        bag={{name="At risk",value=250,w=1,h=1,x=1,y=1,icon=1,grade=1,risk=true,locked=true}}}
    local owner,visitor=sim:join(1),sim:join(2)
    owner.root.Position=sim.lids.Core_01.Position
    sim.onWarn=function(msg)
        assert(msg:find("offline",1,true),msg)
    end
    return sim,owner,visitor
end
local function verifyTransfer(sim,visitor,pack)
    assert(#sim.data["p.1"].bag==0 and not sim.data["p.1"].lock)
    local received=sim:pickup(visitor,pack)
    assert(#received.bag==1 and received.bag[1].locked and not pack.Parent)
    assert(#sim:pickup(visitor,pack).bag==1)
    visitor.root.Position=sim.stores.E.Position
    sim:leave(visitor)
    local restored=sim:join(1).state
    assert(#restored.bag==0 and restored.cash==3100 and restored.delivered==4)
    assert(not restored.core and restored.cells==0)
    assert(#sim:join(2).state.bag==1)
end

local sim,owner,visitor=setup()
local attempts=0
sim.beforeUpdate=function(key)
    if key=="p.1" then
        attempts+=1
        if attempts<=3 then error("offline") end
    end
end
sim:leave(owner)
assert(#sim.drops==1)
local pack=sim.drops[1]
assert(#sim:pickup(visitor,pack).bag==0 and pack.Parent,"drop became lootable while still in the saved bag")
sim:step(1.5)
sim:step(3)
assert(attempts==3 and #sim.data["p.1"].bag==1)
sim:step(6)
assert(attempts==4)
verifyTransfer(sim,visitor,pack)
print("PASS: exit retries after three failed writes, one transfer and two reloads")

-- A slow autosave taken before death must not release the pack when it finishes.
local slow,donor,rival=setup()
local writes=0
slow.beforeUpdate=function(key)
    if key=="p.1" then
        writes+=1
        coroutine.yield(2)
    end
end
slow:step(48)
assert(writes==1)
donor.Character.Humanoid.Health=0
donor.Character.Humanoid.Died.dispatch()
assert(#slow.drops==1 and #donor.state.bag==0)
local waiting=slow.drops[1]
slow:step(50)
slow:step(50.1)
assert(writes==2 and #slow.data["p.1"].bag==1)
assert(#slow:pickup(rival,waiting).bag==0 and waiting.Parent,"stale autosave released a drop")
slow:leave(donor)
slow:step(52.2)
slow:step(52.3)
assert(writes==3 and #slow.data["p.1"].bag==0)
slow:step(54.4)
slow.beforeUpdate=nil
verifyTransfer(slow,rival,waiting)
print("PASS: older autosave in flight at death, exit during loss save, no stale transfer")

-- A complete outage may leave only the old snapshot. Never give another
-- player a second copy, including after all retries or after lease expiry.
local outage,lost,other=setup()
local failures=0
outage.onWarn=function(msg)
    assert(msg:find("offline",1,true) or msg:find("chưa lưu",1,true),msg)
end
outage.beforeUpdate=function(key)
    if key=="p.1" then failures+=1 error("offline") end
end
outage:leave(lost)
local unavailable=outage.drops[1]
for _,t in {1.5,3,6,10.5,16.5,119.99} do
    outage:step(t)
    assert(#outage:pickup(other,unavailable).bag==0 and unavailable.Parent)
end
assert(failures==6)
outage:step(121)
assert(not unavailable.Parent)
outage.beforeUpdate=nil
outage:step(151)
assert(#outage:join(1).state.bag==1 and #other.state.bag==0)
print("PASS: unavailable storage through exit, pack expiry, only the last saved copy survives")

-- The write succeeded, but the response was lost. Retrying the release
-- must recognize its own commit without overwriting a newer session.
local ack,exiting,recipient=setup()
local committed=0
ack.afterWrite=function(key)
    if key=="p.1" then
        committed+=1
        if committed==1 then error("offline after commit") end
    end
end
ack:leave(exiting)
local uncertain=ack.drops[1]
assert(#ack.data["p.1"].bag==0 and #ack:pickup(recipient,uncertain).bag==0)
ack:step(1.5)
assert(committed==1)
verifyTransfer(ack,recipient,uncertain)
print("PASS: missing release acknowledgement, commit confirmed without replay")

-- The same durability rule applies to outer-ring jostles, not just deaths.
local street,victim,striker=setup()
local v=require("@lune/roblox").Vector3.new
striker.root.Position=v(0,3,134)
victim.root.Position=v(0,3,130)
street.beforeUpdate=function(key)
    if key=="p.1" then coroutine.yield(1) end
end
street:request(striker,"act")
local fallen=street.drops[1]
assert(street.effect.target==victim.UserId and victim.state.event=="jostle")
assert(#street:pickup(striker,fallen).bag==0 and #street.data["p.1"].bag==1)
street:step(1)
assert(#street.data["p.1"].bag==0 and #street:pickup(striker,fallen).bag==1)
assert(not fallen.Parent and #street:pickup(victim,fallen).bag==0)
print("PASS: outer jostle waits for saved removal before the first pickup")

local retry,leaver,collector=setup()
retry.afterWrite=function(key)
    if key=="p.1" then
        retry.afterWrite=nil
        error("offline after commit")
    end
end
retry:leave(leaver)
retry:step(1)
local fresh=retry:join(1)
local newLock=retry.data["p.1"].lock
assert(newLock and #fresh.state.bag==0)
retry:step(1.5)
assert(retry.data["p.1"].lock==newLock and #retry:pickup(collector,retry.drops[1]).bag==1)
retry:leave(fresh)
assert(not retry.data["p.1"].lock and #retry.data["p.1"].bag==0)
print("PASS: delayed release retry preserves a new profile session")

-- Home Sweet Home: appearance follows the owner, not the assigned plot.
do
    local homes=server(false)
    homes.data["p.71"]={version=1,cash=567,vault={
        {name="Test",grade=2,icon=1,value=75,x=1,y=1,w=1,h=1},
        {name="Rare",grade=4,icon=2,value=55,x=2,y=1,w=1,h=1},
    }}
    local owner=homes:join(71)
    local visitor=homes:join(72)
    local desk=homes.stores[owner.state.unit].Position
    owner.root.Position=desk
    visitor.root.Position=desk
    assert(owner.state.homeTheme==1 and not owner.state.homeShow)
    assert(owner.LastCoreInterior:match(":0:0$"))
    homes:step(1)
    assert(homes:request(visitor,"interior","theme").homeTheme==1)
    local old=owner.state.seq
    assert(homes:request(owner,"interior","theme").homeTheme==2)
    homes:step(1.1)
    assert(not homes:request(owner,"interior","flip").homeFlip)
    homes:step(2)
    assert(not homes:request(owner,"interior","flip",old).homeFlip)
    homes:step(3)
    assert(homes:request(owner,"interior","flip").homeFlip)
    homes:step(4)
    assert(homes:request(owner,"interior","show").homeShow)
    assert(owner.LastCoreInterior:match(":2:1$"))
    homes:leave(owner)
    local replacement=homes:join(73)
    assert(not replacement.state.homeShow and replacement.state.homeTheme==1)
    local back=homes:join(71)
    assert(back.state.homeShow and back.state.homeFlip and back.state.homeTheme==2)
    assert(back.state.cash==567 and #homes.data["p.71"].vault==2)
    print("PASS: home ownership, hidden vault, cooldown, stale requests and saved preferences")
end
