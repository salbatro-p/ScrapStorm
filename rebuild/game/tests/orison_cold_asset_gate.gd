extends SceneTree
const World=preload("res://world/world.gd")
const R=preload("res://world/orison_receivers.gd")
var checks:=0
var failures:Array[String]=[]
var added:Array[String]=[]
func _initialize()->void:call_deferred("run")
func check(ok:bool,label:String)->void:
 checks+=1;print("CHECK ","PASS " if ok else "FAIL ",label)
 if not ok:failures.append(label)
func on_added(node:Node)->void:
 if node.scene_file_path in [R.ARRAY_FULL,R.ARRAY_LOW]:added.append(node.scene_file_path)
func _primitives(system:Node3D)->Vector2i:
 var n:=0;var ids:Dictionary={}
 for part in system.find_children("*","MeshInstance3D",true,false):
  if not(part.mesh is BoxMesh or part.mesh is CylinderMesh or part.mesh is TorusMesh):continue
  n+=1;ids[part.mesh.get_instance_id()]=true
 return Vector2i(n,ids.size())
func run()->void:
 node_added.connect(on_added)
 var world:=World.new();root.add_child(world)
 world.graphics_profile="performance";world.build_sector(10)
 var sys=world.orison_system
 check(added==[R.ARRAY_LOW],"cold Performance adds exactly one mobile asset")
 check(sys.listening_array.scene_file_path==R.ARRAY_LOW,"actual mobile scene")
 var counts:=_primitives(sys)
 check(counts.x==364 and counts.y==61,"364 primitive nodes, 61 immutable mesh resources")
 var body=sys.listening_array_body;var shapes:Array=body.get_children().duplicate()
 world.set_graphics_profile("performance")
 check(added==[R.ARRAY_LOW],"same profile does not instantiate twice")
 world.set_graphics_profile("quality")
 check(added==[R.ARRAY_LOW,R.ARRAY_FULL] and sys.listening_array.scene_file_path==R.ARRAY_FULL,"explicit Quality adds full only")
 check(sys.listening_array_body==body and body.get_children()==shapes,"profile change preserves collider")
 world.set_graphics_profile("performance")
 check(added==[R.ARRAY_LOW,R.ARRAY_FULL,R.ARRAY_LOW],"explicit return adds matching mobile")
 await process_frame
 added.clear();world.graphics_profile="quality";world.build_sector(10)
 check(added==[R.ARRAY_FULL] and world.orison_system.listening_array.scene_file_path==R.ARRAY_FULL,"cold Quality adds exactly full asset")
 check(_primitives(world.orison_system)==Vector2i(364,61),"Quality resource reuse")
 await process_frame
 added.clear();world.graphics_profile="performance";world.build_sector(10,false,false,false,false,true)
 check(added.is_empty(),"final chamber never instantiates lobby array")
 check(_primitives(world.orison_system)==Vector2i(89,31),"final chamber 89 primitives share 31 meshes")
 check(world.orison_system.door_shapes.size()==1 and not world.orison_system.door_shapes[0].disabled,"final gate remains physically sealed")
 print("ORISON_COLD_ASSET_GATE ",checks-failures.size(),"/",checks," failures=",JSON.stringify(failures))
 world.queue_free();await process_frame;quit(1 if failures.size()>0 else 0)
