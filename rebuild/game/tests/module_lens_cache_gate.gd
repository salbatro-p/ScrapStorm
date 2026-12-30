extends SceneTree
const Player=preload("res://gameplay/player.gd")
var c:=0
var f:=0
func _initialize()->void:call_deferred("run")
func ck(ok:bool,n:String)->void:
 c+=1
 if not ok:f+=1
 print("CHECK ","PASS " if ok else "FAIL ",n)
func lenses(p:Node)->Array[Dictionary]:
 var rows:Array[Dictionary]=[]
 for group in [p.gear_model,p.hero_actor]:
  if not is_instance_valid(group):continue
  for item:MeshInstance3D in group.find_children("*","MeshInstance3D",true,false):
   if item.mesh==null or (group==p.hero_actor and not str(item.name).contains("Forearm")):continue
   for i in item.mesh.get_surface_count():
    var m:=item.mesh.surface_get_material(i) as BaseMaterial3D
    if m!=null and m.resource_name.contains("Amber spark"):rows.append({"node":item,"surface":i,"source":m,"color":m.albedo_color,"emission":m.emission_enabled})
 return rows
func run()->void:
 var p=Player.new();p.set_meta("graphics_preset","performance");root.add_child(p);await process_frame
 p.equipped_module="arc";p.apply_module_lens()
 var rows:=lenses(p)
 var n:int=p.module_lens_allocations
 ck(not rows.is_empty() and n>0,"actual visible imported lens sources warmed at setup")
 var ids:Dictionary={}
 for repeat in 30:
  for power in ["pulse","shield","slow","plasma","thread","meteor","arc"]:
   p.equipped_module=power;p.apply_module_lens()
   for row in rows:
    var material:Material=row.node.get_surface_override_material(row.surface)
    var source:BaseMaterial3D=row.source
    ck(source.albedo_color==row.color and source.emission_enabled==row.emission,"source immutable "+power)
    if power=="arc":ck(material==null,"arc restores original")
    else:
     ck(material is BaseMaterial3D and material.albedo_color==p.MODULE_COLORS[power] and not material.emission_enabled and material.shading_mode==BaseMaterial3D.SHADING_MODE_UNSHADED,"exact original lens variant "+power)
     var key:=source.get_instance_id()
     if not ids.has(key):ids[key]=material.get_instance_id()
     ck(ids[key]==material.get_instance_id(),"same owned material retained")
  ck(p.module_lens_allocations==n,"no runtime allocations across repeated cycles")
 for low in [false,true,false,true]:
  ck(p.set_avatar_render_profile(low) and p.set_gear_render_profile(low),"real mesh profile transition")
  p.equipped_module="shield";p.apply_module_lens()
  var live:=lenses(p)
  ck(not live.is_empty(),"lens present in new profile")
  var unique:Dictionary={}
  for row in live:unique[row.source.get_instance_id()]=true
  ck(p._module_lens_cache.size()==unique.size(),"cache bounded to exact active sources")
  for row in live:
   ck(row.node.get_surface_override_material(row.surface).albedo_color==p.MODULE_COLORS.shield,"profile keeps shield color")
 p.queue_free();await process_frame
 print("MODULE_LENS_CACHE_GATE ",c-f,"/",c," initial_sources ",n)
 quit(1 if f else 0)
