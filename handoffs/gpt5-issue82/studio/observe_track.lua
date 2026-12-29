-- Optional standalone QA ModuleScript in disposable test place ONLY, after review.
-- Accepts EXISTING AnimationTrack; never loads/plays/stops animation or modifies priority.
-- Returns a disconnect function. TimePosition is sampled at callbacks, not exact event timestamp.
local function observe(track, approvedMarkers)
    assert(typeof(track)=="Instance" and track:IsA("AnimationTrack"),"Existing AnimationTrack required")
    local handles, seen = {}, {}
    print("LC82_TRACK",track.Animation and track.Animation.AnimationId,track.Priority.Name,track.Looped,track.Length)
    for _,m in ipairs(approvedMarkers) do
        assert(type(m.name)=="string" and not string.match(m.name,"^DEMO_"),"BLOCKED: demo marker forbidden")
        if not seen[m.name] then
            seen[m.name]=true
            table.insert(handles,track:GetMarkerReachedSignal(m.name):Connect(function(parameter)
                print("LC82_RUNTIME_MARKER",m.name,parameter,track.TimePosition,os.clock())
            end))
        end
    end
    return function() for _,connection in ipairs(handles) do connection:Disconnect() end end
end
return observe
