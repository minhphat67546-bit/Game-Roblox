-- GP-04: exercise server prompts, clock and remotes with the in-memory store.
local server=require("./server")
local s=server(false)
local a,b=s:join(1),s:join(2)
local function cmd(p,kind)
    return {kind=kind,generation=p.state.contract.generation,reward=99999,goal=1,progress=99}
end
local function choose(p,kind)
    s:step(s.time+.5)
    return s:request(p,"chooseContract",cmd(p,kind)).contract
end
local function claim(p)
    return s:request(p,"lootAll",{key=p.state.key,slot=p.state.slot})
end
local initial=a.state.contract
assert(initial.generation and #initial.choices==3,"server choices missing")
for i,expected in {{"open",3,700},{"grade2",2,900},{"supply",1,1200}} do
    local opt=initial.choices[i]
    assert(opt.kind==expected[1] and opt.goal==expected[2] and opt.reward==expected[3] and opt.risk)
end
for _,bad in {"use","sell","unknown",false,{}} do
    assert(choose(a,bad).generation==initial.generation)
end
local old=cmd(a,"grade2")
s:step(s.time+.5)
assert(s:request(a,"chooseContract",old,a.state.seq+1).contract.generation==initial.generation)
local safe=choose(a,"open")
assert(safe.selected and safe.kind=="open" and safe.progress==0 and safe.goal==3 and safe.reward==700)
s:step(s.time+.1)
assert(s:request(a,"chooseContract",cmd(a,"supply")).contract.generation==safe.generation)
s:step(s.time+.5)
assert(s:request(a,"chooseContract",old).contract.generation==safe.generation)
local explore=choose(b,"grade2")
assert(explore.selected and explore.kind=="grade2" and explore.reward==900)
assert(s:open(a,"Inner_01").event=="notice" and a.state.contract.progress==0)
for i=1,3 do
    local key="Outer_0"..i
    local state=s:open(a,key)
    assert(state.event=="search")
    if i==1 then
        assert(state.contract.progress==1 and choose(a,"supply").generation==safe.generation)
        s:request(a,"close")
        assert(s:open(a,key).contract.progress==1)
    end
    s:request(a,"close")
end
assert(a.state.cash==700 and a.state.contract.generation~=safe.generation and not a.state.contract.selected)
assert(b.state.cash==0 and b.state.contract.progress==0)
s:open(a,"Outer_03")
assert(a.state.cash==700)
print("PASS whitelist, stale seq/generation, spam, progress lock, two profiles and one open payout")

s:step(600)
local pack=s.drops[1]
s:pickup(b,pack)
assert(b.state.contract.progress==0 and #claim(b).bag==0)
s:step(625)
local seq=b.state.seq
local msg={key=b.state.key,slot=b.state.slot}
local got=claim(b)
assert(#got.bag==3 and got.cash==900 and got.contract.generation~=explore.generation)
s:step(626)
assert(s:request(b,"lootAll",msg,seq).cash==900)
assert(choose(a,"supply").reward==1200)
s:step(1200)
pack=s.drops[2]
pack.prompt.Triggered.dispatch(a)
assert(a.state.cash==700,"out of range")
assert(s:pickup(a,pack).cash==1900)
s:request(a,"close")
assert(choose(a,"supply").selected)
assert(s:pickup(a,pack).cash==1900 and a.state.contract.progress==0)
assert(b.state.cash==900)
print("PASS confirmed lootAll grade2, replay, supply range, no duplicate reward after reselect")

local L=s.loot
for _,case in {{4,"use",1,650},{5,"sell",1500,1000}} do
    local p=L.new()
    local c=L.contractEnsure(p,function() return case[1] end)
    assert(not c.selected and c.kind==case[2] and c.goal==case[3])
    assert(L.contractProgress(p,c.kind,c.goal) and p.cash==case[4])
    assert(not L.contractProgress(p,c.kind,c.goal) and p.cash==case[4])
end
s:leave(a)
assert(not s.data["p.1"].contract)
local back=s:join(1)
assert(back.state.cash==1900 and not back.state.contract.selected and back.state.contract.generation~=safe.generation)
print("PASS use/sell fallback and session-only contracts")

-- Opening the machine room is legitimate after two cells but is not a safe objective.
local c=s:join(3)
for i=1,2 do
    s:open(c,"Outer_0"..i)
    s:step(s.time+25)
    assert(s:take(c).cells==i)
    s:request(c,"close")
end
-- The first two opens advanced the automatic contract. Finish it before choosing.
s:open(c,"Outer_03")
s:request(c,"close")
assert(choose(c,"supply").selected)
assert(choose(c,"open").kind=="open")
assert(s:open(c,"Inner_01").event=="search" and c.state.contract.progress==0)
assert(s:open(c,"Outer_04").contract.progress==1)
print("PASS change at zero, safe objective excludes confirmed Inner opens")
