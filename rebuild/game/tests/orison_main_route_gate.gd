extends SceneTree
const Main=preload("res://main.tscn")
const Campaign=preload("res://gameplay/campaign.gd")
const Receiver=preload("res://world/orison_receivers.gd")
var game:Node
var n:=0;var fails:Array[String]=[];var distance:=0.0
func _initialize()->void:call_deferred("run")
func check(ok:bool,label:String)->void:
 n+=1;print("CHECK ","PASS " if ok else "FAIL ",label);if not ok:fails.append(label)
func ticks(count:int)->void:
 for i in count:
  var before:Vector3=game.player.global_position if is_instance_valid(game.player) else Vector3.ZERO
  await physics_frame
  if is_instance_valid(game.player):distance+=before.distance_to(game.player.global_position)
func walk(at:Vector3,limit:=480)->bool:
 for i in limit:
  var p:Vector3=game.player.global_position;var d:=Vector3(at.x-p.x,0,at.z-p.z)
  if d.length()<.22:game.player.touch_move=Vector2.ZERO;await ticks(14);return true
  var l:Vector3=game.player.global_basis.inverse()*d.limit_length(1);game.player.touch_move=Vector2(l.x,l.z);await ticks(1)
 game.player.touch_move=Vector2.ZERO;return false
func route(points:Array)->bool:
 for p in points:
  if not await walk(p):return false
 return true
func run()->void:
 game=Main.instantiate();root.add_child(game);await process_frame
 # Isolated synthetic historical snapshot only, then use actual menu actions.
 var data:Dictionary=game.campaign.snapshot();data.chapter=19;data.ending="awaken";data.afterlight_decision="transmit";data.harbor_decision="blueprints";data.meridian_decision="broadcast";data.cinder_decision="cadence";data.foundry_decision="keep_templates";data.has_checkpoint=true;data.camera="fpp";data.language="en"
 check(game.campaign.restore(data),"synthetic old chapter checkpoint restored")
 game._show_foundry_outcome();game.hud.action.emit("orison_begin",null)
 for i in 150:
  if game.state=="cinematic":game.hud.action.emit("cinematic_skip",null)
  if game.state=="chapter":break
  await process_frame
 check(game.state=="chapter" and game.campaign.chapter==20,"actual review Next reaches chapter 21 briefing")
 if game.state!="chapter":print("ORISON_MAIN_ABORT state=",game.state);quit(1);return
 game.hud.action.emit("chapter_begin",null)
 await ticks(24)
 check(game.state=="play" and game.counterpart!=null and game.counterpart_visual.ready_ok and game.player.camera_mode=="fpp","actual game starts FPP, projection initialized")
 check(game.hud._abilities.has("counterpart") and not game.hud._abilities.has("foldframe"),"single contextual slot only")
 for i in Receiver.ROOMS.size():
  var r:Dictionary=Receiver.ROOMS[i];var path:Array=r.via.duplicate();path.append(r.a)
  check(await walk(r.start),"normal start waypoint %d"%i)
  game.hud.action.emit("counterpart",null);await ticks(3)
  check(game.counterpart.state=="recording","actual HUD initiates recorded route %d"%i)
  check(await route(path),"actual route reaches cyan pad %d"%i)
  for j in 380:
   if game.counterpart.state!="recording":break
   await ticks(1)
  check(game.counterpart.state=="ready","auto-bounded 6s trace %d"%i)
  if i==0:
   game.hud.action.emit("pause",null);await ticks(5)
   game.hud.action.emit("resume",null);await ticks(12)
   check(game.counterpart.state=="ready","pause/resume preserves ready trace")
   game.hud.action.emit("camera","tpp");await ticks(40)
   check(game.player.camera_mode=="tpp","actual smooth TPP switch")
  game.hud.action.emit("counterpart",null);await ticks(3)
  check(game.counterpart.state=="playing","actual HUD replay %d"%i)
  check(await walk(r.b),"actual independent body to ivory pad %d"%i)
  var door=game.world.orison_system.door_shapes[i]
  for j in 380:
   if door.disabled:break
   await ticks(1)
  check(door.disabled and game.campaign.progress==i,"door opening alone grants no campaign progress %d"%i)
  check(await route([Vector3(0,.015,float(r.z)-4.35),Vector3(0,.015,float(r.z)-7.0)]),"actual physical crossing %d"%i)
  check(game.campaign.progress==i+1 and game.counterpart.state=="idle","crossing advances exactly once %d"%i)
  if i==0:
   game.hud.action.emit("camera","fpp");await ticks(40)
   check(game.player.camera_mode=="fpp","switch back to FPP")
 check(game.mission_complete and is_instance_valid(game.exit_marker) and game.campaign.ready_to_advance(),"chapter 21 actual mission complete, extraction visible")
 print("ORISON_MAIN_ROUTE ",n-fails.size(),"/",n," meters=",distance," failures=",JSON.stringify(fails))
 game.hud.action.emit("menu",null);await ticks(8)
 check(game.counterpart==null and not is_instance_valid(game.counterpart_visual),"leaving world releases recording and visual")
 if is_instance_valid(game.ambience):game.ambience.stop();game.ambience.stream=null
 if is_instance_valid(game.fx):
  for item in game.fx.audio_voices:
   if is_instance_valid(item.node):item.node.stop();item.node.stream=null
 await create_timer(.25).timeout;game.queue_free();game=null;await process_frame;await process_frame;OS.delay_msec(700);await process_frame
 print("ORISON_MAIN_FINAL ",n-fails.size(),"/",n," failures=",JSON.stringify(fails))
 quit(1 if fails else 0)
