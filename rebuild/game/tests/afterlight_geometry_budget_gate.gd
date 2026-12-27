extends SceneTree
const World=preload("res://world/world.gd")
const Design=preload("res://world/afterlight_design.gd")
var checks:=0
var fails:=0
func _initialize()->void:call_deferred("run")
func check(ok:bool,label:String)->void:
 checks+=1;if not ok:fails+=1
 print("CHECK ","PASS " if ok else "FAIL ",label)
func triangles(m:Mesh)->int:
 var count:=0
 for i in m.get_surface_count():
  var a:=m.surface_get_arrays(i);var ix:Variant=a[Mesh.ARRAY_INDEX]
  count+=int((ix.size() if ix!=null and ix.size()>0 else a[Mesh.ARRAY_VERTEX].size())/3)
 return count
func collision_signature(w:Node)->Array[String]:
 var a:Array[String]=[]
 for n:CollisionShape3D in w.find_children("*","CollisionShape3D",true,false):
  if n.shape:a.append(str(n.global_transform)+"|"+n.shape.get_class()+"|"+str(n.shape.get_debug_mesh().get_aabb()))
 a.sort();return a
func poses(w:Node)->Array[String]:
 var a:Array[String]=[]
 for n:MultiMeshInstance3D in w._render_batch_nodes:
  var m:=n.multimesh
  for i in m.instance_count:a.append(str(m.get_instance_transform(i)))
 a.sort();return a
func total(w:Node)->int:
 var n:=0
 for b:MultiMeshInstance3D in w._render_batch_nodes:n+=triangles(b.multimesh.mesh)*b.multimesh.instance_count
 return n
func run()->void:
 for i in range(3):
  var a:Mesh=Design._rough_rock(i);var b:Mesh=Design._rough_rock(i,false,true)
  check(a.get_aabb().position.distance_to(b.get_aabb().position)<.0001 and a.get_aabb().size.distance_to(b.get_aabb().size)<.0001,"exact authored rock bounds "+str(i))
  check(triangles(a)==152 and triangles(b)==86,"fewer triangles with sampled strata "+str(i))
  var ar:Array=b.surface_get_arrays(0);var v:PackedVector3Array=ar[Mesh.ARRAY_VERTEX];var normals:PackedVector3Array=ar[Mesh.ARRAY_NORMAL];var inward:=0
  for j in range(0,72*3,3):
   var p:Vector3=(v[j]+v[j+1]+v[j+2])/3.0
   var n:Vector3=(normals[j]+normals[j+1]+normals[j+2])/3.0
   if n.dot(Vector3(p.x,0,p.z).normalized())<=0:inward+=1
  check(inward==0,"outward side normals "+str(i))
 var w=World.new();root.add_child(w);w.graphics_profile="quality";w.build_sector(5);await process_frame
 var col:=collision_signature(w);var x:=poses(w);var high:=total(w);var source_ids:Dictionary={}
 for k in w._batches:source_ids[k]=w._batches[k].mesh.get_instance_id()
 w.set_graphics_profile("performance");await process_frame
 var low:=total(w)
 check(low==39604 and high==51672,"actual static batch triangle budget")
 check(poses(w)==x and collision_signature(w)==col,"all static instance transforms and collision shapes unchanged")
 check(w._render_batch_nodes.size()==19,"no draw batch increase")
 w.set_graphics_profile("quality");await process_frame
 check(total(w)==high and poses(w)==x and collision_signature(w)==col,"quality fully restored")
 var restored:=true
 for k in w._batches:restored=restored and w._batches[k].mesh.get_instance_id()==source_ids[k]
 check(restored,"original immutable mesh resources preserved")
 w.queue_free();await process_frame
 print("AFTERLIGHT_GEOMETRY_BUDGET_GATE ",checks-fails,"/",checks," triangles=",high,"→",low);quit(1 if fails else 0)
