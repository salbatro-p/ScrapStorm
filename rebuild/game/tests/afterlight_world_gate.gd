extends SceneTree
const World=preload("res://world/world.gd")
const Design=preload("res://world/afterlight_design.gd")
const Player=preload("res://gameplay/player.gd")
const STEP:=1.0
var world:Node3D
var player:CharacterBody3D
var grid:=AStarGrid2D.new()
var heights:Dictionary={}
var checks:=0
var fails:=0

func _initialize()->void:call_deferred("run")
func check(ok:bool,label:String)->void:
 checks+=1
 if not ok:fails+=1
 print("CHECK ","PASS " if ok else "FAIL ",label)
func ticks(n:int)->void:
 for i in n:await physics_frame

func build_grid()->void:
 grid.region=Rect2i(-53,-48,107,97);grid.cell_size=Vector2.ONE
 grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
 grid.update()
 var space:=world.get_world_3d().direct_space_state
 var capsule:=CapsuleShape3D.new();capsule.radius=.38;capsule.height=1.75
 var blocked:=0
 for z in range(-48,49):
  for x in range(-53,54):
   var id:=Vector2i(x,z)
   var ray:=PhysicsRayQueryParameters3D.create(Vector3(x,18,z),Vector3(x,-5,z),1)
   var result:=space.intersect_ray(ray)
   var passable:=not result.is_empty()
   if passable:
    var y:float=result.position.y
    passable=absf(y-Design.height_at(Vector2(id)))<.42 and result.normal.y>.65
    if passable:
     var query:=PhysicsShapeQueryParameters3D.new()
     query.shape=capsule;query.collision_mask=1
     query.transform=Transform3D(Basis.IDENTITY,Vector3(x,y+.945,z))
     passable=space.intersect_shape(query,1).is_empty()
     if passable:heights[id]=y
   if not passable:grid.set_point_solid(id,true);blocked+=1
 print("AFTERLIGHT_GRID ",JSON.stringify({"cells":107*97,"passable":heights.size(),"blocked":blocked}))

func nearest_cell(p:Vector3,radius:int=4)->Vector2i:
 var base:=Vector2i(roundi(p.x),roundi(p.z))
 if grid.region.has_point(base) and not grid.is_point_solid(base):return base
 var best:=Vector2i(10000,10000);var d:=INF
 for dz in range(-radius,radius+1):
  for dx in range(-radius,radius+1):
   var a:=base+Vector2i(dx,dz)
   if grid.region.has_point(a) and not grid.is_point_solid(a) and Vector2(dx,dz).length_squared()<d:
    d=Vector2(dx,dz).length_squared();best=a
 return best

func walk_to(goal:Vector3)->bool:
 var start:=nearest_cell(player.global_position)
 var dest:=nearest_cell(goal)
 if not grid.region.has_point(start) or not grid.region.has_point(dest):return false
 var path:=grid.get_id_path(start,dest)
 if path.is_empty():return false
 var index:=1
 var steps:=0
 var length:=0.0
 var previous:=player.global_position
 while index<path.size() and steps<6000:
  var cell:Vector2i=path[index]
  var delta:=Vector2(float(cell.x)-player.global_position.x,float(cell.y)-player.global_position.z)
  if delta.length()<.48:
   index+=1
   continue
  var v:=delta.limit_length(1.0)
  player.touch_move=v
  await physics_frame
  steps+=1;length+=player.global_position.distance_to(previous);previous=player.global_position
 player.touch_move=Vector2.ZERO
 await ticks(2)
 var remaining:=Vector2(player.global_position.x-goal.x,player.global_position.z-goal.z).length()
 print("AFTERLIGHT_WALK ",JSON.stringify({"goal":[goal.x,goal.z],"meters":length,"ticks":steps,"remaining":remaining,"on_floor":player.is_on_floor()}))
 return index>=path.size() and remaining<1.4 and player.is_on_floor()

func run()->void:
 root.size=Vector2i(1280,720)
 world=World.new();world.graphics_profile="performance";root.add_child(world)
 var report:Dictionary=world.build_sector(5)
 await ticks(5)
 check(report.bounds==Rect2(-55,-50,110,100),"actual 110×100m bounds")
 check(report.build_report.terrain_triangles==5500,"actual 5,500 terrain triangles")
 check(report.build_report.basalt_formations>=35 and report.build_report.crystal_clusters>=15,"substantial distinct rock and crystal formations")
 check(report.landmarks.size()==4 and report.objective_positions.size()==5 and report.enemy_positions.size()==6,"four landmarks and actual mission anchors")
 check(world._static.get_node("EcholightGround").shape is ConcavePolygonShape3D,"native terrain collider is real triangle mesh")
 check(world._props.get_child_count()==10,"ten real collectible salvage caches")
 # Heightfield range, path flat/gently sloped; physical test below uses real colliders.
 var minimum:=INF;var maximum:=-INF
 for x in range(-50,51,2):
  for z in range(-46,47,2):
   var h:=Design.height_at(Vector2(x,z));minimum=minf(minimum,h);maximum=maxf(maximum,h)
 check(maximum-minimum>2.0,"real non-flat terrain height variation")
 build_grid()
 var spawn:=nearest_cell(report.spawn)
 check(grid.region.has_point(spawn),"spawn walkable")
 for target in report.objective_positions+report.enemy_positions:
  var cell:=nearest_cell(target)
  check(grid.region.has_point(cell) and not grid.get_id_path(spawn,cell).is_empty(),"reachable actual objective / enemy anchor "+str(target))
 for cache in world._props.get_children():
  var cell:=nearest_cell(cache.global_position,4)
  check(grid.region.has_point(cell) and not grid.get_id_path(spawn,cell).is_empty(),"cache reachable from outside physical body "+str(cache.name))
 # Real character locomotion, no position writes after initial spawn.
 player=Player.new();player.set_meta("graphics_preset","performance");root.add_child(player)
 player.global_position=report.spawn;player.active=true;await ticks(12)
 check(player.is_on_floor(),"player lands on actual sculpted terrain")
 for target in [report.objective_positions[0],report.objective_positions[1],report.objective_positions[2],report.objective_positions[4]]:
  check(await walk_to(target),"normal movement reaches "+str(target))
 # Profile switches preserve actual terrain and all colliders.
 var col_count:int=world._static.get_child_count()
 var mesh_id:int=world._visuals.get_node("EcholightTerrain").mesh.get_instance_id()
 world.set_graphics_profile("quality");await ticks(2)
 check(world._static.get_child_count()==col_count and world._visuals.get_node("EcholightTerrain").mesh.get_instance_id()==mesh_id,"quality retains identical geometry and colliders")
 check(world._materials["terrain"].albedo_texture!=null and world._materials["terrain"].normal_enabled,"quality geological PBR")
 world.set_graphics_profile("performance")
 check(world._materials["terrain"].albedo_texture==null,"mobile terrain avoids expensive maps")
 print("AFTERLIGHT_WORLD_GATE ",checks-fails,"/",checks," height_range=",minimum," → ",maximum," report=",JSON.stringify(report.build_report))
 player.queue_free();world.queue_free();await process_frame;OS.delay_msec(750);await process_frame
 quit(1 if fails else 0)
