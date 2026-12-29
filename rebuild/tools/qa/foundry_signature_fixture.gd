extends SceneTree
## Non-rendering structural witness. Actual renderer metrics and images are
## measured separately with camera-matched WebGL; never infer phone FPS here.
const World=preload("res://world/world.gd")
var checks:=0;var failures:Array[String]=[]
func _initialize()->void:call_deferred("run")
func check(ok:bool,l:String)->void:
 checks+=1
 if not ok:failures.append(l);print("FAIL ",l)
func transform_row(t:Transform3D)->Array:
 return [str(t.origin),str(t.basis.x),str(t.basis.y),str(t.basis.z)]
func source_signature(w:Node)->String:
 var rows:Array=[];var keys:Array=w._batches.keys();keys.sort()
 for key in keys:
  var r:Dictionary=w._batches[key]
  rows.append([str(key),r.transforms.map(func(t):return transform_row(t))])
 return JSON.stringify(rows).sha256_text()
func collisions(w:Node)->String:
 var rows:Array=[]
 for c in w._static.get_children():
  if c is CollisionShape3D:rows.append([str(c.position),str(c.rotation),str(c.shape.get_class()),str(c.shape.get_rect()) if c.shape.has_method("get_rect") else (str(c.shape.size) if c.shape is BoxShape3D else (str(c.shape.radius)+"/"+str(c.shape.height) if c.shape is CylinderShape3D else ""))])
 return JSON.stringify(rows).sha256_text()
func render_signature(w:Node)->String:
 var rows:Array=[]
 for n in w._render_batch_nodes:
  var m:MultiMesh=n.multimesh;var transforms:Array=[]
  for i in m.instance_count:transforms.append(transform_row(m.get_instance_transform(i)))
  rows.append(JSON.stringify([str(m.mesh.get_aabb()),str(n.material_override.albedo_color) if n.material_override is StandardMaterial3D else "shader",transforms]))
 rows.sort()
 return JSON.stringify(rows).sha256_text()
func run()->void:
 var w:=World.new();w.graphics_profile="quality";root.add_child(w);w.build_sector(9);await process_frame
 var payload:Dictionary={"authored":source_signature(w),"physics":collisions(w),"quality":render_signature(w)}
 var f:=FileAccess.open(OS.get_cmdline_user_args()[0],FileAccess.WRITE);f.store_string(JSON.stringify(payload));f.close()
 print("BASELINE_SIGNATURE ",JSON.stringify(payload))
 w.queue_free();await process_frame;quit()
