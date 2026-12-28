extends SceneTree
## Actual production Main, ordinary physics movement. Hostiles paused only for
## focused bridge/LOS/energy coverage; full campaign combat is independent.
const Main=preload("res://main.tscn")
const Campaign=preload("res://gameplay/campaign.gd")
var game
var checks:=0
var fails:=0
var meters:=0.0
func _initialize()->void:call_deferred("run")
func check(ok:bool,label:String)->void:
 checks+=1;if not ok:fails+=1
 print("CHECK ","PASS " if ok else "FAIL ",label)
func ticks(n:int)->void:
 for i in n:await physics_frame
func action(name:String,value:Variant=null)->void:game.hud.action.emit(name,value)
func aim(at:Vector3)->void:
 var d:Vector3=game.player.camera.global_position.direction_to(at)
 game.player.look(Vector2(-wrapf(atan2(-d.x,-d.z)-game.player.yaw,-PI,PI)/.003,-(asin(clampf(d.y,-1,1))-game.player.pitch)/.003))
func aim_station(id:String)->void:
 for i in range(4):
  aim(game.world.inertia_system.target_position(id));await ticks(2)
func walk_z(z:float)->bool:
 for i in range(1800):
  var pos:Vector3=game.player.global_position
  if pos.z<=z:
   game.player.touch_move=Vector2.ZERO;await ticks(3);return game.player.is_on_floor()
  if pos.y<-.4:game.player.touch_move=Vector2.ZERO;return false
  var dir:=Vector3(-pos.x*.6,0,-1).limit_length(1)
  var local:Vector3=game.player.global_basis.inverse()*dir
  game.player.touch_move=Vector2(local.x,local.z);await physics_frame;meters+=game.player.global_position.distance_to(pos)
 game.player.touch_move=Vector2.ZERO;return false
func aligned(id:String)->bool:
 for i in range(1200):
  if game.world.inertia_system.aligned(id):return true
  await physics_frame
 return false
func blocker(at:Vector3)->StaticBody3D:
 var body:=StaticBody3D.new();body.collision_layer=1;root.add_child(body);body.global_position=at
 var shape:=BoxShape3D.new();shape.size=Vector3(.72,2.7,.72)
 var c:=CollisionShape3D.new();c.shape=shape;body.add_child(c)
 return body
func walk_at(goal:Vector3)->bool:
 for i in range(1200):
  var pos:Vector3=game.player.global_position
  var delta:=goal-pos;delta.y=0
  if delta.length()<.45:
   game.player.touch_move=Vector2.ZERO;await ticks(3);return game.player.is_on_floor()
  if pos.y<-.4:game.player.touch_move=Vector2.ZERO;return false
  var dir:Vector3=game.player.global_basis.inverse()*delta.limit_length(1)
  game.player.touch_move=Vector2(dir.x,dir.z);await physics_frame;meters+=game.player.global_position.distance_to(pos)
 game.player.touch_move=Vector2.ZERO;return false
func far_phase(id:String)->bool:
 for i in range(900):
  var sys=game.world.inertia_system
  var phase:float=sys.ward_phase if id=="ward" else float(sys.bridges[id].phase)
  if absf(sin(phase))>.78:return true
  await physics_frame
 return false
func arm(id:String)->bool:
 await aim_station(id)
 if not await far_phase(id):return false
 aim(game.world.inertia_system.target_position(id))
 var sys=game.world.inertia_system
 print("ARM_WITNESS ",JSON.stringify({"id":id,"target":game._inertia_target(),"camera":game.player.camera_mode,"at":str(game.player.global_position),"camera_at":str(game.player.camera.global_position),"station":str(sys.target_position(id)),"range":game.player.camera.global_position.distance_to(sys.target_position(id)),"reason":sys.can_anchor(id),"assist":game.campaign.anchor_assist,"energy":game.player.energy,"cooldown":game.cooldowns.inertia}))
 action("inertia")
 print("ARM_AFTER ",game.inertia_pending_id," ",game.inertia_pending_left," ",sys.held_id)
 return game.inertia_pending_id==id and game.inertia_pending_left>7 and game.world.inertia_system.held_id!=id
func await_latch(id:String)->bool:
 for i in range(450):
  if game.world.inertia_system.held_id==id:return true
  if game.inertia_pending_id.is_empty():return false
  await physics_frame
 return false
func key(press:bool)->void:
 var event:=InputEventKey.new();event.physical_keycode=KEY_K;event.pressed=press
 Input.parse_input_event(event)
func run()->void:
 root.size=Vector2i(1280,720)
 var source:=OS.get_environment("SCRAPSTORM_EARNED_SAVE");var hash:=FileAccess.get_sha256(source)
 var c:=Campaign.new();check(c.load_at(source) and c.chapter==15,"earned prior checkpoint")
 c.anchor_assist=true;check(c.save_at() and c.save_settings(),"disposable opt-in profile")
 game=Main.instantiate();root.add_child(game);await ticks(8)
 action("continue");await ticks(4);action("cinder_begin");await ticks(5);action("cinematic_skip");await ticks(4);action("chapter_begin");await ticks(6)
 if game.state!="play":check(false,"play ready");quit(1);return
 for e in get_nodes_in_group("enemy"):
  if game.live.is_ancestor_of(e):e.set_physics_process(false)
 var sys=game.world.inertia_system
 check(await walk_z(19.1),"real walk to dock")
 check(game.campaign.anchor_assist,"opt-in survives Main restore")
 await aim_station("intake");check(await far_phase("intake"),"actual misaligned state")
 var before:float=game.player.energy
 key(true);await ticks(2);key(false);await ticks(2)
 check(game.inertia_pending_id=="intake" and sys.held_id=="" and absf(game.player.energy-before)<.05,"actual keyboard input arms")
 key(true);await ticks(2);key(false);await ticks(2)
 check(game.inertia_pending_id=="" and sys.held_id=="","actual keyboard second press cancels")
 check(await arm("intake"),"arm for lost charge negative control")
 game.player.energy=1.0;await ticks(3)
 check(game.inertia_pending_id=="" and sys.held_id=="","loss of charge after arm cancels")
 for i in range(900):
  if game.player.energy>=game.player.max_energy-.1:break
  await physics_frame
 check(await arm("intake"),"arm for application focus loss")
 game.notification(NOTIFICATION_APPLICATION_FOCUS_OUT);await ticks(3)
 check(game.inertia_pending_id=="" and sys.held_id=="","focus-out notification cancels")
 # This fixture freezes non-aligned actuator only to inject a timeout; no
 # such freezing exists in production. Preserve actual geometry and input.
 check(await arm("intake"),"arm before bounded timeout")
 sys.set_physics_process(false);before=game.player.energy;await ticks(445)
 check(game.inertia_pending_id=="" and sys.held_id=="" and absf(game.player.energy-before)<.05,"bounded timeout never charges or latches misaligned device")
 check(game.campaign.progress==0,"timing timeout does not change story")
 sys.set_physics_process(true)
 check(await arm("intake"),"arm for range escape")
 sys.set_physics_process(false)
 var frame_count:=0
 for i in range(260):
  var pos:Vector3=game.player.global_position
  if pos.z>=33.0:break
  aim(sys.target_position("intake"))
  var dir:Vector3=game.player.global_basis.inverse()*Vector3(-pos.x*.4,0,1).limit_length(1)
  game.player.touch_move=Vector2(dir.x,dir.z);await physics_frame;frame_count+=1
 game.player.touch_move=Vector2.ZERO;await ticks(4)
 check(game.player.global_position.z>=32.5 and game.player.camera.global_position.distance_to(sys.target_position("intake"))>12.0,"ordinary input physically leaves station range")
 check(game.inertia_pending_id=="" and sys.held_id=="","range escape safely disarms")
 sys.set_physics_process(true)
 check(await walk_z(19.1),"ordinary return to bank")
 check(await arm("intake"),"arm before real defeat")
 game.player.take_damage(9999.0,game.player.global_position+Vector3(0,0,-2));await ticks(8)
 check(game.state!="play" and game.inertia_pending_id=="" and sys.held_id=="","actual fatal hit disarms before scene exit")
 var snap:Dictionary=game.campaign.snapshot()
 check(not snap.has("inertia_pending_id") and not snap.has("inertia_pending_left"),"pending consent never persisted")
 check(FileAccess.get_sha256(source)==hash,"earned checkpoint untouched")
 game.queue_free();await process_frame;OS.delay_msec(600);await process_frame
 print("ANCHOR_ASSIST_SAFETY_GATE ",checks-fails,"/",checks)
 quit(1 if fails else 0)
