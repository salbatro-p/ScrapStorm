extends SceneTree
const Budget=preload("res://gameplay/render_budget.gd")
func _initialize()->void:call_deferred("run")
func run()->void:
 var actors:Array[Node3D]=[]
 var seen_original:Dictionary={}
 var seen_fast:Dictionary={}
 var surfaces:=0
 for kind in ["hero","patrol","patrol","erased","erased","beast","beast","nora","zez"]:
  var p:="res://assets/characters/%s.glb"%kind
  if not ResourceLoader.exists(p):print("MISSING ",kind);continue
  var actor:Node3D=load(p).instantiate();root.add_child(actor);actors.append(actor)
  Budget.apply_actor(actor,true)
  for node in actor.find_children("*","MeshInstance3D",true,false):
   for i in range(node.mesh.get_surface_count()):
    var orig:Material=node.mesh.surface_get_material(i)
    var fast:Material=node.get_surface_override_material(i)
    if fast and orig:
     surfaces+=1;seen_original[orig.get_instance_id()]=true;seen_fast[fast.get_instance_id()]=true
 print("REAL_GLBS ",JSON.stringify({"actors":actors.size(),"surfaces":surfaces,"original_distinct":seen_original.size(),"fast_distinct":seen_fast.size()}))
 for a in actors:a.queue_free()
 actors.clear()
 await process_frame
 Budget.prune_material_cache()
 print("AFTER_RELEASE_CACHE ",Budget._fast_cache.size())
 quit(0 if seen_fast.size()==seen_original.size() else 1)
