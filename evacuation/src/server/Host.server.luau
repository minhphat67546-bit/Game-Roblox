local session=require(script.Parent.FinalEvacuationSession)
session.start()
game:BindToClose(session.stop)
