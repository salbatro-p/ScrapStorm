extends SceneTree
const World=preload("res://world/world.gd")
const Player=preload("res://gameplay/player.gd")
const Design=preload("res://world/folded_harbor_design.gd")
var world:Node3D
var player:CharacterBody3D
var checks:=0;var failures:=0
var meters:=0.0
func _initialize()->void:call_deferred("run")
func check(ok:bool,label:String)->void:
 checks+=1;if not ok:failures+=1
 print("CHECK ","PASS " if ok else "FAIL ",label)
func ticks(n:int)->void:
 for i in range(n):await physics_frame
func drive_to(goal:Vector3,max_ticks:int=900)->bool:
 var previous:=player.global_position
 for i in range(max_ticks):
  var d:=Vector2(goal.x-player.global_position.x,goal.z-player.global_position.z)
  if d.length()<.45:
   player.touch_move=Vector2.ZERO;await ticks(3)
   return true
  var v:Vector3=player.global_basis.inverse()*Vector3(d.x,0,d.y).normalized()
  player.touch_move=Vector2(v.x,v.z)
  await physics_frame
  meters+=previous.distance_to(player.global_position);previous=player.global_position
 player.touch_move=Vector2.ZERO;await ticks(2);return false
func ray_floor(at:Vector3)->Dictionary:
 var q:=PhysicsRayQueryParameters3D.create(Vector3(at.x,4,at.z),Vector3(at.x,-4,at.z),1)
 return world.get_world_3d().direct_space_state.intersect_ray(q)
func blocker(at:Vector3)->RigidBody3D:
 var body:=RigidBody3D.new();body.gravity_scale=0;body.collision_layer=8;body.collision_mask=0
 var s:=CollisionShape3D.new();var b:=BoxShape3D.new();b.size=Vector3(.65,.65,.65);s.shape=b;body.add_child(s);root.add_child(body);body.global_position=at
 return body
func run()->void:
 root.size=Vector2i(1280,720)
 world=World.new();world.graphics_profile="performance";root.add_child(world)
 var report:Dictionary=world.build_sector(6);await ticks(5)
 check(report.bounds==Rect2(-59,-55,118,110),"118×110m authored seventh sector")
 check(report.forge_sockets.size()==4 and report.landmarks.size()==4,"two spans, two cover sites, four landmarks")
 check(world._props.get_child_count()==12,"twelve actual salvage caches")
 var forge:Node3D=world.forge_system
 for id in ["span_a","span_b"]:
  var spec:Dictionary=forge.specs[id]
  check(forge.status(id)=="empty" and forge.barriers[id].size()==2,"actual blocked approaches "+id)
  var hit:=ray_floor(spec.center)
  check(not hit.is_empty() and hit.position.y< -2.8,"actual unbuilt channel floor below tide "+id)
 player=Player.new();player.set_meta("graphics_preset","performance");root.add_child(player);player.global_position=report.spawn;player.active=true
 await ticks(7)
 var a:Dictionary=forge.specs.span_a
 check(await drive_to(a.socket+Vector3(0,0,2.1)),"normal movement reaches first reconstruction socket")
 var crossed:bool=await drive_to(a.survey,150)
 check(not crossed and player.global_position.z>22.2 and player.is_on_floor(),"real safety rail prevents walking across missing bridge")
 var occupied:=blocker(a.center);await ticks(3)
 check(forge.request("span_a")=="occupied" and forge.status("span_a")=="empty","occupied physical volume rejected")
 occupied.queue_free();await ticks(5)
 check(forge.request("span_a")=="started","actual construction started")
 await ticks(20)
 check(forge.status("span_a")=="building" and forge.structures.span_a.solid[0].disabled,"visible preview remains noncolliding")
 var late:=blocker(a.center);await ticks(75)
 check(forge.status("span_a")=="empty" and forge.barriers.has("span_a"),"late intrusion cancels build and retains safety rail")
 late.queue_free();await ticks(4)
 check(forge.request("span_a")=="started","blocked site can be retried")
 check(forge.request("span_a")=="building","duplicate request cannot allocate a second span")
 await ticks(76)
 check(forge.is_ready("span_a") and not forge.barriers.has("span_a"),"actual collider committed, barriers opened")
 var hit:=ray_floor(a.center)
 check(not hit.is_empty() and absf(hit.position.y-.15)<.01,"reconstructed deck has exact physical height")
 check(await drive_to(a.survey) and player.is_on_floor(),"normal movement crosses first 8m channel")
 var b:Dictionary=forge.specs.span_b
 check(await drive_to(b.socket+Vector3(0,0,2.1)),"normal movement traverses terrace to second socket")
 check(forge.request("span_b")=="started","second construction started")
 await ticks(76)
 check(forge.is_ready("span_b") and await drive_to(b.survey),"actual second 8m crossing")
 check(await drive_to(report.objective_positions.back()),"normal movement reaches Tide Ledger")
 var cover:Dictionary=forge.specs.cover_a
 check(forge.request("cover_a")=="started","cover uses same actual construction pipeline")
 await ticks(76)
 var ray:=PhysicsRayQueryParameters3D.create(cover.center+Vector3(0,0,4),cover.center+Vector3(0,0,-4),1)
 check(not world.get_world_3d().direct_space_state.intersect_ray(ray).is_empty(),"cover physically blocks line of sight")
 print("HARBOR_ROUTE ",JSON.stringify({"meters":meters,"position":[player.global_position.x,player.global_position.y,player.global_position.z]}))
 player.queue_free();world.queue_free();await ticks(3)
 world=World.new();root.add_child(world);var saved:Dictionary=world.build_sector(6,false,true);await ticks(6)
 check(world.forge_system.is_ready("span_a") and world.forge_system.is_ready("span_b"),"restored second chapter reconstructs both physical spans")
 check(absf(ray_floor(Design.SOCKETS[0].center).position.y-.15)<.01,"restored collision exists")
 print("HARBOR_WORLD_GATE ",checks-failures,"/",checks," report=",JSON.stringify(report.build_report))
 world.queue_free();await process_frame;OS.delay_msec(500);quit(0 if failures==0 else 1)
