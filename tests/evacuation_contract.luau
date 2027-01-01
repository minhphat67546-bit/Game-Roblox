-- Cross-branch probe. Pass a separate #74 checkout as first argument.
local fs=require("@lune/fs")
local luau=require("@lune/luau")
local root=require("@lune/process").args[1] or "evacuation"
local ui=require("../evacuation/src/client/EvacuationUI")
local contract=luau.load(fs.readFile(root.."/src/shared/FinalEvacuationContract.luau"))()
local raid=luau.load(fs.readFile(root.."/src/server/FinalEvacuationRaid.luau"),{
    environment={game={GetService=function(_,n) assert(n=="ReplicatedStorage"); return {FinalEvacuationContract=contract,WaitForChild=function(_,k) assert(k=="FinalEvacuationContract"); return contract end} end},require=function(k) return k end}
})()
local r=raid.new("cross-branch")
assert(r:prepare())
local viewers={}
local now=1000
for i=1,12 do
    assert(r:addPlayer(i))
    local notes={}
    viewers[i]={notes=notes,client=ui.controller({
        clock=function() return now end,
        notice=function(message) table.insert(notes,message) end,
        blocked=function() return false end,
        receipt=function() error("unresolved result") end,
        intent=function() error("unexpected transaction") end,
    })}
end
assert(r:start(now))
for _,t in {0,90,150,180,360} do
    now=1000+t
    r:tick(now)
    for i,viewer in viewers do
        local packet=r:snapshot(i,now)
        local s=assert(ui.fromV2(packet,true))
        local client=viewer.client
        assert(client:update(s) and not client:update(s))
        assert(client:remaining()==360-t)
        local expected=({A="C",B="D",C="A",D="B"})[packet.squad.id]
        if t==180 then
            assert(client:goal()=="Tới điểm tàu "..expected and #viewer.notes==3)
            packet.extraction.activeMarkerId="Extraction_"..packet.squad.id
            assert(not ui.fromV2(packet).extraction)
        else
            assert(not s.extraction)
        end
        assert(not client:can("persistentStorage"))
    end
end
print("PASS #74 v2 x #75, 12 simulated memberships, 5 server times, replay and invalid exit")
