extends SceneTree
const Main=preload("res://main.tscn")
const Campaign=preload("res://gameplay/campaign.gd")
const Design=preload("res://world/iteration_foundry_design.gd")
var game;var checks:=0;var fails:Array[String]=[];var distance:=0.0
var pressed:=false;var origin:=Vector2(110,550);var last:=Vector2(110,550)
func _initialize()->void:call_deferred("run")
func check(ok:bool,l:String)->void:
 checks+=1;print("CHECK ","PASS " if ok else "FAIL ",l)
 if not ok:fails.append(l)
func ticks(n:int)->void:
 for i in n:await physics_frame
func touch(down:bool,at:Vector2)->void:
 var e:=InputEventScreenTouch.new();e.index=0;e.pressed=down;e.position=at;Input.parse_input_event(e)
func move(v:Vector2)->void:
 if not pressed:touch(true,origin);pressed=true;last=origin
 var pos:=origin+v.limit_length(1)*74.0
 var e:=InputEventScreenDrag.new();e.index=0;e.position=pos;e.relative=pos-last;Input.parse_input_event(e);last=pos
func stop()->void:
 if pressed:touch(false,last);pressed=false;last=origin
func walk(target:Vector3,limit:=1600)->bool:
 for i in range(limit):
  var before:Vector3=game.player.global_position
  var d:=Vector3(target.x-before.x,0,target.z-before.z)
  if d.length()<.45:stop();await ticks(18);return true
  var local:Vector3=game.player.global_basis.inverse()*d.limit_length(1)
  move(Vector2(local.x,local.z));await physics_frame;distance+=before.distance_to(game.player.global_position)
 stop();await ticks(18);return false
func run()->void:
 root.size=Vector2i(1280,720)
 var candidate:=Campaign.new()
 check(not candidate.begin_foundry(),"fresh campaign cannot open Arc VI")
 var old={"version":1,"chapter":17,"ending":"wait","afterlight_decision":"preserve","harbor_decision":"reserve","meridian_decision":"shelter","cinder_decision":"reserve_motion","upgrades":{"armor":1},"scrap":325,"has_checkpoint":true,"graphics":"performance"}
 check(candidate.restore(old) and candidate.begin_foundry(),"completed v22.6 save opens arc")
 check(candidate.chapter==18 and candidate.ending=="wait" and candidate.afterlight_decision=="preserve" and candidate.harbor_decision=="reserve" and candidate.meridian_decision=="shelter" and candidate.cinder_decision=="reserve_motion" and candidate.scrap==325,"all prior choices and economy retained")
 check(not candidate.begin_foundry() and not candidate.choose_foundry("share_forms"),"cannot repeat arc or choose prematurely")
 check(candidate.save_at("user://foundry-test-compat.json"),"new checkpoint saves")
 var reload:=Campaign.new();check(reload.load_at("user://foundry-test-compat.json") and reload.chapter==18 and reload.cinder_decision=="reserve_motion","new save roundtrip")
 var invalid=old.duplicate();invalid.chapter=18;invalid.cinder_decision="";check(not reload.restore(invalid),"new arc cannot be forged without Cinder choice")
 game=Main.instantiate();root.add_child(game);await process_frame
 game.campaign.restore(old);game.campaign.save_at();game.campaign.save_settings()
 game.hud.action.emit("continue",null);await ticks(8)
 check(game.state=="ending_done" and game.hud.screen=="cinder_review","real continuation after Cinder")
 game.hud.action.emit("foundry_begin",null);await ticks(8)
 check(game.state=="cinematic","real original cinematic")
 game.hud.action.emit("cinematic_skip",null);await ticks(6)
 check(game.state=="chapter" and game.campaign.chapter==18,"real Foundry briefing")
 game.hud.action.emit("chapter_begin",null);await ticks(14)
 check(game.state=="play" and game.player.foldframe!=null and game.world._sector==9,"actual HUD-controlled ability in actual sector")
 # Isolate feature gate only. Full unseeded run will retain real enemies.
 for e in get_nodes_in_group("enemy"):e.set_physics_process(false)
 check(game.player.is_on_floor(),"normal start grounded")
 check(game.hud._last_unlocks.get("foldframe",false),"actual HUD unlock")
 var marker_count:int=game.mission_markers.size()
 for i in range(Design.DOCKS.size()):
  var row:Dictionary=Design.DOCKS[i];var x:float=row.x;var z:float=row.z
  check(await walk(Vector3(x,.15,z+4.2)),"ordinary input reaches duct "+str(i))
  check(not await walk(Vector3(x,.15,z-3.0),120) and game.campaign.progress==i,"standing blocked; no progress "+str(i))
  game.hud.action.emit("foldframe",null);await ticks(48)
  check(game.player.foldframe.state=="compact","actual UI action commits fold "+str(i))
  if i==0:
   var before:Transform3D=game.player.fold_pose.modules.Vane_L.transform
   game.hud.action.emit("graphics","quality");await ticks(3)
   check(game.player.fold_pose.mobile_profile==false and game.player.foldframe.state=="compact" and game.player.fold_pose.modules.Vane_L.transform.is_equal_approx(before),"actual graphics switch preserves compact armor pose")
   game.hud.action.emit("graphics","performance");await ticks(3)
   check(game.player.fold_pose.mobile_profile and game.player.foldframe.state=="compact" and game.player.fold_pose.modules.Vane_L.transform.is_equal_approx(before),"actual mobile restore preserves pose")
  var before_arc:float=float(game.cooldowns.arc)
  game.hud.action.emit("attack",null);await ticks(2)
  check(float(game.cooldowns.arc)<=before_arc+.01,"combat ability unavailable while compact "+str(i))
  check(await walk(Vector3(x,.15,z)),"compact interior actual touch "+str(i))
  game.hud.action.emit("foldframe",null);await ticks(35)
  check(game.player.foldframe.state=="compact","standing collision clearance blocks unfold "+str(i))
  check(await walk(Vector3(x,.15,z-4.1)),"actual compact physical exit "+str(i))
  check(game.campaign.progress==i+1 and game.mission_markers[i].completed,"earned ordered traversal recorded "+str(i))
  game.hud.action.emit("foldframe",null);await ticks(48)
  check(game.player.foldframe.state=="normal" and game.player.is_on_floor(),"restored stance after physical crossing "+str(i))
 check(marker_count==3 and game.mission_complete and is_instance_valid(game.exit_marker) and game.campaign.progress==3,"all actual ducts unlock extraction")
 print("FOUNDRY_CAMPAIGN_PROTOTYPE ",checks-fails.size(),"/",checks," walk=",distance," failures=",JSON.stringify(fails))
 if is_instance_valid(game.ambience):game.ambience.stop();game.ambience.stream=null
 for item in game.fx.audio_voices:
  if is_instance_valid(item.node):item.node.stop();item.node.stream=null
 await create_timer(.25).timeout
 game.queue_free();game=null;await process_frame;await process_frame;OS.delay_msec(700);await process_frame;quit(1 if fails else 0)
