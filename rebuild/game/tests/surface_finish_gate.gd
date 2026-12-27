extends SceneTree
const World=preload("res://world/world.gd")
const Marker=preload("res://gameplay/waypoint.gd")
var checks:=0
var fails:=0
func _initialize()->void:call_deferred("run")
func check(ok:bool,label:String)->void:
 checks+=1;print("CHECK ","PASS " if ok else "FAIL ",label)
 if not ok:fails+=1
func geometry_fingerprint(world:Node3D)->Array:
 var result:Array=[]
 for c in world._static.get_children():
  if c is CollisionShape3D:result.append([str(c.shape.get_class()),c.transform])
 return result
func run()->void:
 var world:=World.new();root.add_child(world)
 for i in range(5):
  world.graphics_profile="balanced";world.build_sector(i)
  var baseline:Array=geometry_fingerprint(world)
  var batch_count:int=world._render_batch_nodes.size()
  var mat:StandardMaterial3D=world._materials["body"]
  var albedo:Texture2D=world._surface_maps.get("albedo")
  check(world._surface_maps.size()==1 and is_instance_valid(albedo),"one balanced albedo resource sector "+str(i))
  check(is_instance_valid(albedo) and albedo.get_size()==Vector2(256,256) and albedo.get_image().has_mipmaps(),"imported albedo mipmaps "+str(i))
  check(mat.albedo_texture==albedo and mat.uv1_triplanar and mat.uv1_world_triplanar and not mat.normal_enabled and mat.roughness_texture==null,"balanced uses only one shared map "+str(i))
  check(world._materials["warm"].albedo_texture==null and world._materials["cool"].albedo_texture==null,"wayfinding remains emissive and unmapped "+str(i))
  world.set_graphics_profile("quality")
  check(world._surface_maps.size()==3 and is_instance_valid(mat.normal_texture) and is_instance_valid(mat.roughness_texture),"quality PBR channels "+str(i))
  for key in world.FINISH_KEYS:
   if world._materials.has(key):
    var material:StandardMaterial3D=world._materials[key]
    check(material.albedo_texture==albedo and material.normal_texture==mat.normal_texture and material.roughness_texture==mat.roughness_texture,"shared map identities sector %d %s"%[i,key])
  check(mat.normal_texture.get_image().has_mipmaps() and mat.roughness_texture.get_image().has_mipmaps(),"normal and roughness mipmaps "+str(i))
  check(geometry_fingerprint(world)==baseline and world._render_batch_nodes.size()==batch_count,"quality no geometry or batch change "+str(i))
  world.set_graphics_profile("performance")
  check(world._surface_maps.is_empty() and mat.albedo_texture==null and mat.normal_texture==null and not mat.normal_enabled and mat.roughness_texture==null and not mat.uv1_triplanar,"performance does not bind finish maps "+str(i))
  check(geometry_fingerprint(world)==baseline and world._render_batch_nodes.size()<=batch_count,"mobile colliders and draw budget preserved "+str(i))
  world.set_graphics_profile("balanced")
  check(world._surface_maps.size()==1 and mat.albedo_texture!=null and mat.normal_texture==null,"balanced restores albedo only "+str(i))
  await process_frame
 var marker:=Marker.new();root.add_child(marker)
 marker.set_caption("LOCK 12/72")
 check(marker.label.font==null and marker.label.text_direction==TextServer.DIRECTION_AUTO,"preserve original Latin waypoint metrics")
 marker.set_caption("قفل 12/72")
 check(marker.label.font==Marker.ARABIC_FONT and marker.label.text_direction==TextServer.DIRECTION_RTL,"explicit Arabic world label")
 marker.set_caption("القناة · مفتوحة")
 check(marker.label.font.has_char(0x0642) and marker.label.font.has_char(0x00B7),"Arabic and punctuation use shared explicit fallback")
 marker.set_caption("EXTRACTION")
 check(marker.label.font==null and marker.label.text=="EXTRACTION","Latin after Arabic")
 world.queue_free();marker.queue_free();await process_frame
 print("SURFACE_FINISH_GATE ",checks-fails,"/",checks)
 quit(0 if fails==0 else 1)
