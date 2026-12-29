local session=require(script.Parent.FinalEvacuationSession)
local started,reason=session.start()
if not started then warn("Final Evacuation held:",reason) end
game:BindToClose(session.stop)
