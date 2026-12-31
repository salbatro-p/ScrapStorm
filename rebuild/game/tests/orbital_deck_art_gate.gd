extends SceneTree
const World=preload("res://world/world.gd")
var checks:=0
var fails:=0
func _initialize()->void:call_deferred("run")
func check(ok:bool,label:String)->void:
 checks+=1
 if not ok:fails+=1
 print("CHECK ","PASS " if ok else "FAIL ",label)
func run()->void:
 var w:=World.new();root.add_child(w);w.graphics_profile="performance"
 var report:=w.build_sector(4);await process_frame
 var hw:=w._generated.get_node_or_null("OrbitalServiceHardware")
 check(is_instance_valid(hw),"original orbital assembly instantiated")
 if not hw:quit(1);return
 check(hw.get_child_count()==2,"two material submissions")
 check(hw.find_children("*","CollisionObject3D",true,false).is_empty(),"visual only assembly")
 var triangles:int=hw.get_meta("triangles")
 check(triangles>3000 and triangles<18000,"bounded new geometry")
 var floor_mesh:MeshInstance3D=w._generated.find_child("MetricalSurface",true,false)
 check(floor_mesh.mesh.get_aabb().size==Vector3(80,0,80),"floor extent unchanged")
 check(w._floor_material.shader.resource_path.ends_with("orbital_deck_mobile.gdshader"),"mobile distinctive deck shader")
 var mat=w._floor_material
 var instances_before:int=w.build_report.instances
 for profile in ["quality","balanced","performance"]:
  w.set_graphics_profile(profile);await process_frame
  check(w._floor_material==mat and floor_mesh.material_override==mat,"same material across profile "+profile)
  check(mat.shader.resource_path.ends_with("orbital_deck_mobile.gdshader" if profile=="performance" else "orbital_deck_quality.gdshader"),"appropriate deck shader "+profile)
  var shellmat:StandardMaterial3D=hw.get_node("StructuralSilhouette").material_override
  check(is_equal_approx(shellmat.metallic,0. if profile=="performance" else .48) and shellmat.shading_mode==(BaseMaterial3D.SHADING_MODE_PER_VERTEX if profile=="performance" else BaseMaterial3D.SHADING_MODE_PER_PIXEL),"hardware material quality tier "+profile)
  check(hw.get_child_count()==2 and hw.get_meta("triangles")==triangles,"same geometry across profile "+profile)
 print("ORBITAL_COUNTS ",JSON.stringify({"triangles":triangles,"draws":hw.get_child_count(),"instances":instances_before,"report":report.build_report if report.has("build_report") else w.build_report}))
 w.build_sector(3);await process_frame
 check(w._generated.get_node_or_null("OrbitalServiceHardware")==null,"no leak into Deep")
 check(w._floor_material.shader.resource_path.ends_with("deep_floor_mobile_lit.gdshader"),"Deep floor preserved")
 w.build_sector(4);await process_frame
 check(w._generated.get_node_or_null("OrbitalServiceHardware")!=null,"rebuild reconstructs hardware")
 w.queue_free()
 print("ORBITAL_ART_RESULT ",checks-fails,"/",checks);quit(1 if fails else 0)
