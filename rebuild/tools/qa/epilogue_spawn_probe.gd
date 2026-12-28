extends SceneTree
const World=preload("res://world/world.gd")
const Catalog=preload("res://gameplay/field_record_catalog.gd")
const Terrain=preload("res://world/afterlight_design.gd")
var world:Node3D
func _initialize()->void:call_deferred("run")
func ground(index:int,p:Vector2)->float:
 return Terrain.height_at(p) if index==5 else (.15 if index==6 else 0.0)
func run()->void:
 world=World.new();root.add_child(world)
 var result:Array=[]
 for index in range(11):
  world.graphics_profile="performance"
  var info:Dictionary=world.build_sector(index,index==0,index==6,index==7,false,false)
  if index==10:world.orison_system.restore_completed()
  await physics_frame;await physics_frame
  var spawn:Vector3=info.spawn
  var s:=Vector2i(roundi(spawn.x),roundi(spawn.z))
  var grid:=AStarGrid2D.new();grid.region=Rect2i(s-Vector2i(17,17),Vector2i(35,35));grid.cell_size=Vector2.ONE;grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES;grid.update()
  var shape:=CapsuleShape3D.new();shape.radius=.50;shape.height=1.75
  var query:=PhysicsShapeQueryParameters3D.new();query.shape=shape;query.collision_mask=1
  var space:=world.get_world_3d().direct_space_state
  for z in range(grid.region.position.y,grid.region.end.y):
   for x in range(grid.region.position.x,grid.region.end.x):
    var id:=Vector2i(x,z);var expected:=ground(index,Vector2(id))
    var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x,expected+1.8,z),Vector3(x,expected-.35,z),1))
    var passable:bool=not hit.is_empty() and absf(hit.position.y-expected)<.23 and hit.normal.y>.65
    if passable:
     query.transform=Transform3D(Basis.IDENTITY,Vector3(x,hit.position.y+.94,z));passable=space.intersect_shape(query,1).is_empty()
    if not passable:grid.set_point_solid(id,true)
  var options:Array=[]
  for z in range(grid.region.position.y,grid.region.end.y):
   for x in range(grid.region.position.x,grid.region.end.x):
    var id:=Vector2i(x,z)
    var distance:=Vector2(id-s).length()
    if distance<7.5 or distance>15.5 or grid.is_point_solid(id):continue
    var min_clear:=100.0
    for old:Dictionary in Catalog.available(index,21):min_clear=minf(min_clear,Vector2(id).distance_to(old.point))
    for o:Vector3 in info.objective_positions:min_clear=minf(min_clear,Vector2(id).distance_to(Vector2(o.x,o.z)))
    var echo:Vector3=info.get("echo_position",Vector3.ZERO);min_clear=minf(min_clear,Vector2(id).distance_to(Vector2(echo.x,echo.z)))
    if min_clear<3.0:continue
    var path:=grid.get_id_path(s,id)
    if path.size()<2:continue
    # Avoid a collectible in an irregular/crowded corner: 8 neighboring
    # cells must be walkable as well. Favor distance and clearance.
    var clear:=true
    for dx in range(-1,2):
     for dz in range(-1,2):
      if grid.is_point_solid(id+Vector2i(dx,dz)):clear=false
    if not clear:continue
    options.append({"point":[id.x,id.y],"path":path.size(),"dist":distance,"clearance":min_clear,"score":distance+minf(min_clear,7.0)})
  options.sort_custom(func(a,b):return a.score>b.score)
  if options.is_empty():printerr("NO_POINT ",index);result.append({"index":index,"spawn":str(spawn),"options":[]})
  else:result.append({"index":index,"spawn":str(spawn),"options":options.slice(0,4)})
 print("EPILOGUE_POINTS ",JSON.stringify(result));world.queue_free();await process_frame;quit(0 if result.all(func(x):return not x.options.is_empty()) else 1)
