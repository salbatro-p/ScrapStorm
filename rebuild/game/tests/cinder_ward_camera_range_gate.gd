extends SceneTree
## Reproduce controller-range mismatch with existing physical ward.
## Diagnostic freezes only boss AI; actual character movement, aim, LOS and
## power actions are exercised. This is not a boss victory test.
const Main=preload("res://main.tscn")
var game
var checks:=0
var failures:Array[String]=[]
func check(ok:bool,label:String)->void:
 checks+=1
 if not ok:failures.append(label)
func _initialize()->void:call_deferred("run")
func ticks(n:int)->void:
 for i in n:await physics_frame
func move_to(spot:Vector3)->bool:
 for i in range(400):
  var p:Vector3=game.player.global_position;var d:=Vector3(spot.x-p.x,0,spot.z-p.z)
  if d.length()<.16:game.player.touch_move=Vector2.ZERO;await ticks(14);return true
  var local:Vector3=game.player.global_basis.inverse()*d.limit_length(1.0)
  game.player.touch_move=Vector2(local.x,local.z);await physics_frame
 game.player.touch_move=Vector2.ZERO;return false
func aim(spot:Vector3)->void:
 var p:Vector3=game.player.camera.global_position;var d:=p.direction_to(spot)
 game.player.look(Vector2(-wrapf(atan2(-d.x,-d.z)-game.player.yaw,-PI,PI)/.003,-(asin(clampf(d.y,-1,1))-game.player.pitch)/.003))
func align_target(t:Vector3)->void:
 for i in range(20):
  aim(t);await ticks(3)
func wait_alignment(t:Vector3)->bool:
 for i in range(800):
  aim(t)
  if game.world.inertia_system.aligned("ward"):return true
  await physics_frame
 return false
func record(label:String,target:Vector3,ward:Node3D)->Dictionary:
 var actor:float=game.player.global_position.distance_to(ward.global_position)
 var camera:float=game.player.camera.global_position.distance_to(target)
 var v={"label":label,"pos":str(game.player.global_position),"actor_distance":actor,"camera_distance":camera,"target":game._inertia_target(),"actor_los":game._target_visible(ward,game.player.global_position+Vector3.UP*1.28,target),"camera_los":game._target_visible(ward,game.player.camera.global_position,target)}
 print("CINDER_WARD_CAMERA_WITNESS ",JSON.stringify(v));return v
func run()->void:
 game=Main.instantiate();root.add_child(game);await process_frame
 game.campaign.restore({"version":1,"chapter":17,"ending":"awaken","afterlight_decision":"transmit","harbor_decision":"blueprints","meridian_decision":"broadcast","upgrades":{},"has_checkpoint":true,"graphics":"performance","camera":"tpp","anchor_assist":false})
 game._start_chapter()
 for i in range(1000):
  if game.state=="chapter":break
  await process_frame
 check(game.state=="chapter","actual chapter18 loaded")
 game.hud.action.emit("chapter_begin",null);await ticks(3)
 check(game.state=="play" and is_instance_valid(game.active_boss),"actual boss and gameplay")
 for e in get_nodes_in_group("enemy"):
  if game.live.is_ancestor_of(e):e.set_physics_process(false)
 game.player.set_perspective("tpp");await ticks(45)
 var sys=game.world.inertia_system;var ward:Node3D=sys.stations["ward"];var target:Vector3=sys.target_position("ward")
 check(await move_to(Vector3(2.0,0,-32.3)),"walk to failed strict route position")
 await align_target(target);var tpp:=record("strict far TPP",target,ward)
 check(tpp.actor_distance<9.8 and tpp.camera_distance>12.0 and tpp.target=="","actor threshold permits but actual camera range rejects")
 check(await wait_alignment(target),"physical alignment at far TPP")
 var energy:float=game.player.energy
 game.hud.action.emit("inertia",null);await ticks(1)
 check(absf(game.player.energy-energy)<.25 and sys.held_id!="ward","out-of-range action does not consume or open ward")
 game.player.set_perspective("fpp");await ticks(45);await align_target(target)
 var fpp:=record("same location FPP",target,ward)
 check(fpp.camera_distance<12 and fpp.target=="ward","same position FPP has valid view")
 game.player.set_perspective("tpp");await ticks(45)
 check(await move_to(ward.global_position+Vector3(-2.4,0,2.5)),"walk closer through real controls")
 await align_target(target);var near:=record("corrected TPP approach",target,ward)
 check(near.camera_distance<11.5 and near.target=="ward","real TPP caster eligible")
 check(await wait_alignment(target),"physical alignment near TPP")
 energy=game.player.energy;game.hud.action.emit("inertia",null);await ticks(1)
 check(sys.held_id=="ward" and game.active_boss.inertia_exposed and energy-game.player.energy>10,"corrected strict action opens real ward and spends energy")
 game.queue_free();game=null;await process_frame;OS.delay_msec(700);await process_frame
 print("CINDER_WARD_CAMERA_RANGE_GATE ",checks-failures.size(),"/",checks," failures=",JSON.stringify(failures));quit(1 if not failures.is_empty() else 0)
