extends SceneTree
const World=preload("res://world/world.gd")
const R=preload("res://world/orison_receivers.gd")
func _initialize()->void:call_deferred("run")
var added:Array[String]=[]
func on_added(node:Node)->void:
 if node.scene_file_path in [R.ARRAY_FULL,R.ARRAY_LOW]:added.append(node.scene_file_path)
func mesh_digest(m:Mesh)->String:
 var ctx:=HashingContext.new();ctx.start(HashingContext.HASH_SHA256)
 for i in m.get_surface_count():ctx.update(var_to_bytes(m.surface_get_arrays(i)))
 return ctx.finish().hex_encode()
func run()->void:
 node_added.connect(on_added)
 var args:=OS.get_cmdline_user_args()
 var profile:="performance" if not args.has("--quality") else "quality"
 var final:=args.has("--final")
 var world:=World.new();world.graphics_profile=profile;root.add_child(world)
 var prefull:=ResourceLoader.has_cached(R.ARRAY_FULL);var prelow:=ResourceLoader.has_cached(R.ARRAY_LOW)
 var t:=Time.get_ticks_usec();var info:Dictionary=world.build_sector(10,false,false,false,false,final);var elapsed:=Time.get_ticks_usec()-t
 var sys:Node3D=world.orison_system
 var unique:Dictionary={};var rows:Array=[];var bodies:Array=[]
 for m in sys.find_children("*","MeshInstance3D",true,false):
  var mesh:Mesh=m.mesh
  if mesh==null or not(mesh is BoxMesh or mesh is CylinderMesh or mesh is TorusMesh):continue
  if not unique.has(mesh.get_instance_id()):unique[mesh.get_instance_id()]=mesh_digest(mesh)
  var a:=mesh.get_aabb();var tr:Transform3D=m.global_transform
  rows.append([str(mesh.get_class()),str(a),str(tr),str(m.visible),str(m.material_override.get_class()),unique[mesh.get_instance_id()]])
 for body in sys.find_children("*","CollisionShape3D",true,false):
  var sh:Shape3D=body.shape;bodies.append([str(sh.get_class()),str(body.global_transform),str(sh.get_debug_mesh().get_aabb()),body.disabled])
 var scan_elapsed:=Time.get_ticks_usec()-t-elapsed
 var low_path:="NONE"
 if not final:low_path=sys.listening_array.scene_file_path
 print("COLD_ORISON ",JSON.stringify({"profile":profile,"final":final,"build_usec":elapsed,"scan_usec":scan_elapsed,"prefull":prefull,"prelow":prelow,"full_cached_before_process_frame":ResourceLoader.has_cached(R.ARRAY_FULL),"low_cached_before_process_frame":ResourceLoader.has_cached(R.ARRAY_LOW),"array_path":low_path,"array_added":added,"unique_primitives":unique.size(),"primitive_count":rows.size(),"rows":rows,"colliders":bodies,"report":info.build_report}))
 world.queue_free();await process_frame;quit()
