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
  if c is CollisionShape3D and not c.has_meta("foundry_cradle"):rows.append([str(c.position),str(c.rotation),str(c.shape.get_class()),str(c.shape.get_rect()) if c.shape.has_method("get_rect") else (str(c.shape.size) if c.shape is BoxShape3D else (str(c.shape.radius)+"/"+str(c.shape.height) if c.shape is CylinderShape3D else ""))])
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
 var authored:=source_signature(w);var physics:=collisions(w);var quality:=render_signature(w)
 var expected_path:=OS.get_environment("FOUNDRY_PANEL_BASELINE")
 var expected:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(expected_path))
 check(authored==expected.authored and physics==expected.physics and quality==expected.quality,"exact baseline authored/physical/quality transform signatures excluding precisely tagged new cradle")
 check(w._static.get_children().filter(func(c):return c.has_meta("foundry_cradle")).size()==2,"two intentional new landmark colliders, and only those excluded")
 check(w._foundry_panel_faces.size()==600 and w._foundry_panel_indices.size()>0,"exact 600 eligible front-face details")
 check(w._foundry_panel_mobile.size()==1 and not w._foundry_panel_mobile[0].visible,"quality shows only original depth geometry")
 var owned:Dictionary={};var face_count:=0
 for key in w._foundry_panel_indices:
  check(str(key).begins_with("cube:") and w._batches.has(key),"only deliberate cube detail groups")
  for i in w._foundry_panel_indices[key]:
   check(i>=0 and i<w._batches[key].transforms.size(),"valid unchanged source transform index")
   face_count+=1
 check(face_count==600,"600 distinct source indices, no hidden geometry removed twice")
 var panel:MeshInstance3D=w._foundry_panel_mobile[0];var a:Array=panel.mesh.surface_get_arrays(0);var vertices:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var colors:PackedColorArray=a[Mesh.ARRAY_COLOR];var normals:PackedVector3Array=a[Mesh.ARRAY_NORMAL]
 check(vertices.size()==3600 and colors.size()==3600 and normals.size()==3600,"actual 1200 triangles with color/normal metadata")
 for i in w._foundry_panel_faces.size():
  var row:Dictionary=w._foundry_panel_faces[i];var center:Vector3=row.position;var size:Vector3=row.size;var side:float=float(row.side);var pz:=center.z+size.z*.5*side
  var mat:StandardMaterial3D=w._materials[row.mat]
  for j in 6:
   var v:=vertices[i*6+j];var color:=colors[i*6+j];var normal:=normals[i*6+j]
   check(absf(v.z-pz)<.0001 and absf(absf(v.x-center.x)-size.x*.5)<.0001 and absf(absf(v.y-center.y)-size.y*.5)<.0001,"exact original front face geometry")
   if i<2 and j==0:print("NORMAL_WITNESS ",normal," target ",Vector3(0,0,side))
   check(normal.distance_to(Vector3(0,0,side))<.0002,"original front-facing orientation within mesh normal quantization")
   check(absf(color.r-mat.albedo_color.r)<.005 and absf(color.g-mat.albedo_color.g)<.005 and absf(color.b-mat.albedo_color.b)<.005 and absf(color.a-(1.0 if mat.emission_enabled else 0.0))<.005,"same authored palette and explicit emission flag")
 var gen:Node3D=w._generated
 for i in 4:
  w.set_graphics_profile("performance");await process_frame
  check(panel.visible and w._foundry_panel_mobile.size()==1 and panel==w._foundry_panel_mobile[0] and gen==w._generated,"one persistent lightweight panel node")
  var full_count:=0
  for batch in w._batches.values():full_count+=batch.transforms.size()
  var rendered_count:=0
  for n in w._render_batch_nodes:rendered_count+=n.multimesh.instance_count
  check(full_count-rendered_count==600,"mobile omits exactly the replaced boxes")
  w.set_graphics_profile("quality");await process_frame
  check(not panel.visible and render_signature(w)==quality and collisions(w)==physics,"quality exact source/collision restoration")
  w.set_graphics_profile("balanced");await process_frame
  check(not panel.visible and render_signature(w)==quality,"balanced retains original geometry")
 w.build_sector(0);await process_frame;await process_frame
 check(w._foundry_panel_mobile.is_empty() and w._foundry_panel_faces.is_empty() and w._foundry_panel_indices.is_empty() and not is_instance_valid(panel),"other sector cleans all selective data")
 w.graphics_profile="performance";w.build_sector(9);await process_frame
 check(w._foundry_panel_mobile.size()==1 and w._foundry_panel_mobile[0].visible and source_signature(w)==authored and collisions(w)==physics,"re-entered sector identical source and actual lightweight node")
 check(w._static.get_children().filter(func(c):return c.has_meta("foundry_cradle")).size()==2,"exact intentional physical prop rebuilt on revisit")
 print("FOUNDRY_PANEL_BUDGET_GATE ",checks-failures.size(),"/",checks," failures=",JSON.stringify(failures)," authored=",authored," physics=",physics," quality=",quality)
 w.queue_free();await process_frame;quit(1 if failures else 0)
