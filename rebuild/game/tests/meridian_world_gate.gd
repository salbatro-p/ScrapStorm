extends SceneTree
const World=preload("res://world/world.gd")
const Design=preload("res://world/meridian_design.gd")
const Layout=preload("res://world/meridian_prism_layout.gd")
const Player=preload("res://gameplay/player.gd")
var world
var player:CharacterBody3D
var grid:AStarGrid2D
var checks:=0;var fails:=0;var meters:=0.0
func _initialize()->void:call_deferred("run")
func check(ok:bool,label:String)->void:
 checks+=1;if not ok:fails+=1
 print("CHECK ","PASS " if ok else "FAIL ",label)
func ticks(n:int)->void:
 for i in n:await physics_frame
func build_grid()->void:
 grid=AStarGrid2D.new();grid.region=Rect2i(-59,-53,119,107);grid.cell_size=Vector2.ONE;grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES;grid.update()
 var space:PhysicsDirectSpaceState3D=world.get_world_3d().direct_space_state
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
func drive(target:Vector3)->bool:
 var path:=grid.get_id_path(closest(player.global_position),closest(target))
 if path.is_empty():return false
 var i:=1;var prev:=player.global_position
 for tick in range(4500):
  var pos:=player.global_position
  if Vector2(pos.x-target.x,pos.z-target.z).length()<1.8:
   player.touch_move=Vector2.ZERO;await ticks(2);return player.is_on_floor()
  while i<path.size() and Vector2(path[i].x-pos.x,path[i].y-pos.z).length()<.5:i+=1
  var dest:=Vector2(path[i]) if i<path.size() else Vector2(target.x,target.z)
  player.touch_move=(dest-Vector2(pos.x,pos.z)).limit_length(1.0)
  await physics_frame;meters+=player.global_position.distance_to(prev);prev=player.global_position
 player.touch_move=Vector2.ZERO;return false
func run()->void:
 world=World.new();root.add_child(world);world.graphics_profile="performance"
 var data:Dictionary=world.build_sector(7);await ticks(6)
 check(data.bounds==Rect2(-62.5,-57,125,114) and data.landmarks.size()==4,"actual eighth distinct 125×114m environment")
 check(world.prism_system!=null and world.prism_system.stations.size()==3,"three actual interactive prisms integrated")
 check(world._props.get_child_count()==12 and data.build_report.colliders>25,"actual caches and physical architecture")
 check(world._meridian_floor_material.albedo_texture!=null,"authored unique floor albedo in mobile")
 var prism=world.prism_system
 var found:=0
 for a in range(3):
  for b in range(3):
   for c in range(3):
    prism.orientations={"a":a,"b":b,"c":c,"ward":0};prism.refresh_route()
    var expected:=a==1 and b==2 and c==0
    check(prism.solved==expected,"actual world ray path "+str([a,b,c]))
    if prism.solved:found+=1
 check(found==1,"unique correct path with all production colliders")
 prism.setup()
 build_grid()
 player=Player.new();player.set_meta("graphics_preset","performance");root.add_child(player);player.global_position=data.spawn;player.active=true
 var landed:=0
 for i in range(18):
  await physics_frame
  if player.is_on_floor() and landed==0:landed=i+1
 check(player.is_on_floor() and landed>0 and absf(player.global_position.y)<.12,"actual normal spawn lands on authored floor")
 print("SPAWN_LANDING ticks=",landed," pos=",player.global_position)
 for id in Layout.ORDER:
  check(await drive(Layout.POINTS[id]),"ordinary physical movement reaches station "+str(id))
 check(await drive(data.objective_positions[3]),"ordinary movement reaches receiver verification anchor")
 check(await drive(data.enemy_positions.back()),"ordinary movement reaches northern arena")
 var col:int=world._static.get_child_count()
 world.set_graphics_profile("quality");await ticks(3)
 check(world._meridian_floor_material.normal_enabled and world._meridian_floor_material.normal_texture!=null and world._meridian_floor_material.roughness_texture!=null,"real quality PBR floor maps")
 check(world._static.get_child_count()==col,"profile never changes collisions")
 world.set_graphics_profile("performance");await ticks(3)
 check(not world._meridian_floor_material.normal_enabled and world._meridian_floor_material.albedo_texture!=null,"performance uses bounded one-texture floor")
 player.queue_free();world.queue_free();await ticks(3)
 world=World.new();root.add_child(world);world.graphics_profile="performance";world.build_sector(7,false,false,true);await ticks(8)
 prism=world.prism_system
 check(prism.solved and prism.sealed and prism.stations.has("ward") and not prism.ward_open,"boss checkpoint reconstructs physically completed main circuit")
 check(prism.request_turn("ward")=="started","actual arena ward can be turned")
 await ticks(45);check(prism.ward_open,"actual world ray reaches ward receiver")
 print("MERIDIAN_WORLD_GATE ",checks-fails,"/",checks," walk_m=",meters," report=",JSON.stringify(data.build_report))
 world.queue_free();await process_frame;OS.delay_msec(300);quit(1 if fails else 0)
