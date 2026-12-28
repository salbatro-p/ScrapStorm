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
func run()->void:
 root.size=Vector2i(1280,720)
 var c:=Campaign.new();check(not c.begin_cinder(),"fresh profile cannot unlock Arc V")
 for decision in ["broadcast","shelter"]:
  var old={"version":1,"chapter":15,"ending":"wait","afterlight_decision":"preserve","harbor_decision":"reserve","meridian_decision":decision,"upgrades":{"armor":2},"scrap":42,"has_checkpoint":true,"graphics":"performance"}
  check(c.restore(old) and c.cinder_decision=="" and c.begin_cinder(),"v39 Meridian migration "+decision)
  check(c.chapter==16 and c.meridian_decision==decision and c.scrap==42 and c.upgrades.armor==2,"all prior choices preserved "+decision)
  check(not c.begin_cinder() and not c.choose_cinder("cadence"),"reject duplicate or premature choice "+decision)
  check(c.save_at("user://cinder-migration.json"),"actual new save write")
  var read:=Campaign.new();check(read.load_at("user://cinder-migration.json") and read.snapshot()==c.snapshot(),"independent migration readback")
 var source:=OS.get_environment("SCRAPSTORM_EARNED_SAVE");var hash:=FileAccess.get_sha256(source)
 check(c.load_at(source) and c.chapter==15 and c.meridian_decision=="broadcast","actual earned v39 journey checkpoint")
 check(c.save_at(),"copy earned checkpoint, not modify source")
 game=Main.instantiate();root.add_child(game);await ticks(8)
 action("continue");await ticks(4)
 check(game.hud.screen=="meridian_review" and game.state=="ending_done","actual Arc V offer")
 action("cinder_begin");await ticks(5)
 check(game.state=="cinematic" and game.campaign.chapter==16 and game.cinematic_kind=="cinder_arrival","live new-world cinematic")
 action("cinematic_skip");await ticks(4);action("chapter_begin");await ticks(6)
 check(game.state=="play" and game._inertia_unlocked() and game.world._sector==8 and game.hud.screen=="game","normal play unlocks actual Anchor")
 for e in get_nodes_in_group("enemy"):
  if game.live.is_ancestor_of(e):e.set_physics_process(false)
 var sys=game.world.inertia_system
 check(await walk_z(19.1),"ordinary physics from spawn to first station")
 await aim_station("intake")
 for i in range(160):
  if not sys.aligned("intake"):break
  await physics_frame
 var energy:float=game.player.energy
 action("inertia")
 check(sys.held_id=="" and absf(game.player.energy-energy)<.001 and game.campaign.progress==0,"misaligned action cannot spend charge or progress")
 check(await aligned("intake"),"actual deck arrives in alignment")
 await aim_station("intake")
 var wall:=blocker((game.player.camera.global_position+sys.target_position("intake"))*.5);await ticks(3)
 energy=game.player.energy;action("inertia")
 check(sys.held_id=="" and absf(game.player.energy-energy)<.001,"occluded station cannot be anchored")
 wall.queue_free();await ticks(4)
 # Fixture negative control: unavailable resource, then wait for natural regen.
 game.player.energy=1.0;check(await aligned("intake"),"reaches aligned opportunity")
 await aim_station("intake");energy=game.player.energy;action("inertia")
 check(sys.held_id=="" and absf(game.player.energy-energy)<.001,"insufficient charge cannot latch")
 for i in range(420):
  if game.player.energy>=14.1:break
  await physics_frame
 check(await aligned("intake"),"natural charge recovery and next alignment")
 aim(sys.target_position("intake"))
 energy=game.player.energy;action("inertia")
 check(sys.held_id=="intake" and absf(energy-game.player.energy-14.0)<.05 and game.campaign.progress==0,"actual action cost once; press does not substitute crossing")
 check(game.cooldowns.inertia>.5,"new cooldown actual")
 var hold:float=sys.hold_left;var p:Vector3=sys.bridges.intake.body.global_position
 action("pause");await ticks(60)
 check(sys.hold_left==hold and sys.bridges.intake.body.global_position==p,"pause freezes actual hold and bridge")
 action("resume");await ticks(3)
 check(await walk_z(2.7) and sys.crossed("intake") and game.campaign.progress==1,"real first crossing advances one")
 check(await walk_z(-12.0),"actual middle dry deck")
 # New chapter remains independent of prior camera choice.
 action("camera","tpp");await ticks(40);await aim_station("return")
 check(await aligned("return"),"second actual bridge aligned")
 aim(sys.target_position("return"));energy=game.player.energy;action("inertia")
 check(sys.held_id=="return" and energy-game.player.energy>13.9,"TPP real aim and action")
 check(await walk_z(-31.0) and sys.crossed("return") and game.campaign.progress==2,"second physical crossing completes mission")
 check(game.campaign.ready_to_advance() and game.mission_complete and is_instance_valid(game.exit_marker),"real extraction available only after two crossings")
 check(await walk_z(-49.3),"actual walk to final extraction")
 action("interact");await ticks(7)
 check(game.campaign.chapter==17 and game.state=="chapter" and game.world._sector==8,"advance to Chapter18 through actual extraction")
 var disk:=Campaign.new();check(disk.load_at() and disk.chapter==17 and disk.meridian_decision=="broadcast","independent checkpoint preserves previous choices")
 check(game.player.global_position.z< -30 and game.world.inertia_system.ward_enabled,"new chapter north authored spawn and physical ward actuator")
 check(FileAccess.get_sha256(source)==hash,"source earned previous checkpoint untouched")
 game.queue_free();await process_frame;OS.delay_msec(600);await process_frame
 print("CINDER_CAMPAIGN_GATE ",checks-fails,"/",checks," walk_m=",meters)
 quit(1 if fails else 0)
