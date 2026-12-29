extends SceneTree
const World=preload("res://world/world.gd")
var checks:=0
var fails:=0
func _initialize()->void:call_deferred("run")
func check(ok:bool,label:String)->void:
 checks+=1
 if not ok:fails+=1
 print("CHECK ","PASS " if ok else "FAIL ",label)
func colliders(w:Node)->String:
 var out:Array[String]=[]
 for c:CollisionShape3D in w.find_children("*","CollisionShape3D",true,false):
  if c.shape:out.append(str(c.global_transform)+"|"+str(c.shape.get_class())+"|"+str(c.shape.get_debug_mesh().get_aabb())+"|"+str(c.disabled))
 out.sort();return "\n".join(out).sha256_text()
func run()->void:
 var w:=World.new();root.add_child(w);w.graphics_profile="performance"
 var seen:= {}
 for i in 11:
  var report:Dictionary=w.build_sector(i)
  print("IDENTITY ",JSON.stringify({"index":i,"colliders":colliders(w),"spawn":str(report.get("spawn")),"objectives":str(report.get("objective_positions")),"enemies":str(report.get("enemy_positions")),"bounds":str(report.get("bounds"))}))
  var artwork:Node=w._generated.get_node_or_null("ReforgeArchitecture")
  await process_frame
  if "--signature-only" in OS.get_cmdline_user_args():continue
  check(is_instance_valid(artwork),"production art "+str(i))
  if not artwork:continue
  check(not seen.has(artwork.get_meta("identity")),"unique geometry and name "+str(i))
  seen[artwork.get_meta("identity")]=true
  check(artwork.find_children("*","CollisionObject3D",true,false).is_empty(),"no added collision/blocking "+str(i))
  check(artwork.get_child_count()<=2 and artwork.get_meta("triangles")<=5500,"draw and triangle budgets "+str(i))
  if i in [1,2,3]:
   var foreground:Node=w._generated.get_node_or_null("ReforgeForeground")
   check(is_instance_valid(foreground),"actual replacement foreground "+str(i))
   if foreground:
    check(foreground.find_children("*","CollisionObject3D",true,false).is_empty(),"foreground no collision additions "+str(i))
    check(foreground.get_child_count()<=2 and foreground.get_meta("triangles")<=12000,"foreground submission/triangle budget "+str(i))
  var sky:Sky=w._sector_environment.sky
  var low:=sky.sky_material as PanoramaSkyMaterial
  check(low!=null and low.panorama!=null and low.panorama.get_size()==Vector2(1024,512),"low HDR radiance "+str(i))
  check(w._sector_environment.ambient_light_source==Environment.AMBIENT_SOURCE_COLOR and w._sector_environment.reflected_light_source==Environment.REFLECTION_SOURCE_DISABLED,"mobile authored light and disabled reflections "+str(i))
  w.set_graphics_profile("quality");await process_frame
  var high:=sky.sky_material as PanoramaSkyMaterial
  check(high==low and high.panorama!=null and high.panorama.get_width()>=1536,"higher-resolution HDR same material "+str(i))
  if i==3:
   check(w._sector_environment.ambient_light_source==Environment.AMBIENT_SOURCE_COLOR and w._sector_environment.ambient_light_energy<.1 and w._sector_environment.reflected_light_source==Environment.REFLECTION_SOURCE_DISABLED,"Deep dark under all profiles")
  else:check(w._sector_environment.ambient_light_source==Environment.AMBIENT_SOURCE_BG and is_equal_approx(w._sector_environment.ambient_light_sky_contribution,.20) and w._sector_environment.reflected_light_source==Environment.REFLECTION_SOURCE_BG,"quality HDR irradiance and reflection contribution "+str(i))
  w.set_graphics_profile("performance");await process_frame
 if "--signature-only" in OS.get_cmdline_user_args():quit(0);return
 w.build_sector(0,true);w.set_roof_open(true);await process_frame
 var opened:Sky=w._sector_environment.sky
 check(opened!=w._closed_sky and opened.has_meta("iron_eclipse_hdr") and opened.sky_material is PanoramaSkyMaterial,"open roof has distinct genuine eclipse HDR")
 w.set_graphics_profile("quality");await process_frame
 check(w._sector_environment.sky==opened,"profile does not close breached roof")
 w.set_roof_open(false);await process_frame
 check(w._sector_environment.sky==w._closed_sky and w._closed_sky.sky_material is PanoramaSkyMaterial,"restored authored closed HDR")
 w.queue_free()
 print("REFORGE_ART_RESULT ",checks-fails,"/",checks);quit(1 if fails else 0)
