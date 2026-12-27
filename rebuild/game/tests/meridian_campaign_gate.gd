extends SceneTree
## Production Main/HUD integration, with enemies disabled only for isolating the
## feature route. Boss combat and unseeded full campaign are separate gates.
const Main=preload("res://main.tscn")
const Campaign=preload("res://gameplay/campaign.gd")
const Layout=preload("res://world/meridian_prism_layout.gd")
var game
var grid:AStarGrid2D
var checks:=0;var fails:=0;var meters:=0.0
func _initialize()->void:call_deferred("run")
func check(ok:bool,label:String)->void:
 checks+=1
 if not ok:fails+=1
 print("CHECK ","PASS " if ok else "FAIL ",label)
func ticks(n:int)->void:
 for i in n:await physics_frame
func action(id:String,v:Variant=null)->void:game.hud.action.emit(id,v)
func aim(at:Vector3)->void:
 var d:Vector3=game.player.camera.global_position.direction_to(at)
 game.player.look(Vector2(-wrapf(atan2(-d.x,-d.z)-game.player.yaw,-PI,PI)/.003,-(asin(clampf(d.y,-1,1))-game.player.pitch)/.003))
func build_grid()->void:
 grid=AStarGrid2D.new();grid.region=Rect2i(-59,-53,119,107);grid.cell_size=Vector2.ONE;grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES;grid.update()
 var space:PhysicsDirectSpaceState3D=game.world.get_world_3d().direct_space_state
 var capsule:=CapsuleShape3D.new();capsule.radius=.50;capsule.height=1.75
 var q:=PhysicsShapeQueryParameters3D.new();q.shape=capsule;q.collision_mask=1
 for z in range(-53,54):
  for x in range(-59,60):
   var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x,2.1,z),Vector3(x,-.3,z),1))
   var valid:bool=not hit.is_empty() and absf(hit.position.y)<.03 and hit.normal.y>.9
   if valid:
    q.transform=Transform3D(Basis.IDENTITY,Vector3(x,.94,z));valid=space.intersect_shape(q,1).is_empty()
   if not valid:grid.set_point_solid(Vector2i(x,z),true)
func closest(p:Vector3)->Vector2i:
 var base:=Vector2i(roundi(p.x),roundi(p.z))
 for r in range(5):
  for x in range(-r,r+1):
   for z in range(-r,r+1):
    var v:=base+Vector2i(x,z)
    if grid.region.has_point(v) and not grid.is_point_solid(v):return v
 return base
func drive(target:Vector3,stop:=1.8)->bool:
 var p=game.player
 var path:=grid.get_id_path(closest(p.global_position),closest(target))
 if path.is_empty():return false
 var i:=1;var prev:Vector3=p.global_position
 for tick in range(4800):
  var pos:Vector3=p.global_position
  if Vector2(pos.x-target.x,pos.z-target.z).length()<stop:
   p.touch_move=Vector2.ZERO;await ticks(3);return p.is_on_floor()
  while i<path.size() and Vector2(path[i].x-pos.x,path[i].y-pos.z).length()<.50:i+=1
  var dest:=Vector2(path[i]) if i<path.size() else Vector2(target.x,target.z)
  var input:Vector2=(dest-Vector2(pos.x,pos.z)).limit_length(1.0)
  var local:Vector3=p.global_basis.inverse()*Vector3(input.x,0,input.y)
  p.touch_move=Vector2(local.x,local.z)
  await physics_frame;meters+=p.global_position.distance_to(prev);prev=p.global_position
 p.touch_move=Vector2.ZERO;return false
func blocker(mid:Vector3)->StaticBody3D:
 var n:=StaticBody3D.new();n.collision_layer=1;n.collision_mask=0
 var c:=CollisionShape3D.new();var s:=BoxShape3D.new();s.size=Vector3(1.0,2.5,1.0);c.shape=s;n.add_child(c);game.world.add_child(n);n.global_position=mid
 return n
func run()->void:
 root.size=Vector2i(1280,720)
 var c=Campaign.new()
 check(not c.begin_meridian(),"new game cannot bypass prior arcs")
 for d in ["blueprints","reserve"]:
  var prior={"version":1,"chapter":13,"ending":"wait","afterlight_decision":"preserve","harbor_decision":d,"upgrades":{"armor":2},"scrap":124,"echoes":{"5:signal":true},"has_checkpoint":true,"graphics":"performance"}
  check(c.restore(prior) and c.begin_meridian(),"old Harbor checkpoint migrates and opens IV: "+d)
  check(c.chapter==14 and c.harbor_decision==d and c.scrap>=124 and c.upgrades.armor==2 and c.echoes.has("5:signal"),"retains prior choices/inventory")
  check(not c.begin_meridian() and not c.choose_meridian("broadcast"),"reject duplicate arc and premature final decision")
  check(c.save_at("user://meridian-compat.json"),"chapter 15 checkpoint writes")
  var read=Campaign.new()
  check(read.load_at("user://meridian-compat.json") and read.chapter==14 and read.harbor_decision==d,"independent checkpoint read")
 game=Main.instantiate();root.add_child(game);await ticks(8)
 check(game.campaign.restore({"version":1,"chapter":13,"ending":"wait","afterlight_decision":"preserve","harbor_decision":"blueprints","upgrades":{"armor":3},"has_checkpoint":true,"graphics":"performance"}),"restore disposable Harbor fixture")
 game.campaign.save_at();action("continue");await ticks(5)
 check(game.state=="ending_done" and game.hud.screen=="harbor_review","actual old checkpoint offers continuation")
 action("meridian_begin");await ticks(8)
 if game.state=="cinematic":action("cinematic_skip");await ticks(4)
 check(game.campaign.chapter==14 and game.state=="chapter","actual opening and skip")
 action("chapter_begin");await ticks(20)
 check(game.state=="play" and game.sector_data.sector_name=="Meridian Vault" and game._prism_unlocked(),"actual Main sector and Prism unlock")
 if not is_instance_valid(game.world) or not is_instance_valid(game.world.prism_system):quit(2);return
 var prism=game.world.prism_system
 for e in get_nodes_in_group("enemy"):
  if game.live.is_ancestor_of(e):e.process_mode=Node.PROCESS_MODE_DISABLED;e.collision_layer=0
 build_grid()
 check(game.player.is_on_floor(),"natural arrival lands")
 var echo:Node3D=game.bonus_markers[0]
 check(echo.has_meta("echo_id") and echo.global_position.distance_to(game.mission_markers[0].global_position)>8.0,"bonus archive has distinct physical anchor and no receiver label overlap")
 check(game._navigation_target()==prism.station("a"),"initial guidance directs to first junction")
 check(await drive(game.mission_markers[0].global_position),"reach disconnected receiver by ordinary movement")
 action("interact");check(game.campaign.progress==0 and not prism.sealed,"disconnected receiver rejects verification")
 check(await drive(Layout.POINTS.a),"reach A via actual input")
 var n:Node3D=prism.station("a")
 var energy:float=game.player.energy
 aim(n.global_position+Vector3.UP*8);await ticks(2);action("prism")
 check(prism.turns.is_empty() and game.player.energy>=energy-.01,"wrong aim cannot spend or rotate")
 aim(n.global_position);await ticks(2)
 var wall:=blocker(game.player.camera.global_position.lerp(n.global_position,.5));await ticks(2)
 energy=game.player.energy;action("prism")
 check(prism.turns.is_empty() and game.player.energy>=energy-.01,"actual wall occludes Prism Link")
 wall.queue_free();await ticks(4)
 energy=game.player.energy;action("prism");await ticks(10)
 check(prism.turns.has("a") and game.cooldowns.prism>0 and game.player.energy<energy-4,"HUD action pays and turns actual rotor")
 var time:float=prism.turns.a.elapsed
 action("pause");await ticks(60);check(prism.turns.has("a") and is_equal_approx(time,float(prism.turns.a.elapsed)),"pause freezes incomplete rotor")
 action("resume");await ticks(45)
 check(prism.orientations.a==1 and game._navigation_target()==prism.station("b"),"A commits physical route and guidance advances")
 action("pause");action("settings");action("language","ar");await ticks(2)
 check(prism.labels.a.text.contains("منشور") and game.mission_markers[0].label.text.contains("المستقبل"),"world and objective Arabic update without rebuilding")
 action("language","en");action("settings_back");action("resume");await ticks(2)
 check(game.state=="play" and game.hud.screen=="game","normal settings return restores gameplay")
 check(await drive(Layout.POINTS.b),"reach B via ordinary input")
 aim(prism.station("b").global_position);await ticks(2);action("prism");await ticks(46)
 check(prism.orientations.b==1 and not prism.solved,"wrong B port cannot fake solution")
 action("prism");await ticks(46)
 check(prism.orientations.b==2 and game._navigation_target()==prism.station("c"),"second cast advances to C")
 check(await drive(Layout.POINTS.c),"reach C via ordinary input")
 aim(prism.station("c").global_position);await ticks(2);action("prism");await ticks(46);action("prism");await ticks(46)
 check(prism.orientations.c==0 and prism.solved and prism.route_segments.size()==4 and game._navigation_target()==game.mission_markers[0],"four physical ray links energize receiver")
 check(game.campaign.progress==0 and not prism.sealed,"route alone does not award mission")
 check(await drive(game.mission_markers[0].global_position),"walk to actually energized receiver")
 var scrap:int=game.campaign.scrap;action("interact");await ticks(6)
 check(prism.sealed and game.campaign.progress==1 and game.campaign.scrap==scrap+12 and is_instance_valid(game.exit_marker),"receiver awards once and unlocks extraction")
 action("interact");await ticks(3);check(game.campaign.progress==1 and game.campaign.scrap==scrap+12,"no duplicated receiver reward")
 check(await drive(echo.global_position),"walk to distinct optional archive reading alcove")
 action("interact");await ticks(3);check(game.campaign.echoes.has("7:signal") and game.campaign.scrap==scrap+19,"separate archive reward collected exactly once")
 action("interact");await ticks(2);check(game.campaign.scrap==scrap+19,"archive also cannot repeat its reward")
 check(await drive(game.exit_marker.global_position),"natural extraction after verified route")
 action("interact");await ticks(8)
 check(game.campaign.chapter==15 and game.state=="chapter" and game.world.prism_system.sealed and game.world.prism_system.stations.has("ward"),"chapter16 reconstructs main circuit plus ward")
 var restored:=Campaign.new()
 check(restored.load_at() and restored.chapter==15 and restored.harbor_decision=="blueprints","independent disk readback of chapter 16")
 print("MERIDIAN_CAMPAIGN_GATE ",checks-fails,"/",checks," walk_m=",meters)
 game.queue_free();await process_frame;OS.delay_msec(300);quit(1 if fails else 0)
