extends SceneTree
const World=preload("res://world/world.gd")
var world
var checks:=0
var failures:Array[String]=[]
func check(ok:bool,what:String)->void:
 checks+=1
 if not ok:failures.append(what)
func _initialize()->void:call_deferred("run")
func ticks(n:int)->void:
 for i in n:await physics_frame
func colliders(body:AnimatableBody3D)->Array:
 var out:=[]
 for ch in body.get_children():
  if ch is CollisionShape3D:
   out.append([str(ch.position),str(ch.rotation),str(ch.shape.size)])
 return out
func run()->void:
 world=World.new();world.graphics_profile="performance";root.add_child(world)
 world.build_sector(8,false,false,false,true);await ticks(3)
 var sys=world.inertia_system
 var collision_rows={}
 for id:String in sys.bridges:
  var body:AnimatableBody3D=sys.bridges[id].body
  collision_rows[id]=colliders(body)
  var trim:Array=sys._deck_status_meshes[id];var batch:MultiMeshInstance3D=sys._deck_status_batches[id]
  check(trim.size()==6 and batch.multimesh.instance_count==6,id+" exact six authored details")
  check(batch.visible and trim.all(func(v):return not v.visible),id+" exclusive performance path")
  check(batch.material_override==sys._deck_status_materials[id],id+" exact shared signal material")
  for i in trim.size():
   check(trim[i].material_override==batch.material_override,id+" unchanged material "+str(i))
   check((trim[i].mesh as BoxMesh).size.length()>0.0,id+" original detail mesh retained "+str(i))
  check(collision_rows[id].size()==3,id+" original three physical body shapes")
 for profile in ["balanced","quality","performance","quality","performance"]:
  world.set_graphics_profile(profile);await ticks(3)
  for id:String in sys.bridges:
   var batch:MultiMeshInstance3D=sys._deck_status_batches[id];var trim:Array=sys._deck_status_meshes[id];var low:bool=profile=="performance"
   check(batch.visible==low and trim.all(func(v):return v.visible!=low),id+" exclusive profile "+profile)
   check(colliders(sys.bridges[id].body)==collision_rows[id],id+" unchanged local physics "+profile)
   check(batch.material_override==sys._deck_status_materials[id],id+" same status after profile "+profile)
 for i in range(1000):
  if sys.aligned("intake"):break
  await physics_frame
 check(sys.aligned("intake") and sys.try_anchor("intake"),"actual physical alignment and anchor")
 check(sys._deck_status_batches.intake.material_override.albedo_color==Color("#72dabf"),"batch shows actual held teal resource")
 check(sys._deck_status_batches.return.material_override.albedo_color==Color("#bf9a62"),"other bridge unaffected")
 await ticks(520)
 check(sys.held_id.is_empty() and sys._deck_status_batches.intake.material_override.albedo_color==Color("#bf9a62"),"actual expiry restores gold")
 world.queue_free();world=null;await process_frame;OS.delay_msec(700);await process_frame
 print("CINDER_TRIM_STRUCTURE_GATE ",checks-failures.size(),"/",checks," failures=",JSON.stringify(failures));quit(1 if failures else 0)
