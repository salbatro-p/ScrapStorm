extends SceneTree
const World=preload("res://world/world.gd")
const Fx=preload("res://gameplay/effects.gd")
const Hud=preload("res://ui/hud.gd")
var checks:=0;var fails:=0
func _initialize()->void:call_deferred("run")
func check(b:bool,s:String)->void:
 checks+=1;print("CHECK ","PASS " if b else "FAIL ",s)
 if not b:fails+=1
func mesh_stats(root_node:Node3D)->Dictionary:
 var surfaces:=0;var triangles:=0;var all_boxes:Array[AABB]=[]
 for node in root_node.find_children("*","MeshInstance3D",true,false):
  if not node.is_visible_in_tree() or node.mesh==null:continue
  surfaces+=node.mesh.get_surface_count()
  for j in node.mesh.get_surface_count():
   var ar:Array=node.mesh.surface_get_arrays(j)
   var ix:Variant=ar[Mesh.ARRAY_INDEX]
   triangles+=int((ar[Mesh.ARRAY_VERTEX].size() if ix==null or ix.size()==0 else ix.size())/3)
  all_boxes.append(root_node.global_transform.affine_inverse()*node.global_transform*node.get_aabb())
 var box:=AABB()
 for i in range(all_boxes.size()):box=all_boxes[i] if i==0 else box.merge(all_boxes[i])
 return {"surfaces":surfaces,"triangles":triangles,"bounds":box}
func button_rects(hud:Node)->Dictionary:
 var output:Dictionary={}
 for b in hud._buttons:
  output[str(b.get_meta("action_name"))+str(b.get_meta("action_value",""))]=Rect2(b.position,b.size)
 return output
func run()->void:
 root.size=Vector2i(1280,720)
 var scene:=Node3D.new();root.add_child(scene)
 var world:=World.new();scene.add_child(world)
 var fx:=Fx.new();scene.add_child(fx)
 var reductions:Array=[]
 for sector in range(5):
  world.graphics_profile="balanced";world.build_sector(sector)
  var supports:Array[Node3D]=[]
  var before:Array[Dictionary]=[]
  var fragment_ids:Array[Array]=[]
  for prop in world._props.get_children():
   if not prop.has_meta("story_support"):continue
   supports.append(prop);before.append(mesh_stats(prop))
   var choices:Array[MeshInstance3D]=[];fx._mesh_descendants(prop,choices)
   fragment_ids.append(choices.map(func(part):return part.get_instance_id()))
  world.set_graphics_profile("performance")
  var total_before:=0;var total_after:=0
  for i in range(supports.size()):
   var support:Node3D=supports[i]
   var next:=mesh_stats(support)
   total_before+=int(before[i].surfaces);total_after+=int(next.surfaces)
   check(next.surfaces<=before[i].surfaces and next.triangles==before[i].triangles,"same triangles fewer material draws %d/%d"%[sector,i])
   var box:AABB=next.bounds;var prior:AABB=before[i].bounds
   check(box.position.distance_to(prior.position)<.0005 and box.size.distance_to(prior.size)<.0005,"same world silhouette bounds %d/%d"%[sector,i])
   var real_parts:Array[MeshInstance3D]=[];fx._mesh_descendants(support,real_parts)
   check(real_parts.map(func(part):return part.get_instance_id())==fragment_ids[i],"identical physical fragment sources %d/%d"%[sector,i])
  reductions.append([sector,total_before,total_after])
  for label in world._generated.find_children("*","Label3D",true,false):
   if label.has_meta("sign_size_m"):check(label.visibility_range_end>=24.0 and label.visibility_range_end_margin==3.0,"static sign budget sector %d"%sector)
  world.set_graphics_profile("quality")
  for i in range(supports.size()):
   check(mesh_stats(supports[i]).surfaces==before[i].surfaces,"original quality geometry restored %d/%d"%[sector,i])
  world.set_graphics_profile("performance")
  check(mesh_stats(supports[0]).surfaces<=before[0].surfaces,"cached mesh reused on mode switch %d"%sector)
  await process_frame
 print("SUPPORT_SURFACE_REDUCTION ",JSON.stringify(reductions))
 var support:Node3D
 for prop in world._props.get_children():
  if prop.has_meta("story_support"):support=prop;break
 var source_meshes:Array[MeshInstance3D]=[];fx._mesh_descendants(support,source_meshes)
 var source_refs:Array=source_meshes.map(func(part):return part.mesh)
 fx.shatter_from(support,support.global_position);await process_frame
 check(fx.debris.size()>0 and fx.debris.size()<=14,"actual original support fragments produced within pool")
 check(fx.debris.all(func(body):return source_refs.has(body.get_child(1).mesh)),"all fragment meshes from original parts, not render cache")
 var hud:=Hud.new();root.add_child(hud);hud.set_touch_controls(true);hud.set_runtime_preferences({"graphics":"balanced"});hud.show_game()
 var rects:=button_rects(hud)
 hud.set_runtime_preferences({"graphics":"performance"})
 check(button_rects(hud)==rects,"compact HUD preserves every button rectangle")
 check(hud._hud["crosshair"].compact_render and hud._hud["move_guide"].compact_render,"cached HUD ornaments active")
 check(hud._abilities.values().all(func(a):return a.dial.compact_render),"compact ready dials active")
 hud.set_runtime_preferences({"graphics":"quality"})
 check(button_rects(hud)==rects and not hud._hud["crosshair"].compact_render,"full-vector quality and identical input geometry restored")
 hud.queue_free();scene.queue_free();await process_frame;OS.delay_msec(750);await process_frame
 print("MOBILE_DRAW_BUDGET_GATE ",checks-fails,"/",checks)
 quit(0 if fails==0 else 1)
