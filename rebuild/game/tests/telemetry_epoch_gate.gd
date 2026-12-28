extends SceneTree
const Main=preload("res://main.tscn")
var game:Node
var n:=0
var fails:Array[String]=[]
func _initialize()->void:call_deferred("run")
func check(ok:bool,label:String)->void:
 n+=1;print("CHECK ","PASS " if ok else "FAIL ",label)
 if not ok:fails.append(label)
func frames(count:int)->void:
 for i in count:await process_frame
func stable()->void:
 for i in 150:
  if is_instance_valid(game.player) and game.player.camera_transition>=1.0:break
  await physics_frame
 await frames(6)
func run()->void:
 game=Main.instantiate();root.add_child(game);await process_frame
 check(game.qa_telemetry,"actual debug telemetry enabled")
 game.hud.action.emit("new_game",null);await frames(12)
 # Use the real chapter entry; no save data or player-state modification.
 for i in 300:
  if game.state=="cinematic":game.hud.action.emit("cinematic_skip",null)
  if game.state in ["chapter","play"]:break
  await process_frame
 if game.state=="chapter":game.hud.action.emit("chapter_begin",null)
 for i in 300:
  if game.state=="play":break
  await process_frame
 if game.state!="play":
  check(false,"real entry to play: "+game.state);quit(1);return
 await stable()
 check(game.qa_measurement_key.contains("|fpp|") and game.qa_intervals.size()>0,"FPP stable samples")
 var epoch:int=game.qa_measurement_epoch
 game.hud.action.emit("camera","tpp");await frames(2)
 check(game.qa_measurement_key.is_empty() and game.qa_intervals.is_empty(),"handoff removes former mode samples")
 await stable()
 check(game.qa_measurement_epoch>epoch and game.qa_measurement_key.contains("|tpp|") and game.qa_intervals.size()>0,"TPP separate steady epoch")
 epoch=game.qa_measurement_epoch
 game.get_viewport().scaling_3d_scale=.60;await frames(2)
 check(game.qa_measurement_epoch>epoch and game.qa_measurement_key.ends_with("|0.600"),"separate resolution epoch")
 await frames(3)
 game.qa_clock=0;await frames(2)
 game.hud.action.emit("pause",null);await frames(3)
 check(game.qa_intervals.is_empty() and game.qa_measurement_key.is_empty(),"pause discards intervals")
 game.hud.action.emit("resume",null);await stable()
 check(game.qa_measurement_key.contains("|tpp|") and game.qa_intervals.size()>0,"resume starts fresh")
 game.hud.action.emit("menu",null);await frames(3)
 check(game.qa_intervals.is_empty(),"menu contains no play metrics")
 print("TELEMETRY_EPOCH_GATE ",n-fails.size(),"/",n," failures=",JSON.stringify(fails))
 game.queue_free();await process_frame;quit(1 if fails else 0)
