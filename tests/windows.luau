-- Offline experiment only. Keep the live five-minute loot slots for the
-- outer world. Use a distinct revision for the core after its window closes.
local sim=require("./server")(true)
local loot=sim.loot
local original=loot.clock
local function low(a) return a end
for _,period in {1800,600} do
    local duration=if period==1800 then 300 else 180
    local function window(t)
        local n=math.floor(t/period)
        local open=n>0 and t-n*period<duration
        return n*2+(open and 1 or 0),open,(open and n*period+duration or (n+1)*period),(n+1)*period
    end
    local reds,waves,opens=0,0,0
    local world={}
    for t=0,3600,300 do
        local slot=original(t)
        if loot.redDrop(world,slot,low) then
            assert(t==1800 or t==3600)
            reds+=1
        end
        if loot.disaster(slot,low) then assert(t==3600) waves+=1 end
    end
    loot.clock=window
    local boxes={}
    for t=period,3600,period do
        local p=loot.new()
        p.uid=1 p.cells=2
        local function open(at) return loot.open(p,boxes,"Core_01","Core",at,low) end
        assert(not open(t-.01) and open(t))
        opens+=1
        local slot,on,stop,nextTime=window(t)
        assert(on and stop==t+duration and nextTime==t+period)
        local cmd={key="Core_01",slot=slot,found=3}
        assert(loot.manage(p,"takeAll",cmd,false,p.seq,t+30) and p.core)
        assert(loot.manage(p,"all",0,true,p.seq,t+40) and p.delivered==1)
        local late=loot.new()
        late.uid=2 late.cells=2
        assert(loot.open(late,{},"Core_01","Core",stop-.1,low))
        assert(not loot.manage(late,"takeAll",cmd,false,late.seq,stop-.01))
        assert(not loot.current(late,stop) and not loot.manage(late,"takeAll",cmd,false,late.seq,stop))
        assert(not late.core and #late.bag==0)
    end
    loot.clock=original
    assert(reds==2 and waves==1 and opens==3600/period)
    print("PASS: offline cadence",period,duration,"openings per hour",opens,"red",reds,"weather",waves)
end
