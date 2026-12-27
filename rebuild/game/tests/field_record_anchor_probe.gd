extends SceneTree
const World=preload("res://world/world.gd")
const Design=preload("res://world/afterlight_design.gd")
const Catalog=preload("res://gameplay/field_record_catalog.gd")
var world
var grid:AStarGrid2D
var heights:Dictionary
func _initialize()->void:call_deferred("run")
func ticks(n:int)->void:
 for i in n:await physics_frame
func build(index:int)->void:
 grid=AStarGrid2D.new();grid.region=Rect2i(-53,-48,107,97) if index==5 else (Rect2i(-55,-52,111,105) if index==6 else Rect2i(-38,-38,77,77));grid.cell_size=Vector2.ONE;grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES;grid.update();heights={}
 var space:PhysicsDirectSpaceState3D=world.get_world_3d().direct_space_state
 var capsule:=CapsuleShape3D.new();capsule.radius=.55;capsule.height=1.75
 var query:=PhysicsShapeQueryParameters3D.new();query.shape=capsule;query.collision_mask=1
 for z in range(grid.region.position.y,grid.region.end.y):
  for x in range(grid.region.position.x,grid.region.end.x):
   var id:=Vector2i(x,z)
   var expected:=Design.height_at(Vector2(id)) if index==5 else (.15 if index==6 else 0.0)
   var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x,expected+1.8,z),Vector3(x,expected-.35,z),1))
   var ok:bool=not hit.is_empty() and absf(hit.position.y-expected)<.24 and hit.normal.y>.65
   if ok:
    query.transform=Transform3D(Basis.IDENTITY,Vector3(x,hit.position.y+.94,z))
    ok=space.intersect_shape(query,1).is_empty()
    if ok:heights[id]=hit.position.y
   if not ok:grid.set_point_solid(id,true)
func run()->void:
 for index in range(7):
  world=World.new();world.graphics_profile="performance";root.add_child(world)
  var data:Dictionary=world.build_sector(index,false,index==6);await ticks(5);build(index)
  var spawn:=Vector2i(roundi(data.spawn.x),roundi(data.spawn.z))
  for spec in Catalog.RECORDS:
   if spec.sector!=index:continue
   var target:=Vector2i(spec.point)
   var candidates:Array[Dictionary]=[]
   for x in range(-8,9):
    for z in range(-8,9):
     var p:=target+Vector2i(x,z)
     if not grid.region.has_point(p) or grid.is_point_solid(p):continue
     var near:=false
     for other:Vector3 in data.objective_positions+data.enemy_positions:
      if Vector2(p).distance_to(Vector2(other.x,other.z))<4.0:near=true;break
     if near:continue
     var path:=grid.get_id_path(spawn,p)
     if path.is_empty():continue
     candidates.append({"x":p.x,"z":p.y,"distance":Vector2(p-target).length(),"path_cells":path.size(),"y":heights[p]})
   candidates.sort_custom(func(a,b):return a.distance<b.distance or (a.distance==b.distance and a.path_cells<b.path_cells))
   print("RECORD_ANCHOR ",JSON.stringify({"sector":index,"id":spec.id,"requested":str(target),"candidates":candidates.slice(0,6)}))
  world.queue_free();await ticks(4)
 quit()
