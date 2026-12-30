extends SceneTree
const Main=preload("res://main.tscn")
var c:=0
var f:=0
func _initialize()->void:call_deferred("run")
func ck(ok:bool,label:String)->void:
 c+=1
 if not ok:f+=1
 print("CHECK ","PASS " if ok else "FAIL ",label)
func run()->void:
 var game=Main.instantiate();root.add_child(game);await process_frame
 game.campaign.graphics="performance";game._action("developer_stage",0)
 for i in 300:
  if game.state=="chapter":break
  await process_frame
 game._action("chapter_begin");await process_frame
 game.set_process(false)
 game.qa_telemetry=true
 game.qa_clock=100.
 game._qa_event("action",{"action":"qa_fixture_wait"})
 game._qa_tick(0.)
 OS.delay_msec(125)
 game._qa_tick(0.)
 ck(game.qa_hitch_witnesses.size()==1,"recorded one injected >100ms wall interval")
 var witness:Dictionary=game.qa_hitch_witnesses[0] if not game.qa_hitch_witnesses.is_empty() else {}
 ck(float(witness.get("interval_ms",0))>=120.,"measured injected delay not a synthetic FPS")
 ck(witness.get("last_action","")=="qa_fixture_wait","action context from actual event")
 ck(float(witness.get("previous_log_ms",-1))>=0.,"measured prior telemetry wall duration")
 ck(witness.has("engine_process_ms") and witness.has("physics_process_ms"),"independent monitor values present")
 ck(str(witness.get("measurement_key","")).contains("fpp"),"stable perspective key")
 game.qa_measurement_key="old"
 game._qa_tick(0.)
 ck(game.qa_hitch_witnesses.is_empty(),"changed measurement resets witness window")
 game.qa_telemetry=false
 game._action("menu")
 game.queue_free();await process_frame
 print("QA_HITCH_WITNESS_GATE ",c-f,"/",c)
 quit(1 if f else 0)
