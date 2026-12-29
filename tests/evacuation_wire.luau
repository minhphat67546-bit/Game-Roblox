-- Read-only #75 protocol. Run the real client entry point against local signals.
local fs=require("@lune/fs")
local luau=require("@lune/luau")
local function signal()
    return {Connect=function(self,fn) self.fire=fn end}
end
local sent,received={},{}
local bridge={StationOpened=signal(),Requested=signal()}
function bridge.push(state,_,live)
    table.insert(received,{state,live})
end
local remote={OnClientEvent=signal()}
function remote:FireServer(message) table.insert(sent,message) end
local env={
    game={GetService=function(_,service)
        assert(service=="ReplicatedStorage")
        return {WaitForChild=function(_,name) assert(name=="EvacuationV2") return remote end}
    end},
    script={Parent={WaitForChild=function(_,name) assert(name=="EvacuationBridge") return bridge end}},
    require=function(b) return b end,
}
local file=require("@lune/process").args[1] or "evacuation/src/client/Transport.client.luau"
luau.load(fs.readFile(file),{environment=env})()
assert(#sent==1 and sent[1].op=="sync")
bridge.StationOpened.fire("Interact_Market","trade")
assert(#sent==2 and sent[2].op=="inspectStation" and sent[2].station=="Interact_Market")
for _,op in {"trade","deploy","persistentStorage","upgrade","settle","move"} do
    if bridge.Requested.fire then bridge.Requested.fire({op=op}) end
end
assert(#sent==2,"unapproved action reached EvacuationV2")
remote.OnClientEvent.fire(1,true)
remote.OnClientEvent.fire(2,true)
assert(#received==2 and not received[1][2] and received[2][2])
print("PASS real Transport.client only sync + inspectStation, first snapshot quiet, live thereafter")
