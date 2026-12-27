extends SceneTree
const World=preload("res://world/world.gd")
var c:=0
var f:=0
func _initialize()->void:call_deferred("run")
func check(ok:bool,label:String)->void:
 c+=1;if not ok:f+=1
 print("CHECK ","PASS " if ok else "FAIL ",label)
func run()->void:
 var w:=World.new();w.graphics_profile="performance";root.add_child(w)
 var d:=w.build_sector(3,false,false,false)
 await process_frame
 var p:MeshInstance3D=w._visuals.get_node_or_null("PressureSealFinish")
 check(p!=null,"authored actual pressure seal quad")
 if p==null:quit(1);return
 var mat:StandardMaterial3D=p.material_override
 check(p.mesh is QuadMesh and p.mesh.size==Vector2(7.2,8.4) and p.position==Vector3(0,6.1,-28.96),"actual visible panel geometry")
 check(mat!=null and mat.transparency==BaseMaterial3D.TRANSPARENCY_DISABLED,"opaque depth-writing material")
 check(mat.albedo_texture!=null and mat.albedo_texture.get_width()==256 and mat.albedo_texture.get_height()==304,"mobile original albedo")
 var id:=mat.get_instance_id();var mesh_id:=p.mesh.get_instance_id()
 for profile in ["performance","quality","balanced","performance","quality"]:
  w.set_graphics_profile(profile);await process_frame
  check(p.material_override.get_instance_id()==id and p.mesh.get_instance_id()==mesh_id,profile+" same resource identity")
  check(mat.normal_enabled==(profile=="quality") and (mat.normal_texture!=null)==(profile=="quality"),profile+" normal only Quality")
  check((mat.roughness_texture!=null)==(profile=="quality"),profile+" roughness only Quality")
  check(mat.transparency==BaseMaterial3D.TRANSPARENCY_DISABLED,profile+" opaque, no blend")
  check(mat.albedo_texture!=null and mat.albedo_texture.resource_path.ends_with("deep_seal_mobile.png" if profile=="performance" else "deep_seal_albedo.png"),profile+" authored texture retained")
  check(w._counts.colliders==d.build_report.colliders,profile+" no collider count change")
 check(w._static.get_child_count()==54,"exact Deep static shape count")
 w.build_sector(0,false,false,false);await process_frame
 check(w._deep_seal_material==null and w._visuals.get_node_or_null("PressureSealFinish")==null,"unrelated sector does not retain material")
 w.queue_free();await process_frame
 print("DEEP_SEAL_GATE ",c-f,"/",c)
 quit(1 if f else 0)
