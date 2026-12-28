extends SceneTree
const World=preload("res://world/world.gd")
const Player=preload("res://gameplay/player.gd")
const Arrival=preload("res://gameplay/expedition_arrival.gd")
const Orison=preload("res://world/orison_receivers.gd")
var world:Node3D;var actor:CharacterBody3D;var n:=0;var fails:Array[String]=[];var walked:=0.0
func _initialize()->void:call_deferred("run")
func check(ok:bool,l:String)->void:n+=1;print("CHECK ","PASS " if ok else "FAIL ",l);if not ok:fails.append(l)
func ticks(count:int)->void:
 for i in count:
  var old:=actor.global_position;await physics_frame;walked+=old.distance_to(actor.global_position)
func walk(target:Vector3,limit:=700)->bool:
 for i in limit:
  var d:=Vector3(target.x-actor.global_position.x,0,target.z-actor.global_position.z)
  if d.length()<.22:actor.touch_move=Vector2.ZERO;await ticks(12);return true
  var local:=actor.global_basis.inverse()*d.limit_length(1);actor.touch_move=Vector2(local.x,local.z);await ticks(1)
 actor.touch_move=Vector2.ZERO;return false
func mesh_stats(root:Node3D)->Dictionary:
 var tris:=0;var bounds:=AABB();var first:=true;var surfaces:=0
 for part in root.find_children("*","MeshInstance3D",true,false):
  var mesh:Mesh=part.mesh
  var b:AABB=part.global_transform*mesh.get_aabb()
  bounds=b if first else bounds.merge(b);first=false
  for i in mesh.get_surface_count():
   var a:Array=mesh.surface_get_arrays(i);var idx:PackedInt32Array=a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX]!=null else PackedInt32Array();tris+=int((idx.size() if idx.size()>0 else a[Mesh.ARRAY_VERTEX].size())/3);surfaces+=1
 return {"tris":tris,"bounds":bounds,"surfaces":surfaces}
func run()->void:
 world=World.new();root.add_child(world);var data:Dictionary=world.build_sector(10);var sys=world.orison_system
 actor=Player.new();actor.position=data.spawn;actor.active=true;root.add_child(actor);await ticks(20)
 check(actor.is_on_floor() and actor.position.distance_to(Orison.LOBBY_START)<.1,"actual vestibule spawn on supported floor")
 check(is_instance_valid(sys.listening_array) and is_instance_valid(sys.listening_array_body),"original authored listening array with real independent collider")
 var full:=mesh_stats(sys.listening_array);var body:StaticBody3D=sys.listening_array_body
 var collider:Array=body.get_children().duplicate()
 world.set_graphics_profile("performance");await ticks(3);var low:=mesh_stats(sys.listening_array)
 check(full.tris==14304 and low.tris==7188 and low.surfaces==full.surfaces,"actual original high/mobile triangle budgets")
 check(full.bounds.position.distance_to(low.bounds.position)<.2 and full.bounds.size.distance_to(low.bounds.size)<.25,"matched original silhouette bounds")
 check(body==sys.listening_array_body and collider==body.get_children(),"render profile does not replace actual physical collider")
 world.set_graphics_profile("quality");await ticks(3)
 check(mesh_stats(sys.listening_array).tris==full.tris and body==sys.listening_array_body,"quality profile restores exact high asset")
 # Camera swept point checks using real geometry, not mock coordinates.
 var sphere:=SphereShape3D.new();sphere.radius=.12;var query:=PhysicsShapeQueryParameters3D.new();query.shape=sphere;query.collision_mask=1
 var clear:=true
 for i in 121:
  var pose:=Arrival.pose(10,actor.position,actor.camera.global_transform,float(i)/120,false)
  query.transform=Transform3D(Basis.IDENTITY,pose.transform.origin)
  if not actor.get_world_3d().direct_space_state.intersect_shape(query,1).is_empty():clear=false
 check(clear,"all 121 actual camera poses clear of fixed geometry")
 check(await walk(Vector3(-4.4,.015,30.0)),"vestibule real approach")
 check(not await walk(Vector3(-7.2,.015,27.0),120),"array base blocks actual player capsule")
 check(await walk(Vector3(0,.015,30.5)),"normal return to central path")
 check(await walk(Orison.ROOMS[0].start),"real vestibule-to-receiver continuous walkway")
 check(actor.is_on_floor(),"walkable floor seam and doorway")
 print("ORISON_LOBBY ",n-fails.size(),"/",n," meters=",walked," high=",full," low=",low," failures=",JSON.stringify(fails));world.queue_free();actor.queue_free();await process_frame;quit(1 if fails else 0)
