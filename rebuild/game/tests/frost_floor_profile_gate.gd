extends SceneTree
const World=preload("res://world/world.gd")
const BaseMobile=preload("res://assets/environment/sector_floor_mobile.gdshader")
const BaseQuality=preload("res://assets/environment/sector_floor.gdshader")
const FrostQuality=preload("res://assets/environment/frost_floor_quality.gdshader")
var n:=0
var fails:Array[String]=[]
func _initialize()->void:call_deferred("run")
func check(ok:bool,label:String)->void:
 n+=1;print("CHECK ","PASS " if ok else "FAIL ",label)
 if not ok:fails.append(label)
func colliders(w:Node)->Array[String]:
 var rows:Array[String]=[]
 for c in w._generated.find_children("*","CollisionShape3D",true,false):
  rows.append(str(c.global_transform)+"|"+str(c.shape.get_debug_mesh().get_aabb())+"|"+str(c.disabled))
 rows.sort();return rows
func run()->void:
 var w:=World.new();root.add_child(w)
 var detail:Texture2D=load("res://assets/environment/frost_detail_mask.png")
 check(detail!=null and detail.get_width()==768 and detail.get_height()==768,"actual authored texture")
 check(detail.get_image().has_mipmaps(),"texture has mip chain")
 for sec in range(5):
  w.graphics_profile="performance";w.build_sector(sec);await process_frame
  var baseline:=colliders(w)
  var params:Dictionary={}
  for k in ["sector_style","base_color","accent_color","seam_color","tile_scale","roughness_value","metalness"]:params[k]=w._floor_material.get_shader_parameter(k)
  for profile in ["quality","balanced","performance","quality","performance"]:
   w.set_graphics_profile(profile);await process_frame
   var wanted:Shader=BaseMobile if profile=="performance" else (FrostQuality if sec==2 else BaseQuality)
   check(w._floor_material.shader==wanted,"correct actual shader "+str(sec)+"/"+profile)
   check(colliders(w)==baseline,"actual collision invariant "+str(sec)+"/"+profile)
   for k in params:check(w._floor_material.get_shader_parameter(k)==params[k],"original palette/metric uniform "+k)
   if sec==2 and profile!="performance":check(w._floor_material.get_shader_parameter("frost_detail")==detail,"same authored texture across high-profile switch")
   if profile=="performance":check(w._frost_detail==null,"no Frost detail retained in Performance")
 print("FROST_FLOOR_PROFILE_GATE ",n-fails.size(),"/",n," failures=",JSON.stringify(fails))
 w.queue_free();await process_frame;quit(1 if fails else 0)
