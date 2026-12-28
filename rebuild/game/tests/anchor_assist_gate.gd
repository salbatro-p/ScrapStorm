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
func run()->void:
 root.size=Vector2i(1280,720)
 var source:=OS.get_environment("SCRAPSTORM_EARNED_SAVE");var hash:=FileAccess.get_sha256(source)
 var c:=Campaign.new();check(c.load_at(source) and c.chapter==15 and not c.anchor_assist,"old earned checkpoint defaults to precise")
 check(c.save_at() and c.save_settings(),"isolated new profile")
 game=Main.instantiate();root.add_child(game);await ticks(8)
 action("continue");await ticks(4);action("cinder_begin");await ticks(5);action("cinematic_skip");await ticks(4);action("chapter_begin");await ticks(6)
 if game.state!="play":check(false,"real Cinder playable");quit(1);return
 for e in get_nodes_in_group("enemy"):
  if game.live.is_ancestor_of(e):e.set_physics_process(false)
 var sys=game.world.inertia_system
 check(await walk_z(19.1),"actual walk to first dock")
 await aim_station("intake");check(await far_phase("intake"),"actual misaligned phase")
 var energy:float=game.player.energy;action("inertia")
 check(sys.held_id=="" and game.inertia_pending_id=="" and absf(game.player.energy-energy)<.001,"strict original immediate tap rejects")
 # Settings via ordinary action signals; actual touch UI is separately tested.
 action("pause");action("settings");await ticks(2);action("anchor_assist",true)
 var settings:=Campaign.new();check(game.campaign.anchor_assist and settings.load_settings() and settings.anchor_assist,"assistant mode opt-in saved independently")
 action("settings_back");action("resume");await ticks(3)
 energy=game.player.energy;check(await arm("intake"),"valid aimed single tap arms while far from alignment")
 check(absf(game.player.energy-energy)<.05 and game.campaign.progress==0 and game.cooldowns.inertia<=.01,"arming costs no charge and advances nothing")
 action("inertia");check(game.inertia_pending_id=="" and sys.held_id=="","second tap cancels pending action")
 check(await arm("intake"),"can arm again after explicit cancel")
 aim(Vector3(50,0,49));await ticks(3)
 check(game.inertia_pending_id=="" and sys.held_id=="","look away cancels without latch")
 check(await arm("intake"),"can rearm with restored aim")
 action("pause");await ticks(30);check(game.inertia_pending_id=="" and sys.held_id=="","pause clears pending; no queued casts")
 action("resume");await ticks(4);check(game.inertia_pending_id=="" and sys.held_id=="","resume cannot auto-cast stale consent")
 check(await arm("intake"),"arm again")
 var wall:=blocker((game.player.camera.global_position+sys.target_position("intake"))*.5);await ticks(4)
 check(game.inertia_pending_id=="" and sys.held_id=="","new physical occluder cancels pending")
 wall.queue_free();await ticks(4)
 await aim_station("intake");check(await far_phase("intake"),"low resource negative fixture")
 game.player.energy=1.0;action("inertia")
 check(game.inertia_pending_id=="" and sys.held_id=="","unaffordable action not armed")
 for i in range(900):
  if game.player.energy>=game.player.max_energy-.1:break
  await physics_frame
 # Press once far from center, keep stationary and aimed. No further inputs
 # until actual physical phase becomes valid.
 check(await arm("intake"),"single opt-in press from physical misalignment")
 var waiting_energy:float=game.player.energy
 check(await await_latch("intake"),"actual next physical alignment latches")
 check(game.inertia_pending_id=="" and sys.aligned("intake") and game.cooldowns.inertia>.5,"autolatch clears pending and uses exact real path")
 check(waiting_energy-game.player.energy>13.7 and waiting_energy-game.player.energy<14.3 and game.campaign.progress==0,"accepted latch pays once; not a crossing substitute")
 check(await walk_z(2.7) and game.campaign.progress==1 and sys.crossed("intake"),"ordinary first bridge crossing required")
 check(await walk_z(-12.0),"physical middle deck")
 action("camera","tpp");await ticks(40)
 check(await arm("return"),"TPP assisted aim works")
 check(await await_latch("return") and game.inertia_pending_id=="","TPP exact next alignment")
 check(await walk_z(-31.0) and game.campaign.progress==2 and sys.crossed("return"),"second real crossing increments exactly once")
 check(await walk_z(-49.3),"walk to extraction");
 action("interact");await ticks(7);check(game.campaign.chapter==17 and game.state=="chapter","normal extraction enters next chapter")
 action("chapter_begin");await ticks(8)
 for e in get_nodes_in_group("enemy"):
  if game.live.is_ancestor_of(e):e.set_physics_process(false)
 sys=game.world.inertia_system
 await aim_station("ward");check(await far_phase("ward"),"actual ward misalignment")
 action("inertia")
 check(game.player.camera.global_position.distance_to(sys.target_position("ward"))>12.0 and game.inertia_pending_id=="","too-distant TPP camera cannot arm station")
 check(await walk_at(Vector3(3.5,0,-37.5)),"ordinary approach within actual ward range")
 check(await arm("ward"),"same assisted mode for actual rotating ward")
 check(is_instance_valid(game.active_boss) and game.active_boss.guarded,"arming alone does not open boss guard")
 check(await await_latch("ward") and game.active_boss.inertia_exposed and not game.active_boss.guarded,"exact ward alignment opens guard")
 check(game.campaign.progress==0,"no combat victory granted by timing mode")
 check(FileAccess.get_sha256(source)==hash,"original earned checkpoint unchanged")
 var legacy:=Campaign.new();check(legacy.restore({"version":1,"chapter":0,"upgrades":{},"anchor_assist":"true"}) and not legacy.anchor_assist,"malformed new setting safely strict")
 game.queue_free();await process_frame;OS.delay_msec(600);await process_frame
 print("ANCHOR_ASSIST_GATE ",checks-fails,"/",checks," walk_m=",meters)
 quit(1 if fails else 0)
