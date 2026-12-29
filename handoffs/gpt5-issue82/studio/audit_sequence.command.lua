-- PRIVATE local test place only. Read-only check of selected R15 Model + KeyframeSequence.
-- Replace JSON with an APPROVED production record and mapping; no demo cues accepted.
-- Expected keys: approved=true, id, fps=60, duration_seconds, priority, loop,
-- runtime_markers=[{name,frame_60,time_seconds,parameter}], pose_names=[exact exported Pose names].
-- Empty markers [] is allowed only with reviewed source evidence.
local EXPECTED_JSON = [==[
{"approved":false}
]==]
local HttpService = game:GetService("HttpService")
local Selection = game:GetService("Selection")
local expected = HttpService:JSONDecode(EXPECTED_JSON)
assert(expected.approved == true and expected.fps == 60, "BLOCKED: reviewer must supply approved production record")
assert(type(expected.duration_seconds)=="number" and type(expected.priority)=="string"
    and type(expected.loop)=="boolean" and type(expected.runtime_markers)=="table"
    and type(expected.pose_names)=="table" and #expected.pose_names>0,"BLOCKED: missing expected fields")
local rig, seq
for _,o in ipairs(Selection:Get()) do
    if o:IsA("Model") then assert(not rig,"Select one rig"); rig=o end
    if o:IsA("KeyframeSequence") then assert(not seq,"Select one sequence"); seq=o end
end
assert(rig and seq,"BLOCKED: select R15 rig Model and locally saved KeyframeSequence")
local h=rig:FindFirstChildOfClass("Humanoid")
assert(h and h.RigType==Enum.HumanoidRigType.R15,"FAIL: not R15")
local failures, observed, poses = {}, {}, {}
local tolerance = 0.001 -- seconds, smaller than a 60 Hz frame. Does not snap times.
local function check(ok,msg) if not ok then table.insert(failures,msg) end end
local maxTime, minTime = 0, math.huge
for _,k in ipairs(seq:GetKeyframes()) do
    maxTime=math.max(maxTime,k.Time); minTime=math.min(minTime,k.Time)
    for _,p in ipairs(k:GetDescendants()) do
        if p:IsA("Pose") then poses[p.Name]=true end
    end
    for _,m in ipairs(k:GetMarkers()) do
        table.insert(observed,{name=m.Name,time_seconds=k.Time,parameter=m.Value})
    end
end
check(minTime<=tolerance,"first keyframe not at zero")
check(math.abs(maxTime-expected.duration_seconds)<=tolerance,"duration mismatch")
check(seq.Priority.Name==expected.priority,"AnimationPriority mismatch")
check(seq.Loop==expected.loop,"loop mismatch")
local required={}
for _,name in ipairs(expected.pose_names) do required[name]=true; check(poses[name],"missing Pose "..name) end
for name in pairs(poses) do check(required[name],"unexpected Pose "..name) end
local used={}
for _,m in ipairs(expected.runtime_markers) do
    assert(type(m.name)=="string" and not string.match(m.name,"^DEMO_"),"FAIL: demo marker forbidden")
    assert(type(m.frame_60)=="number" and m.frame_60%1==0 and m.frame_60>=0
        and type(m.time_seconds)=="number" and math.abs(m.frame_60/60-m.time_seconds)<1e-9
        and m.time_seconds<=expected.duration_seconds+tolerance and type(m.parameter)=="string","FAIL: invalid marker contract")
    local found=nil
    for i,actual in ipairs(observed) do
        if not used[i] and actual.name==m.name and actual.parameter==m.parameter and math.abs(actual.time_seconds-m.time_seconds)<=tolerance then found=i; break end
    end
    check(found~=nil,"missing/wrong time/parameter for "..m.name.."@"..m.time_seconds)
    if found then used[found]=true end
end
for i,m in ipairs(observed) do check(used[i],"unapproved marker "..m.name.."@"..m.time_seconds) end
print("LC82_SEQUENCE_AUDIT "..HttpService:JSONEncode({id=expected.id,status=#failures==0 and "PASS" or "FAIL",
    scope="offline saved KeyframeSequence metadata only; not runtime/2-client proof",
    failures=failures,actual_duration_seconds=maxTime,priority=seq.Priority.Name,loop=seq.Loop,markers=observed}))
